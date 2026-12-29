/// 门店启动引导配置状态机与平台聚合单活切店控制器。
///
/// 统一处置三类异常：
/// - `101005`：门店不可用，单飞清态并展示 `BootFallbackOverlay`（严禁跳登录死循环）；
/// - `127005`/`127006`/`127008`/`127023`：客户端或套餐阻断，展示服务暂不可用兜底；
/// - `128001`：当前门店未开通 `mall` 套餐，清购物车钩子并重拉引导配置降级纯会员态。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/brand_config.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/platform/platform_providers.dart';
import '../data/member_api.dart';
import '../data/member_models.dart';

/// 启动引导状态枚举。
enum BootStatus {
  /// 尚未触发引导（通常处于隐私冷启动门禁拦截阶段）。
  idle,

  /// 正在拉取启动引导配置。
  loading,

  /// 已成功取得引导配置，应用可正常使用。
  ready,

  /// 引导阻断或运行时命中全局兜底错码。
  error,
}

/// 启动兜底错误分类。
enum BootErrorKind {
  /// 门店停用、过期或租户 ID 非法（`101005`）。
  tenantUnavailable,

  /// 客户端未登记/停用/串租户/未授 `member` 套餐或网络异常。
  serviceUnavailable,

  /// 正式 Release 构建未注入 `API_BASE_URL`。
  configMissing,
}

/// 启动兜底错误详情模型。
final class BootErrorState {
  /// 构造兜底错误详情。
  const BootErrorState({
    required this.kind,
    required this.code,
    required this.message,
    required this.traceId,
  });

  /// 兜底分类。
  final BootErrorKind kind;

  /// 错误码（配置缺失或网络失败时为 `-1`）。
  final int code;

  /// 诊断信息。
  final String message;

  /// 请求追踪编号。
  final String traceId;
}

/// 启动引导状态快照。
final class TenantBootState {
  /// 构造状态快照。
  const TenantBootState({
    this.status = BootStatus.idle,
    this.config,
    this.error,
    this.isSwitchingStore = false,
  });

  /// 当前引导阶段。
  final BootStatus status;

  /// 已加载的引导配置（未加载或冷启动失败时为 `null`）。
  final MemberBootConfig? config;

  /// 当前激活的兜底错误详情。
  final BootErrorState? error;

  /// 是否正在执行单活切店清理与重引导流程。
  final bool isSwitchingStore;

  /// 当前配置是否允许展示与访问聚合门店切换器。
  bool get canSwitchStore => config?.canSwitchStore ?? false;

  /// 在启动兜底覆层中是否允许展示“切换门店”逃生入口。
  ///
  /// - 已知配置为独立品牌 App 时严格隐藏；
  /// - 命中 `101005` 且冷启动尚无配置快照时允许进入 `/stores` 逃生切换。
  bool get canSwitchStoreFromFallback {
    if (error?.kind != BootErrorKind.tenantUnavailable) {
      return false;
    }
    final currentConfig = config;
    if (currentConfig != null) {
      return currentConfig.canSwitchStore;
    }
    return true;
  }

  /// 是否允许路由放行进入 `/stores` 页面。
  bool get allowStoresRoute => canSwitchStore || canSwitchStoreFromFallback;

  /// 解析当前门店展示名称（空值兜底品牌短名）。
  String displayStoreName(BrandConfig brand) {
    final name = config?.tenantName.trim() ?? '';
    return name.isEmpty ? brand.shortName : name;
  }

  /// 复制并更新字段（通过显式标记清空可空字段）。
  TenantBootState copyWith({
    BootStatus? status,
    MemberBootConfig? config,
    bool clearConfig = false,
    BootErrorState? error,
    bool clearError = false,
    bool? isSwitchingStore,
  }) {
    return TenantBootState(
      status: status ?? this.status,
      config: clearConfig ? null : (config ?? this.config),
      error: clearError ? null : (error ?? this.error),
      isSwitchingStore: isSwitchingStore ?? this.isSwitchingStore,
    );
  }
}

/// 启动引导与门店切换控制器。
final class TenantBootNotifier extends Notifier<TenantBootState> {
  bool _handlersWired = false;
  bool _handlingTenantUnavailable = false;
  bool _handlingMallDowngrade = false;

  @override
  TenantBootState build() {
    _wireApiHandlers();
    return const TenantBootState();
  }

  void _wireApiHandlers() {
    if (_handlersWired) {
      return;
    }
    _handlersWired = true;
    final apiClient = ref.read(apiClientProvider);
    apiClient.onAuthInvalid = (exception) => ref
        .read(sessionHooksProvider)
        .auth
        .handleUnauthorizedOrDisabled(code: exception.code);
    apiClient.onTenantUnavailable = handleTenantUnavailable;
    apiClient.onBootFatal = handleBootFatal;
    apiClient.onMallNotGranted = (_) => handleMallNotGranted();
  }

  /// 执行启动引导配置拉取（仅在隐私门禁同意后允许调用）。
  Future<void> bootstrap({
    String? tenantIdOverride,
    bool clearCartIfMallDisabled = true,
  }) async {
    _wireApiHandlers();
    final apiClient = ref.read(apiClientProvider);
    if (apiClient.baseUrl.isEmpty) {
      state = state.copyWith(
        status: BootStatus.error,
        error: const BootErrorState(
          kind: BootErrorKind.configMissing,
          code: -1,
          message: 'API_BASE_URL is empty in release build',
          traceId: 'CONFIG_MISSING',
        ),
      );
      return;
    }

    final prefs = ref.read(appPreferencesProvider);
    final requestContext = ref.read(apiRequestContextProvider);
    final effectiveTenant = tenantIdOverride?.trim().isNotEmpty == true
        ? tenantIdOverride!.trim()
        : await prefs.getEffectiveTenantId();
    requestContext.effectiveTenantId = effectiveTenant;

    state = state.copyWith(status: BootStatus.loading, clearError: true);

    try {
      final config = await ref
          .read(memberApiProvider)
          .getBootConfig(tenantIdOverride: effectiveTenant);

      requestContext.effectiveTenantId = config.effectiveTenantId;
      await prefs.setEffectiveTenantId(config.effectiveTenantId);
      await prefs.setTenantName(config.tenantName);

      // 若服务端当前未开通 mall 套餐，主动清理残留购物车缓存与角标。
      if (clearCartIfMallDisabled && !config.mallEnabled) {
        await ref.read(sessionHooksProvider).cart.clearLocalCart();
      }

      state = TenantBootState(
        status: BootStatus.ready,
        config: config,
        error: null,
        isSwitchingStore: false,
      );
    } on AppApiException catch (exception) {
      if (exception.code == AppErrorCodes.tenantUnavailable) {
        await handleTenantUnavailable(exception);
        return;
      }
      state = state.copyWith(
        status: BootStatus.error,
        isSwitchingStore: false,
        error: BootErrorState(
          kind: BootErrorKind.serviceUnavailable,
          code: exception.code,
          message: exception.message,
          traceId: exception.traceId,
        ),
      );
    }
  }

  /// 处置 `101005` 门店不可用（清态且不跳登录死循环，切至兜底覆层）。
  Future<void> handleTenantUnavailable(AppApiException exception) async {
    if (_handlingTenantUnavailable) {
      return;
    }
    _handlingTenantUnavailable = true;
    try {
      final hooks = ref.read(sessionHooksProvider);
      if (hooks.auth.isLoggedIn) {
        await hooks.auth.logoutAndClearLocal();
      }
      await hooks.clearAllLocalSessionArtifacts();
      state = state.copyWith(
        status: BootStatus.error,
        isSwitchingStore: false,
        error: BootErrorState(
          kind: BootErrorKind.tenantUnavailable,
          code: exception.code,
          message: exception.message,
          traceId: exception.traceId,
        ),
      );
    } finally {
      _handlingTenantUnavailable = false;
    }
  }

  /// 处置 `127005`/`127006`/`127008`/`127023` 等客户端与套餐阻断异常。
  Future<void> handleBootFatal(AppApiException exception) async {
    state = state.copyWith(
      status: BootStatus.error,
      isSwitchingStore: false,
      error: BootErrorState(
        kind: BootErrorKind.serviceUnavailable,
        code: exception.code,
        message: exception.message,
        traceId: exception.traceId,
      ),
    );
  }

  /// 处置 `128001` 商城未开通：清购物车钩子并重拉引导配置平滑降级纯会员态。
  Future<void> handleMallNotGranted() async {
    if (_handlingMallDowngrade) {
      return;
    }
    _handlingMallDowngrade = true;
    try {
      await ref.read(sessionHooksProvider).cart.clearLocalCart();
      await bootstrap(clearCartIfMallDisabled: false);
    } finally {
      _handlingMallDowngrade = false;
    }
  }

  /// 执行平台聚合门店单活会话切换（独立品牌 App 态严格拒绝）。
  ///
  /// 调用方应在已登录时先完成用户二次确认弹窗；确认后本方法注销旧会话、
  /// 清空购物车缓存钩子、重置生物识别应用锁并重新拉取目标门店引导配置。
  Future<bool> switchStore(TenantSummary target) async {
    final currentConfig = state.config;
    if (currentConfig != null && currentConfig.isStandalone) {
      return false;
    }
    final targetId = target.tenantId.trim();
    if (targetId.isEmpty) {
      return false;
    }

    state = state.copyWith(isSwitchingStore: true);
    final hooks = ref.read(sessionHooksProvider);
    if (hooks.auth.isLoggedIn) {
      await hooks.auth.logoutAndClearLocal();
    }
    await hooks.clearAllLocalSessionArtifacts();

    final prefs = ref.read(appPreferencesProvider);
    await prefs.setEffectiveTenantId(targetId);
    await prefs.setTenantName(target.tenantName);
    ref.read(apiRequestContextProvider).effectiveTenantId = targetId;

    await bootstrap(tenantIdOverride: targetId);
    return state.status == BootStatus.ready;
  }
}

/// 启动引导与门店状态提供者。
final tenantBootProvider =
    NotifierProvider<TenantBootNotifier, TenantBootState>(
      TenantBootNotifier.new,
    );
