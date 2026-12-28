/// 本地生物识别应用锁全生命周期状态机（强绑定登录态 + 30 秒宽限期 + 外跳挂起）。
///
/// 核心规则：
/// 1. 仅已登录会员可开启，开启与关闭前均须完成一次本地生物识别或锁屏密码核验（`biometricOnly: false`）；
/// 2. 冷启动已登录且已开启时立即上锁；切后台满 `30 秒` 宽限期切回前台才触发上锁；
/// 3. 外跳微信授权、Apple 登录、相册/相机或商店链接期间通过引用计数挂起后台计时防误锁；
/// 4. 登出、自助注销、`401`/`127002`/`101005` 单飞清态及跨店切店时自动关闭并持久化重置开关。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/overlays/overlay_slots.dart';
import '../../../core/hooks/session_hooks.dart';
import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/platform_providers.dart';
import 'auth_session_provider.dart';

/// 应用锁不可变状态快照。
final class AppLockState {
  /// 构造应用锁状态。
  const AppLockState({
    this.enabled = false,
    this.locked = false,
    this.suspensionCount = 0,
    this.backgroundedAt,
  });

  /// 后台宽限期常量（满 30 秒触发重新上锁）。
  static const Duration gracePeriod = Duration(seconds: 30);

  /// 是否已开启生物识别应用锁。
  final bool enabled;

  /// 当前是否处于锁屏拦截态。
  final bool locked;

  /// 外跳挂起引用计数（`> 0` 时忽略前后台切换计时）。
  final int suspensionCount;

  /// 最近一次进入后台的时间戳。
  final DateTime? backgroundedAt;

  /// 复制并更新部分字段。
  AppLockState copyWith({
    bool? enabled,
    bool? locked,
    int? suspensionCount,
    DateTime? backgroundedAt,
    bool clearBackgroundedAt = false,
  }) {
    return AppLockState(
      enabled: enabled ?? this.enabled,
      locked: locked ?? this.locked,
      suspensionCount: suspensionCount ?? this.suspensionCount,
      backgroundedAt: clearBackgroundedAt
          ? null
          : (backgroundedAt ?? this.backgroundedAt),
    );
  }
}

/// 生物识别应用锁控制器。
final class AppLockNotifier extends Notifier<AppLockState> {
  @override
  AppLockState build() {
    final hooks = ref.read(sessionHooksProvider);
    // 仅在尚未注入外部测试自定义桩时接管默认空桥接，兼容既有切片测试。
    if (hooks.appLock is NoopAppLockBridge) {
      hooks.registerAppLockBridge(_AppLockBridgeAdapter(this));
    }
    return const AppLockState();
  }

  /// 当前是否开启应用锁（供桥接与外部安全读取）。
  bool get isEnabled => state.enabled;

  /// 当前是否处于锁屏态。
  bool get isLocked => state.locked;

  /// 会话恢复完成后按需读取应用锁开关；若已开启则冷启动立即上锁。
  Future<void> initializeForAuthenticatedSession() async {
    final enabled = await ref.read(appPreferencesProvider).isAppLockEnabled();
    if (!enabled) {
      state = const AppLockState();
      ref.read(biometricLockedProvider.notifier).unlock();
      return;
    }
    state = const AppLockState(enabled: true, locked: true);
    ref.read(biometricLockedProvider.notifier).lock();
  }

  /// 开启生物识别应用锁（须已登录且通过一次生物识别或锁屏密码核验）。
  Future<bool> enable({required String localizedReason}) async {
    if (!ref.read(authSessionProvider).isLoggedIn) {
      return false;
    }
    final biometric = ref.read(biometricAuthFacadeProvider);
    final supported = await biometric.isSupported();
    if (!supported) {
      throw const PlatformUnavailableException(
        feature: 'biometric',
        reason: PlatformUnavailableReason.hardwareUnavailable,
        detail: 'Biometrics and device credentials are not supported',
      );
    }
    final verified = await runSuspended(
      () => biometric.authenticate(
        localizedReason: localizedReason,
        biometricOnly: false,
      ),
    );
    if (!verified) {
      return false;
    }
    await ref.read(appPreferencesProvider).setAppLockEnabled(true);
    state = state.copyWith(
      enabled: true,
      locked: false,
      clearBackgroundedAt: true,
    );
    ref.read(biometricLockedProvider.notifier).unlock();
    return true;
  }

  /// 关闭生物识别应用锁（须通过一次本地身份核验）。
  Future<bool> disable({required String localizedReason}) async {
    if (!state.enabled) {
      return true;
    }
    final verified = await runSuspended(
      () => ref
          .read(biometricAuthFacadeProvider)
          .authenticate(localizedReason: localizedReason, biometricOnly: false),
    );
    if (!verified) {
      return false;
    }
    await ref.read(appPreferencesProvider).setAppLockEnabled(false);
    state = const AppLockState();
    ref.read(biometricLockedProvider.notifier).unlock();
    return true;
  }

  /// 锁屏遮罩核验解锁（允许回退系统锁屏密码）。
  Future<bool> unlock({required String localizedReason}) async {
    if (!state.locked) {
      return true;
    }
    final verified = await runSuspended(
      () => ref
          .read(biometricAuthFacadeProvider)
          .authenticate(localizedReason: localizedReason, biometricOnly: false),
    );
    if (!verified) {
      return false;
    }
    state = state.copyWith(locked: false, clearBackgroundedAt: true);
    ref.read(biometricLockedProvider.notifier).unlock();
    return true;
  }

  /// 挂起后台计时（引用计数加一，用于外跳授权/相册/商店链接期间防误锁）。
  void suspendAutoLock() {
    state = state.copyWith(
      suspensionCount: state.suspensionCount + 1,
      clearBackgroundedAt: true,
    );
  }

  /// 恢复后台计时（引用计数减一，最低归零）。
  void resumeAutoLock() {
    final nextCount = state.suspensionCount > 0 ? state.suspensionCount - 1 : 0;
    state = state.copyWith(
      suspensionCount: nextCount,
      clearBackgroundedAt: true,
    );
  }

  /// 在挂起保护作用域内执行异步外跳操作，确保异常退出时也能成对恢复计数。
  Future<T> runSuspended<T>(Future<T> Function() action) async {
    suspendAutoLock();
    try {
      return await action();
    } finally {
      resumeAutoLock();
    }
  }

  /// 应用进入后台时记录离开时间戳（仅在已登录、已开启、未锁屏且未挂起时生效）。
  void onAppBackgrounded() {
    if (!state.enabled ||
        state.locked ||
        state.suspensionCount > 0 ||
        !ref.read(authSessionProvider).isLoggedIn) {
      return;
    }
    state = state.copyWith(backgroundedAt: ref.read(clockProvider)());
  }

  /// 应用返回前台时判断是否达到 `30 秒` 宽限期，达到则立即上锁。
  void onAppResumed() {
    final leftAt = state.backgroundedAt;
    if (!state.enabled ||
        state.locked ||
        state.suspensionCount > 0 ||
        leftAt == null ||
        !ref.read(authSessionProvider).isLoggedIn) {
      if (leftAt != null) {
        state = state.copyWith(clearBackgroundedAt: true);
      }
      return;
    }
    final elapsed = ref.read(clockProvider)().difference(leftAt);
    if (elapsed >= AppLockState.gracePeriod) {
      state = state.copyWith(locked: true, clearBackgroundedAt: true);
      ref.read(biometricLockedProvider.notifier).lock();
      return;
    }
    state = state.copyWith(clearBackgroundedAt: true);
  }

  /// 登出、自助注销、`401`/`127002`/`101005` 或切店时自动关闭并持久化重置开关。
  Future<void> resetOnLogoutOrStoreSwitch() async {
    await ref.read(appPreferencesProvider).setAppLockEnabled(false);
    state = const AppLockState();
    ref.read(biometricLockedProvider.notifier).unlock();
  }

  /// 锁屏遮罩永久逃生口：退出登录并关闭应用锁返回游客态。
  Future<void> escapeHatchLogout() async {
    await ref.read(authSessionProvider.notifier).logout();
    await resetOnLogoutOrStoreSwitch();
  }
}

final class _AppLockBridgeAdapter implements AppLockBridge {
  const _AppLockBridgeAdapter(this._notifier);

  final AppLockNotifier _notifier;

  @override
  Future<void> resetOnLogoutOrStoreSwitch() =>
      _notifier.resetOnLogoutOrStoreSwitch();
}

/// 生物识别应用锁状态提供者。
final appLockProvider = NotifierProvider<AppLockNotifier, AppLockState>(
  AppLockNotifier.new,
);
