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
class GlobalOverlayHost extends ConsumerStatefulWidget {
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
  ConsumerState<GlobalOverlayHost> createState() => _GlobalOverlayHostState();
}

class _GlobalOverlayHostState extends ConsumerState<GlobalOverlayHost> {
  late String _currentPath;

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
  void didUpdateWidget(covariant GlobalOverlayHost oldWidget) {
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

  void _handleRouteChanged() {
    final nextPath = _resolveCurrentPath(widget.router);
    if (nextPath == _currentPath) {
      return;
    }
    _currentPath = nextPath;
    final phase = SchedulerBinding.instance.schedulerPhase;
    // 路由初始化与构建期间收到通知时延后至帧后刷新，避免首帧标脏触发 assert(!_dirty)。
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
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

    // 始终保持固定 Stack 树形，避免覆层显隐切换导致 Router 子树重挂载。
    return Stack(children: <Widget>[widget.child, ?overlay]);
  }
}
