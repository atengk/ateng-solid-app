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

import '../../core/theme/solid_theme_tokens.dart';
import '../../features/member/providers/privacy_provider.dart';
import '../../features/member/providers/tenant_boot_provider.dart';
import '../router/app_routes.dart';
import 'boot_fallback_overlay.dart';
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
    final biometricLocked = ref.watch(biometricLockedProvider);
    final forceUpdate = ref.watch(forceUpdateOverlayStateProvider);
    final bootState = ref.watch(tenantBootProvider);

    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        final currentPath = router.routerDelegate.currentConfiguration.uri.path;

        // P1: 未同意隐私门禁前严禁叠加任何业务覆层，确保门禁与离线合规文档无遮挡。
        if (privacyStatus != PrivacyStatus.accepted) {
          return child;
        }

        // P2: 生物识别应用锁覆层槽位。
        if (biometricLocked) {
          return Stack(
            children: <Widget>[child, const _BiometricLockPlaceholder()],
          );
        }

        // P3: 强制版本更新覆层槽位。
        if (forceUpdate != null) {
          return Stack(
            children: <Widget>[
              child,
              _ForceUpdatePlaceholder(state: forceUpdate),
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

        return child;
      },
    );
  }
}

class _BiometricLockPlaceholder extends StatelessWidget {
  const _BiometricLockPlaceholder();

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Material(
      color: tokens.bgCanvas,
      child: Center(
        child: Icon(
          Icons.lock_outline_rounded,
          size: 48,
          color: tokens.primary,
        ),
      ),
    );
  }
}

class _ForceUpdatePlaceholder extends StatelessWidget {
  const _ForceUpdatePlaceholder({required this.state});

  final ForceUpdateOverlayState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Material(
      color: tokens.bgCanvas,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.system_update_outlined,
                    size: 40,
                    color: tokens.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.latestVersion,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
