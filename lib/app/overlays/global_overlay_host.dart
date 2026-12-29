/// 四级全局覆层宿主（严格优先级：`PrivacyGate > BiometricLock > ForceUpdate > BootFallback`）。
///
/// 挂载于 `MaterialApp.router.builder`，确保任意子路由均受一致覆层仲裁；
/// 当用户已处于 `/stores` 页面时主动让位 `BootFallbackOverlay`，避免遮挡门店切换逃生入口。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/member/providers/app_lock_provider.dart';
import '../../features/member/providers/app_version_provider.dart';
import '../../features/member/providers/privacy_provider.dart';
import '../../features/member/providers/tenant_boot_provider.dart';
import '../router/app_routes.dart';
import 'biometric_lock_overlay.dart';
import 'boot_fallback_overlay.dart';
import 'force_update_overlay.dart';
import 'overlay_slots.dart';

/// 全局覆层仲裁宿主组件。
class GlobalOverlayHost extends StatelessWidget {
  /// 构造覆层宿主。
  const GlobalOverlayHost({
    super.key,
    required this.router,
    required this.child,
  });

  /// 单例路由实例（用于实时读取当前路径决定是否让位兜底覆层）。
  final GoRouter router;

  /// 下层真实路由页面内容。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 固定 Stack 双子节点并将覆层仲裁节点置于 child（Router）之后：
    // 1. 冷启动 bootstrap（RootWidget.attach，处于 SchedulerPhase.idle）时，
    //    Router 先完成 mount 与首帧路由解析再挂载覆层节点，从根源消除父级在自身
    //    updateChild 期间反向标脏触发 Element.rebuild assert(!_dirty) 的红屏风险；
    // 2. 覆层状态与路由路径变化仅局部重绘覆层节点，不引发 Router 子树重挂载。
    return Stack(
      children: <Widget>[
        child,
        _GlobalOverlayLayer(router: router),
      ],
    );
  }
}

/// 独立后置覆层仲裁子节点（作为 Router 同级兄弟挂载）。
class _GlobalOverlayLayer extends ConsumerStatefulWidget {
  const _GlobalOverlayLayer({required this.router});

  final GoRouter router;

  @override
  ConsumerState<_GlobalOverlayLayer> createState() =>
      _GlobalOverlayLayerState();
}

class _GlobalOverlayLayerState extends ConsumerState<_GlobalOverlayLayer> {
  late String _currentPath;
  bool _postFrameRebuildScheduled = false;

  String _resolveCurrentPath(GoRouter router) {
    final config = router.routerDelegate.currentConfiguration;
    return config.isEmpty ? config.uri.path : router.state.uri.path;
  }

  @override
  void initState() {
    super.initState();
    _currentPath = _resolveCurrentPath(widget.router);
    widget.router.routerDelegate.addListener(_handleRouteChanged);
  }

  @override
  void didUpdateWidget(covariant _GlobalOverlayLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router.routerDelegate.removeListener(_handleRouteChanged);
      _currentPath = _resolveCurrentPath(widget.router);
      widget.router.routerDelegate.addListener(_handleRouteChanged);
    }
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_handleRouteChanged);
    super.dispose();
  }

  /// 判断当前是否处于任意帧回调或 BuildOwner 构建期间，防止在构建周期内同步 setState。
  bool _shouldDeferSetState() {
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
      return true;
    }
    return WidgetsBinding.instance.buildOwner?.debugBuilding ?? false;
  }

  void _handleRouteChanged() {
    final nextPath = _resolveCurrentPath(widget.router);
    if (nextPath == _currentPath) {
      return;
    }
    final wasOnStores = _currentPath == AppRoutes.stores;
    final isOnStores = nextPath == AppRoutes.stores;
    _currentPath = nextPath;
    // 覆层仲裁仅在进出 /stores 逃生路由时变化，其余站内跳转无需触发重绘。
    if (wasOnStores == isOnStores) {
      return;
    }
    if (_shouldDeferSetState()) {
      if (_postFrameRebuildScheduled) {
        return;
      }
      _postFrameRebuildScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _postFrameRebuildScheduled = false;
        if (mounted) {
          setState(() {});
        }
      });
      return;
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final privacyStatus = ref.watch(privacyProvider);
    final biometricSlotLocked = ref.watch(biometricLockedProvider);
    final appLockLocked = ref.watch(appLockProvider).locked;
    final biometricLocked = biometricSlotLocked || appLockLocked;
    final forceUpdate = ref.watch(forceUpdateOverlayStateProvider);
    final versionState = ref.watch(appVersionProvider);
    final bootState = ref.watch(tenantBootProvider);

    Widget? overlay;
    if (privacyStatus == PrivacyStatus.accepted) {
      // P2: 生物识别应用锁全屏覆层。
      if (biometricLocked) {
        overlay = const BiometricLockOverlay();
      } else if (forceUpdate != null || versionState.isForceUpdate) {
        // P3: 强制版本更新全屏阻断覆层（不可关闭、屏蔽返回键）。
        final effectiveOverlay =
            forceUpdate ??
            ForceUpdateOverlayState(
              latestVersion: versionState.result?.latestVersionName ?? '',
              message: versionState.result?.updateLog ?? '',
              storeUrl: versionState.result?.downloadUrl,
            );
        overlay = ForceUpdateOverlay(overlay: effectiveOverlay);
      } else if (bootState.status == BootStatus.error &&
          bootState.error != null &&
          _currentPath != AppRoutes.stores) {
        // P4: 启动兜底覆层（用户主动进入 /stores 切店逃生时让位不遮挡）。
        overlay = BootFallbackOverlay(
          router: widget.router,
          error: bootState.error!,
          canSwitchStore: bootState.canSwitchStoreFromFallback,
        );
      } else if (versionState.showOptionalPrompt &&
          versionState.result != null) {
        // P5: 可选版本更新弱提示卡片。
        overlay = OptionalUpdateOverlay(result: versionState.result!);
      }
    }

    return overlay ?? const SizedBox.shrink();
  }
}
