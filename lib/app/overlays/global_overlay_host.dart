/// 四级全局覆层宿主（严格优先级：`PrivacyGate > BiometricLock > ForceUpdate > BootFallback`）。
///
/// 挂载于 `MaterialApp.router.builder`，确保任意子路由均受一致覆层仲裁；
/// 当用户已处于 `/stores` 页面时主动让位 `BootFallbackOverlay`，避免遮挡门店切换逃生入口。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';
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
class GlobalOverlayHost extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final privacyStatus = ref.watch(privacyProvider);
    final biometricSlotLocked = ref.watch(biometricLockedProvider);
    final appLockLocked = ref.watch(appLockProvider).locked;
    final biometricLocked = biometricSlotLocked || appLockLocked;
    final forceUpdate = ref.watch(forceUpdateOverlayStateProvider);
    final versionState = ref.watch(appVersionProvider);
    final bootState = ref.watch(tenantBootProvider);

    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        final currentPath = router.routerDelegate.currentConfiguration.uri.path;

        // P1: 未同意隐私门禁前严禁叠加任何业务覆层，确保门禁与离线合规文档无遮挡。
        if (privacyStatus != PrivacyStatus.accepted) {
          return child;
        }

        // P2: 生物识别应用锁全屏覆层。
        if (biometricLocked) {
          return Stack(children: <Widget>[child, const BiometricLockOverlay()]);
        }

        // P3: 强制版本更新全屏阻断覆层（不可关闭、屏蔽返回键）。
        if (forceUpdate != null || versionState.isForceUpdate) {
          final effectiveOverlay =
              forceUpdate ??
              ForceUpdateOverlayState(
                latestVersion: versionState.result?.latestVersionName ?? '',
                message: versionState.result?.updateLog ?? '',
                storeUrl: versionState.result?.downloadUrl,
              );
          return Stack(
            children: <Widget>[
              child,
              ForceUpdateOverlay(overlay: effectiveOverlay),
            ],
          );
        }

        // P4: 启动兜底覆层（用户主动进入 /stores 切店逃生时让位不遮挡）。
        final bootError = bootState.error;
        if (bootState.status == BootStatus.error &&
            bootError != null &&
            currentPath != AppRoutes.stores) {
          return Stack(
            children: <Widget>[
              child,
              BootFallbackOverlay(
                router: router,
                error: bootError,
                canSwitchStore: bootState.canSwitchStoreFromFallback,
              ),
            ],
          );
        }

        // P5: 可选版本更新弱提示卡片。
        if (versionState.showOptionalPrompt && versionState.result != null) {
          return Stack(
            children: <Widget>[
              child,
              OptionalUpdateOverlay(result: versionState.result!),
            ],
          );
        }

        return child;
      },
    );
  }
}
