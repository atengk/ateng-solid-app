/// 4/2 Tab 静态底部导航栏及纯函数双向索引映射引擎。
///
/// 通过 [resolveVisibleTabs]、[mapBranchIndexToVisibleIndex] 与
/// [mapVisibleIndexToBranchIndex] 将 `StatefulShellRoute` 静态分支索引与
/// 运行时 `mallEnabled` 显隐状态彻底解耦，确保纯会员与商城态无缝切换。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/solid_theme_tokens.dart';
import '../../l10n/app_localizations.dart';

/// 底部导航栏枚举项。
enum SolidNavTab {
  /// 首页。
  home,

  /// 分类（商城扩展）。
  category,

  /// 购物车（商城扩展，支持角标）。
  cart,

  /// 我的。
  mine,
}

/// 计算当前运行态应展示的底部导航项列表。
List<SolidNavTab> resolveVisibleTabs({
  required bool hasMallBranches,
  required bool mallEnabled,
}) {
  if (hasMallBranches && mallEnabled) {
    return const <SolidNavTab>[
      SolidNavTab.home,
      SolidNavTab.category,
      SolidNavTab.cart,
      SolidNavTab.mine,
    ];
  }
  return const <SolidNavTab>[SolidNavTab.home, SolidNavTab.mine];
}

/// 将静态分支索引映射为当前可见底部导航栏下标。
int mapBranchIndexToVisibleIndex({
  required int branchIndex,
  required bool hasMallBranches,
  required bool mallEnabled,
}) {
  if (hasMallBranches && mallEnabled) {
    return branchIndex.clamp(0, 3);
  }
  if (hasMallBranches) {
    // 静态分支顺序为 [home(0), category(1), cart(2), mine(3)]。
    return branchIndex == 3 ? 1 : 0;
  }
  // 纯会员静态分支顺序为 [home(0), mine(1)]。
  return branchIndex == 1 ? 1 : 0;
}

/// 将当前可见底部导航栏下标反向映射回静态分支索引。
int mapVisibleIndexToBranchIndex({
  required int visibleIndex,
  required bool hasMallBranches,
  required bool mallEnabled,
}) {
  if (hasMallBranches && mallEnabled) {
    return visibleIndex.clamp(0, 3);
  }
  if (hasMallBranches) {
    return visibleIndex == 1 ? 3 : 0;
  }
  return visibleIndex == 1 ? 1 : 0;
}

/// 自适应 4/2 Tab 底部导航栏组件。
class SolidBottomNavBar extends StatelessWidget {
  /// 构造底部导航栏。
  const SolidBottomNavBar({
    super.key,
    required this.currentBranchIndex,
    required this.hasMallBranches,
    required this.mallEnabled,
    required this.cartBadgeListenable,
    required this.onSelectBranch,
  });

  /// 当前激活的 `StatefulNavigationShell` 分支索引。
  final int currentBranchIndex;

  /// 是否已在路由表静态挂载商城分类与购物车分支。
  final bool hasMallBranches;

  /// 当前门店引导配置是否开通商城能力。
  final bool mallEnabled;

  /// 购物车角标响应式监听源（由跨特征钩子注入，纯会员态恒为 `0`）。
  final ValueListenable<int> cartBadgeListenable;

  /// 用户点击导航项后回调目标静态分支索引。
  final ValueChanged<int> onSelectBranch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final visibleTabs = resolveVisibleTabs(
      hasMallBranches: hasMallBranches,
      mallEnabled: mallEnabled,
    );
    final selectedIndex = mapBranchIndexToVisibleIndex(
      branchIndex: currentBranchIndex,
      hasMallBranches: hasMallBranches,
      mallEnabled: mallEnabled,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: cartBadgeListenable,
        builder: (context, badgeCount, _) {
          return NavigationBar(
            backgroundColor: tokens.bgSurface,
            indicatorColor: tokens.primarySoft,
            selectedIndex: selectedIndex,
            onDestinationSelected: (visibleIndex) {
              final targetBranch = mapVisibleIndexToBranchIndex(
                visibleIndex: visibleIndex,
                hasMallBranches: hasMallBranches,
                mallEnabled: mallEnabled,
              );
              onSelectBranch(targetBranch);
            },
            destinations: visibleTabs
                .map(
                  (tab) => _buildDestination(
                    tab: tab,
                    l10n: l10n,
                    tokens: tokens,
                    badgeCount: badgeCount,
                  ),
                )
                .toList(growable: false),
          );
        },
      ),
    );
  }

  NavigationDestination _buildDestination({
    required SolidNavTab tab,
    required AppLocalizations l10n,
    required SolidThemeTokens tokens,
    required int badgeCount,
  }) {
    return switch (tab) {
      SolidNavTab.home => NavigationDestination(
        icon: Icon(Icons.home_outlined, color: tokens.textSecondary),
        selectedIcon: Icon(Icons.home_rounded, color: tokens.primary),
        label: l10n.navHome,
      ),
      SolidNavTab.category => NavigationDestination(
        icon: Icon(Icons.grid_view_outlined, color: tokens.textSecondary),
        selectedIcon: Icon(Icons.grid_view_rounded, color: tokens.primary),
        label: l10n.navCategory,
      ),
      SolidNavTab.cart => NavigationDestination(
        icon: _buildCartIcon(
          icon: Icons.shopping_cart_outlined,
          color: tokens.textSecondary,
          badgeColor: tokens.price,
          count: badgeCount,
        ),
        selectedIcon: _buildCartIcon(
          icon: Icons.shopping_cart_rounded,
          color: tokens.primary,
          badgeColor: tokens.price,
          count: badgeCount,
        ),
        label: l10n.navCart,
      ),
      SolidNavTab.mine => NavigationDestination(
        icon: Icon(Icons.person_outline_rounded, color: tokens.textSecondary),
        selectedIcon: Icon(Icons.person_rounded, color: tokens.primary),
        label: l10n.navMine,
      ),
    };
  }

  Widget _buildCartIcon({
    required IconData icon,
    required Color color,
    required Color badgeColor,
    required int count,
  }) {
    final baseIcon = Icon(icon, color: color);
    if (count <= 0) {
      return baseIcon;
    }
    return Badge(
      backgroundColor: badgeColor,
      label: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(fontSize: 10, color: Colors.white),
      ),
      child: baseIcon,
    );
  }
}
