/// 隐私冷启动门禁、离线合规文档、启动兜底、4/2 Tab 映射与门店切换测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/app/shell/solid_bottom_nav_bar.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/features/member/providers/legal_docs_provider.dart';
import 'package:ateng_solid_app/features/member/providers/tenant_boot_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_platform_facades.dart';
import '../support/stub_http_client_adapter.dart';

void main() {
  const customBrand = BrandConfig(
    shortName: 'NovaSolid',
    appTitle: 'NovaSolid App',
    storagePrefix: 'nova_solid',
    urlScheme: 'novasolid',
    defaultPackageName: 'com.nova.solid.app',
    markMode: BrandMarkMode.defaultMark,
    customLogoAsset: '',
    primaryColorLight: Color(0xFF1D4ED8),
    primaryColorDark: Color(0xFF3B82F6),
    legalEntityName: 'Nova Tech Co.',
    supportEmail: 'help@nova.example',
    icpRecordNo: 'ICP-20260001',
    appFilingNo: 'APP-20260001',
    filingQueryUrl: 'https://beian.miit.gov.cn',
  );

  group('合规文档与回跳清洗', () {
    test('双语合规文档动态插值品牌与备案信息', () {
      final zhPrivacy = buildLegalDocument(
        type: LegalDocType.privacy,
        brand: customBrand,
        languageCode: 'zh',
      );
      expect(zhPrivacy.title, '隐私保护政策');
      expect(zhPrivacy.legalEntityName, 'Nova Tech Co.');
      expect(zhPrivacy.supportEmail, 'help@nova.example');
      expect(zhPrivacy.icpRecordNo, 'ICP-20260001');
      expect(zhPrivacy.appFilingNo, 'APP-20260001');

      final enTerms = buildLegalDocument(
        type: LegalDocType.terms,
        brand: customBrand,
        languageCode: 'en',
      );
      expect(enTerms.title, 'Terms of Service');
      expect(
        enTerms.sections.first.paragraphs.first.contains('NovaSolid'),
        isTrue,
      );
    });

    test('sanitizeRedirectTarget 阻止 /login、/privacy-gate 与外部链接', () {
      expect(AppRoutes.sanitizeRedirectTarget('/login'), AppRoutes.home);
      expect(AppRoutes.sanitizeRedirectTarget('/privacy-gate'), AppRoutes.home);
      expect(
        AppRoutes.sanitizeRedirectTarget('https://evil.example/x'),
        AppRoutes.home,
      );
      expect(
        AppRoutes.sanitizeRedirectTarget('//evil.example'),
        AppRoutes.home,
      );
      expect(AppRoutes.sanitizeRedirectTarget('/stores'), '/stores');
    });
  });

  group('隐私冷启动门禁与零抢跑', () {
    testWidgets('未同意前零安全存储读取、零微信注册、零网络请求；拒绝态双端退出差异', (tester) async {
      final androidHarness = TestAppHarness(
        brand: customBrand,
        platform: TargetPlatform.android,
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: 'wx_test_app_id',
          wechatUniversalLink: 'https://example.com/wechat/',
          deepLinkHost: 'example.com',
        ),
      );
      await tester.pumpWidget(
        androidHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();

      expect(androidHarness.secureStore.readCount, 0);
      expect(androidHarness.wechat.registerCallCount, 0);
      expect(androidHarness.httpAdapter.requests, isEmpty);

      // 拒绝态不闪退，Android 展示温和退出按钮，且可打开三份离线合规文档。
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_disagree')),
      );
      await tester.pumpAndSettle();
      expect(find.text('未同意隐私保护协议'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('privacy_gate_exit')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('privacy_gate_exit')));
      await tester.pump();
      expect(androidHarness.exitFacade.exitCallCount, 1);

      // 拒绝态下打开离线隐私政策文档并验证品牌插值与零网络请求。
      await tester.tap(
        find.byKey(const ValueKey<String>('legal_link_privacy')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nova Tech Co.'), findsOneWidget);
      expect(find.text('help@nova.example'), findsOneWidget);
      expect(androidHarness.httpAdapter.requests, isEmpty);

      // iOS 拒绝态严禁展示退出按钮。
      final iosHarness = TestAppHarness(
        brand: customBrand,
        platform: TargetPlatform.iOS,
      );
      await tester.pumpWidget(
        iosHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_disagree')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('privacy_gate_exit')),
        findsNothing,
      );
    });
  });

  group('单例路由、4/2 Tab 动态映射与 128001 降级', () {
    testWidgets('注入模拟商城分支验真 4 Tab ⇄ 2 Tab 切换且 GoRouter 实例不变', (tester) async {
      var mallEnabled = true;
      final cartHooks = FakeCartLifecycleHooks(initialCount: 3);
      final harness = TestAppHarness(
        cartHooks: cartHooks,
        mallExtension: MallShellExtension(
          categoryBranch: StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.category,
                builder: (_, _) => const Scaffold(
                  body: Center(child: Text('Test Category Branch')),
                ),
              ),
            ],
          ),
          cartBranch: StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.cart,
                builder: (_, _) => const Scaffold(
                  body: Center(child: Text('Test Cart Branch')),
                ),
              ),
            ],
          ),
        ),
        httpAdapter: StubHttpClientAdapter((request) {
          return StubHttpResponse.jsonEnvelope(
            data: <String, Object?>{
              'tenantEnabled': true,
              'effectiveTenantId': '10001',
              'tenantName': '商城旗舰店',
              'clientMode': 'AGGREGATED',
              'wechatMpEnabled': false,
              'wechatAppEnabled': false,
              'appleLoginEnabled': false,
              'smsLoginEnabled': true,
              'mallEnabled': mallEnabled,
              'mockLoginEnabled': false,
              'publicTenantListEnabled': true,
            },
          );
        }),
      );

      await tester.pumpWidget(
        harness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      final routerBefore = container.read(appRouterProvider);

      // 同意隐私后应展示 4 Tab 及购物车角标 3。
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.text('3'), findsOneWidget);
      expect(
        identical(routerBefore, container.read(appRouterProvider)),
        isTrue,
      );

      // 切换到商城分支“分类”，再触发 128001 降级为纯会员 2 Tab。
      await tester.tap(find.text('分类'));
      await tester.pumpAndSettle();
      expect(find.text('Test Category Branch'), findsOneWidget);

      mallEnabled = false;
      await container.read(tenantBootProvider.notifier).handleMallNotGranted();
      await tester.pumpAndSettle();

      expect(cartHooks.clearCallCount, 1);
      expect(find.byType(NavigationDestination), findsNWidgets(2));
      expect(find.text('Test Category Branch'), findsNothing);
      expect(
        identical(routerBefore, container.read(appRouterProvider)),
        isTrue,
      );

      // 验证双向映射纯函数在 4/2 切换时始终指向正确分支。
      expect(
        mapVisibleIndexToBranchIndex(
          visibleIndex: 1,
          hasMallBranches: true,
          mallEnabled: false,
        ),
        3,
      );
      expect(
        mapBranchIndexToVisibleIndex(
          branchIndex: 3,
          hasMallBranches: true,
          mallEnabled: false,
        ),
        1,
      );
    });
  });

  group('启动兜底覆层与聚合/独立门店切换', () {
    testWidgets('101005 展示兜底覆层并允许进入 /stores 单活切店清态', (tester) async {
      var failOldTenant = true;
      final authBridge = FakeAuthSessionBridge(loggedIn: true);
      final harness = TestAppHarness(
        authBridge: authBridge,
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/tenants') {
            return StubHttpResponse.jsonEnvelope(
              data: const <Map<String, Object?>>[
                <String, Object?>{
                  'tenantId': '20002',
                  'tenantCode': 'STORE-B',
                  'tenantName': '可用门店 B',
                },
              ],
            );
          }
          if (failOldTenant && request.headers['X-Tenant-Id'] != '20002') {
            return StubHttpResponse.jsonEnvelope(
              code: 101005,
              msg: 'tenant disabled',
              traceId: 'trace-101005',
            );
          }
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'tenantEnabled': true,
              'effectiveTenantId': '20002',
              'tenantName': '可用门店 B',
              'clientMode': 'AGGREGATED',
              'wechatMpEnabled': false,
              'wechatAppEnabled': false,
              'appleLoginEnabled': false,
              'smsLoginEnabled': true,
              'mallEnabled': false,
              'mockLoginEnabled': false,
              'publicTenantListEnabled': true,
            },
          );
        }),
      );

      await tester.pumpWidget(
        harness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();

      expect(find.text('当前门店暂不可用'), findsOneWidget);
      expect(find.textContaining('trace-101005'), findsOneWidget);

      await tester.tap(find.text('切换门店'));
      await tester.pumpAndSettle();
      expect(find.text('可用门店 B'), findsOneWidget);

      // 模拟已登录后切店，验证二次确认与全链路清理。
      authBridge.loggedIn = true;
      failOldTenant = false;
      await tester.tap(find.byKey(const ValueKey<String>('store_item_20002')));
      await tester.pumpAndSettle();
      expect(find.text('切换门店将退出登录'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('stores_confirm_switch_button')),
      );
      await tester.pumpAndSettle();
      expect(authBridge.logoutCallCount, greaterThanOrEqualTo(1));
      expect(harness.cartHooks.clearCallCount, greaterThanOrEqualTo(1));
      expect(harness.appLockBridge.resetCallCount, greaterThanOrEqualTo(1));
      expect(find.text('可用门店 B'), findsWidgets);
    });

    testWidgets('独立品牌 App 模式隐藏切换门店入口并阻断访问 /stores', (tester) async {
      final harness = TestAppHarness(
        httpAdapter: StubHttpClientAdapter((_) {
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'tenantEnabled': true,
              'effectiveTenantId': '30001',
              'tenantName': '独立品牌店',
              'clientMode': 'STANDALONE',
              'wechatMpEnabled': false,
              'wechatAppEnabled': false,
              'appleLoginEnabled': false,
              'smsLoginEnabled': true,
              'mallEnabled': false,
              'mockLoginEnabled': false,
              'publicTenantListEnabled': true,
            },
          );
        }),
      );

      await tester.pumpWidget(
        harness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('home_switch_store_button')),
        findsNothing,
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      final router = container.read(appRouterProvider);
      router.go(AppRoutes.stores);
      await tester.pumpAndSettle();
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.home,
      );
    });
  });
}
