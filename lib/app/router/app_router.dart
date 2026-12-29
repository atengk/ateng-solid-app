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

import '../../core/hooks/mall_slots.dart';
import '../../core/platform/platform_providers.dart';
import '../../core/routing/entry_link_parser.dart';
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
import '../../features/member/providers/entry_link_coordinator.dart';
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

  /// 是否具备任一商城页面能力（双 Tab 或已注册的商城顶层路由）。
  bool get hasMallCapability => hasMallTabs || extraTopRoutes.isNotEmpty;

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
    // 扩展槽位挂载分类与购物车双分支（纯会员态默认 MallShellExtension.empty，仅挂载 2 分支）。
    if (mallExtension.hasMallTabs) mallExtension.categoryBranch!,
    if (mallExtension.hasMallTabs) mallExtension.cartBranch!,
    // === EXT:MALL:START ===
    // 商城模块启用后由 lib/app/mall_wiring.dart 经 mallShellExtensionProvider 注入上述分支。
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

  // 记录最近一次合法站内路径，用于在避让支付 SDK 回调时防 LateInitializationError。
  var lastValidLocation = AppRoutes.privacyGate;

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.privacyGate,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final path = state.uri.path;

      final customScheme = ref.read(brandConfigProvider).urlScheme;

      // 0. 显式避让微信/支付宝原生支付回调（如 <scheme>://safepay），保持原站内页不变。
      if (EntryLinkParser.isPaymentCallbackUri(
        state.uri,
        customScheme: customScheme,
      )) {
        return lastValidLocation;
      }

      // 0.5. 识别外部 Deep Link / Universal Link 入口，暂存至协调器等待引导就绪后重放。
      if (EntryLinkParser.isExternalEntryUri(
        state.uri,
        customScheme: customScheme,
      )) {
        final env = ref.read(appEnvProvider);
        final parsed = EntryLinkParser.parseUri(
          state.uri,
          allowedDeepLinkHost: env.deepLinkHost,
          customScheme: customScheme,
        );
        final target = parsed.target;
        if (parsed.recognized && target != null) {
          // 帧后入队，避免 redirect 在 widget build 阶段同步修改 Provider 状态。
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref
                .read(entryLinkCoordinatorProvider.notifier)
                .enqueuePendingTarget(target);
          });
        }
        final privacyStatus = ref.read(privacyProvider);
        final fallback = privacyStatus == PrivacyStatus.accepted
            ? AppRoutes.home
            : AppRoutes.privacyGate;
        lastValidLocation = fallback;
        return fallback;
      }

      // 1. 合规文档路由显式豁免隐私门禁，确保未同意与拒绝态均可断网阅读。
      if (AppRoutes.isLegalRoute(path)) {
        lastValidLocation = state.uri.toString();
        return null;
      }

      // 2. 隐私门禁未同意前拦截所有业务路由至 /privacy-gate。
      final privacyStatus = ref.read(privacyProvider);
      if (privacyStatus != PrivacyStatus.accepted) {
        lastValidLocation = AppRoutes.privacyGate;
        return path == AppRoutes.privacyGate ? null : AppRoutes.privacyGate;
      }

      // 3. 同意隐私后离开门禁页进入首页。
      if (path == AppRoutes.privacyGate) {
        lastValidLocation = AppRoutes.home;
        return AppRoutes.home;
      }

      final bootState = ref.read(tenantBootProvider);

      // 4. 商城能力门控：/cart 需完整双 Tab；其余 /category 与 /mall/** 需具备商城能力且门店开通套餐。
      if (AppRoutes.isMallRoute(path)) {
        final mallEnabled = bootState.config?.mallEnabled ?? false;
        final routeAllowed = path == AppRoutes.cart
            ? mallExtension.hasMallTabs
            : mallExtension.hasMallCapability;
        if (!routeAllowed || !mallEnabled) {
          lastValidLocation = AppRoutes.home;
          return AppRoutes.home;
        }
      }

      // 5. 独立品牌 App 或未开放公开列表时阻止进入 /stores 切换门店。
      if (path == AppRoutes.stores &&
          bootState.config != null &&
          !bootState.allowStoresRoute) {
        lastValidLocation = AppRoutes.home;
        return AppRoutes.home;
      }

      final authState = ref.read(authSessionProvider);

      // 6. 受保护会员路由未登录时统一重定向登录页并携带回跳地址。
      if (AppRoutes.requiresAuth(path) && !authState.isLoggedIn) {
        final loginLocation = AppRoutes.buildLoginLocation(
          redirect: state.uri.toString(),
        );
        lastValidLocation = loginLocation;
        return loginLocation;
      }

      // 7. 已登录且非近期身份复验（reauth=1）时离开登录页直返目标地址。
      if (path == AppRoutes.login &&
          authState.isLoggedIn &&
          state.uri.queryParameters['reauth'] != '1') {
        final targetLocation = AppRoutes.sanitizeRedirectTarget(
          state.uri.queryParameters['redirect'],
        );
        lastValidLocation = targetLocation;
        return targetLocation;
      }

      lastValidLocation = state.uri.toString();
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
      ...mallExtension.extraTopRoutes,
      // === EXT:MALL:START ===
      // 商城模块启用后由 lib/app/mall_wiring.dart 经 mallShellExtensionProvider 注入顶层路由。
      // === EXT:MALL:END ===
    ],
  );

  // 绑定单飞 401/127002 防嵌套登录跳转回调，并提前激活会话、应用锁与商城钩子桥接。
  ref.read(appLockProvider.notifier);
  ref.read(mallSessionBootstrapProvider);
  ref.read(authSessionProvider.notifier).attachLoginNavigator(() {
    final config = router.routerDelegate.currentConfiguration;
    final currentUri = config.isEmpty ? config.uri : router.state.uri;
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
