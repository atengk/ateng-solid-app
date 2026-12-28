/// 应用主 Tab 静态路由壳容器（承载 `StatefulNavigationShell` 与 4/2 Tab 底栏）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/platform/platform_providers.dart';
import '../../features/member/providers/tenant_boot_provider.dart';
import '../router/app_router.dart';
import 'solid_bottom_nav_bar.dart';

/// 主界面导航外壳组件。
class AppShell extends ConsumerWidget {
  /// 构造主导航外壳。
  const AppShell({super.key, required this.navigationShell});

  /// `GoRouter` 多分支状态保持导航容器。
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mallExtension = ref.watch(mallShellExtensionProvider);
    final bootState = ref.watch(tenantBootProvider);
    final badgeListenable = ref.watch(sessionHooksProvider).cartBadgeListenable;
    final mallEnabled = bootState.config?.mallEnabled ?? false;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: SolidBottomNavBar(
        currentBranchIndex: navigationShell.currentIndex,
        hasMallBranches: mallExtension.hasMallTabs,
        mallEnabled: mallEnabled,
        cartBadgeListenable: badgeListenable,
        onSelectBranch: (targetBranch) {
          // 切入购物车 Tab（静态分支 2）时从服务端真源静默刷新。
          if (mallExtension.hasMallTabs && mallEnabled && targetBranch == 2) {
            unawaited(
              ref.read(sessionHooksProvider).cart.refreshIfAuthenticated(),
            );
          }
          navigationShell.goBranch(
            targetBranch,
            initialLocation: targetBranch == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
