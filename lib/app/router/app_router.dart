/// 全应用单例 `GoRouter` 配置与 `EXT:MALL` 静态分支扩展锚点。
///
/// 关键约束：
/// - 路由实例由 [appRouterProvider] 唯一持有，通过 `refreshListenable` 响应隐私与启动状态变更，
///   严禁随状态变化重建 `GoRouter`；
/// - `/legal/:docType` 显式豁免隐私冷启动门禁拦截，保证未同意与拒绝态均可断网阅读；
/// - 纯会员运行态零假占位商城页，仅保留 [MallShellExtension] 注入接缝与围栏锚点。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/member/pages/about_page.dart';
import '../../features/member/pages/account_delete_page.dart';
import '../../features/member/pages/home_page.dart';
import '../../features/member/pages/legal_doc_page.dart';
import '../../features/member/pages/login_page.dart';
import '../../features/member/pages/member_profile_page.dart';
import '../../features/member/pages/member_security_page.dart';
import '../../features/member/pages/mine_page.dart';
import '../../features/member/pages/privacy_gate_page.dart';
import '../../features/member/pages/scanner_page.dart';
import '../../features/member/pages/settings_page.dart';
import '../../features/member/pages/stores_page.dart';
import '../../features/member/providers/app_lock_provider.dart';
import '../../features/member/providers/auth_session_provider.dart';
import '../../features/member/providers/legal_docs_provider.dart';
import '../../features/member/providers/privacy_provider.dart';
import '../../features/member/providers/tenant_boot_provider.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

/// 可选商城路由分支扩展槽位（纯会员运行态默认空集合，绝不创建假占位商城页）。
final class MallShellExtension {
  /// 构造商城扩展槽位。
  const MallShellExtension({
    this.categoryBranch,
    this.cartBranch,
    this.extraTopRoutes = const <RouteBase>[],
  });

  /// 分类 Tab 分支（对应 `/category`）。
  final StatefulShellBranch? categoryBranch;

  /// 购物车 Tab 分支（对应 `/cart`）。
  final StatefulShellBranch? cartBranch;

  /// 顶层商城二级路由列表（如 `/mall/...`）。
  final List<RouteBase> extraTopRoutes;

  /// 是否完整安装了分类与购物车双商城分支。
  bool get hasMallTabs => categoryBranch != null && cartBranch != null;

  /// 默认空扩展实现（纯会员骨架运行态）。
  static const MallShellExtension empty = MallShellExtension();
}

/// 商城路由分支扩展提供者（下游商城模块与离线测试可覆写注入真实/模拟分支）。
final mallShellExtensionProvider = Provider<MallShellExtension>(
  (ref) => MallShellExtension.empty,
);

/// 供 `GoRouter.refreshListenable` 订阅的状态变更通知器。
final class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

/// 全应用唯一单例 `GoRouter` 提供者。
final appRouterProvider = Provider<GoRouter>((ref) {
  final mallExtension = ref.read(mallShellExtensionProvider);
  final refreshNotifier = _RouterRefreshNotifier();

  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'rootNav');
  final homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'homeNav');
  final mineNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'mineNav');

  ref.listen<PrivacyStatus>(
    privacyProvider,
    (previous, next) => refreshNotifier.trigger(),
  );
  ref.listen<TenantBootState>(
    tenantBootProvider,
    (previous, next) => refreshNotifier.trigger(),
  );
  ref.listen<AuthSessionState>(
    authSessionProvider,
    (previous, next) => refreshNotifier.trigger(),
  );

  final branches = <StatefulShellBranch>[
    StatefulShellBranch(
      navigatorKey: homeNavigatorKey,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const HomePage(),
        ),
      ],
    ),
    // === EXT:MALL:START ===
    // 商城模块启用后在此静态挂载分类与购物车双分支；纯会员态默认空集合。
    if (mallExtension.hasMallTabs) mallExtension.categoryBranch!,
    if (mallExtension.hasMallTabs) mallExtension.cartBranch!,
    // === EXT:MALL:END ===
    StatefulShellBranch(
      navigatorKey: mineNavigatorKey,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.mine,
          builder: (context, state) => const MinePage(),
        ),
      ],
    ),
  ];

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.privacyGate,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final path = state.uri.path;

      // 1. 合规文档路由显式豁免隐私门禁，确保未同意与拒绝态均可断网阅读。
      if (AppRoutes.isLegalRoute(path)) {
        return null;
      }

      // 2. 隐私门禁未同意前拦截所有业务路由至 /privacy-gate。
      final privacyStatus = ref.read(privacyProvider);
      if (privacyStatus != PrivacyStatus.accepted) {
        return path == AppRoutes.privacyGate ? null : AppRoutes.privacyGate;
      }

      // 3. 同意隐私后离开门禁页进入首页。
      if (path == AppRoutes.privacyGate) {
        return AppRoutes.home;
      }

      final bootState = ref.read(tenantBootProvider);

      // 4. 商城分支未挂载或门店未开通 mall 套餐时，阻断所有商城路由并回到首页。
      if (AppRoutes.isMallRoute(path)) {
        final mallEnabled = bootState.config?.mallEnabled ?? false;
        if (!mallExtension.hasMallTabs || !mallEnabled) {
          return AppRoutes.home;
        }
      }

      // 5. 独立品牌 App 或未开放公开列表时阻止进入 /stores 切换门店。
      if (path == AppRoutes.stores &&
          bootState.config != null &&
          !bootState.allowStoresRoute) {
        return AppRoutes.home;
      }

      final authState = ref.read(authSessionProvider);

      // 6. 受保护会员路由未登录时统一重定向登录页并携带回跳地址。
      if (AppRoutes.requiresAuth(path) && !authState.isLoggedIn) {
        return AppRoutes.buildLoginLocation(redirect: state.uri.toString());
      }

      // 7. 已登录且非近期身份复验（reauth=1）时离开登录页直返目标地址。
      if (path == AppRoutes.login &&
          authState.isLoggedIn &&
          state.uri.queryParameters['reauth'] != '1') {
        return AppRoutes.sanitizeRedirectTarget(
          state.uri.queryParameters['redirect'],
        );
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.privacyGate,
        builder: (context, state) => const PrivacyGatePage(),
      ),
      GoRoute(
        path: '${AppRoutes.legalPrefix}/:docType',
        builder: (context, state) {
          final docType =
              LegalDocType.fromSlug(state.pathParameters['docType']) ??
              LegalDocType.privacy;
          return LegalDocPage(docType: docType);
        },
      ),
      GoRoute(
        path: AppRoutes.stores,
        builder: (context, state) => const StoresPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => LoginPage(
          redirectTarget: AppRoutes.sanitizeRedirectTarget(
            state.uri.queryParameters['redirect'],
          ),
          reauth: state.uri.queryParameters['reauth'] == '1',
        ),
      ),
      GoRoute(
        path: AppRoutes.memberProfile,
        builder: (context, state) => const MemberProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.memberSecurity,
        builder: (context, state) => const MemberSecurityPage(),
      ),
      GoRoute(
        path: AppRoutes.memberAccountDelete,
        builder: (context, state) => const AccountDeletePage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutPage(),
      ),
      GoRoute(
        path: AppRoutes.scanner,
        builder: (context, state) => const ScannerPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: branches,
      ),
      // === EXT:MALL:START ===
      ...mallExtension.extraTopRoutes,
      // === EXT:MALL:END ===
    ],
  );

  // 绑定单飞 401/127002 防嵌套登录跳转回调，并提前激活会话与应用锁桥接。
  ref.read(appLockProvider.notifier);
  ref.read(authSessionProvider.notifier).attachLoginNavigator(() {
    final currentUri = router.routerDelegate.currentConfiguration.uri;
    if (currentUri.path == AppRoutes.login) {
      return;
    }
    router.go(AppRoutes.buildLoginLocation(redirect: currentUri.toString()));
  });

  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });

  return router;
});
