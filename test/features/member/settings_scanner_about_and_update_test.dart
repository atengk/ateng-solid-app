/// 设置中心、三态更新覆层、原生扫一扫与关于双备案页面离线 Widget 测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/network/api_client_provider.dart';
import 'package:ateng_solid_app/core/platform/permission_service.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/app_version_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

Map<String, Object?> _bootConfig({
  String clientMode = 'AGGREGATED',
  bool mallEnabled = false,
  String tenantId = '10001',
}) {
  return <String, Object?>{
    'tenantEnabled': true,
    'effectiveTenantId': tenantId,
    'tenantName': '测试门店',
    'clientMode': clientMode,
    'wechatMpEnabled': false,
    'wechatAppEnabled': false,
    'appleLoginEnabled': false,
    'smsLoginEnabled': true,
    'mallEnabled': mallEnabled,
    'mockLoginEnabled': true,
    'publicTenantListEnabled': true,
  };
}

void main() {
  final filedBrand = BrandConfig(
    shortName: BrandConfig.current.shortName,
    appTitle: BrandConfig.current.appTitle,
    storagePrefix: BrandConfig.current.storagePrefix,
    urlScheme: BrandConfig.current.urlScheme,
    defaultPackageName: BrandConfig.current.defaultPackageName,
    markMode: BrandConfig.current.markMode,
    customLogoAsset: BrandConfig.current.customLogoAsset,
    primaryColorLight: BrandConfig.current.primaryColorLight,
    primaryColorDark: BrandConfig.current.primaryColorDark,
    legalEntityName: '示例科技有限公司',
    supportEmail: 'support@example.com',
    icpRecordNo: '沪ICP备20260001号-1',
    appFilingNo: '沪ICP备20260001号-2A',
    filingQueryUrl: 'https://beian.miit.gov.cn',
  );

  group('/settings 设置中心与缓存安全清理', () {
    testWidgets('外观/语言三态联动请求头、清缓存不触碰登录态与偏好、红点显隐', (tester) async {
      final cache = FakeCacheStorageFacade(cachedBytes: 2048);
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        cacheStorage: cache,
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfig());
          }
          if (request.path == '/app/auth/app-version/check') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'updateType': 'OPTIONAL',
                'latestVersionName': '1.4.0',
                'latestVersionCode': 60,
                'updateLog': '新版本体验优化',
                'downloadUrl': 'https://example.com/update',
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: null);
        }),
      );

      await tester.pumpWidget(harness.wrap(const SolidApp()));
      await tester.pumpAndSettle();
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();

      // 可选更新首次弹出弱提示，点击稍后再说保留设置页红点。
      expect(
        find.byKey(const ValueKey<String>('optional_update_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('optional_update_dismiss_button')),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      // 模拟存在登录令牌与已开启应用锁，验证清缓存绝不触碰。
      await container
          .read(secureTokenStorageProvider)
          .writeToken('keep-this-token');
      await container.read(appPreferencesProvider).setAppLockEnabled(true);

      container.read(appRouterProvider).go(AppRoutes.settings);
      await tester.pumpAndSettle();

      // 红点展示与缓存字节数展示。
      expect(
        find.byKey(const ValueKey<String>('settings_update_red_dot')),
        findsOneWidget,
      );
      expect(find.text('2.0 KB'), findsOneWidget);

      // 切换语言至 English，联动 Accept-Language 请求头。
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(container.read(apiRequestContextProvider).acceptLanguage, 'en-US');

      // 清理缓存后仅清图片/临时缓存，保留令牌、隐私同意、门店与应用锁。
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_clear_cache_button')),
      );
      await tester.pumpAndSettle();
      expect(cache.clearCallCount, 1);
      expect(find.text('0 B'), findsOneWidget);
      expect(
        await container.read(secureTokenStorageProvider).readToken(),
        'keep-this-token',
      );
      expect(
        await container.read(appPreferencesProvider).isPrivacyAccepted(),
        isTrue,
      );
      expect(
        await container.read(appPreferencesProvider).isAppLockEnabled(),
        isTrue,
      );
      expect(
        await container.read(appPreferencesProvider).getEffectiveTenantId(),
        '10001',
      );
    });
  });

  group('ForceUpdateOverlay 与 /about 关于双备案', () {
    testWidgets('FORCE 覆层不可关闭且仅跳系统外链；/about 展示双备案并跳查询页', (tester) async {
      final externalUrl = FakeExternalUrlFacade();
      var versionMode = 'FORCE';
      final harness = TestAppHarness(
        brand: filedBrand,
        externalUrl: externalUrl,
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfig());
          }
          if (request.path == '/app/auth/app-version/check') {
            return StubHttpResponse.jsonEnvelope(
              data: <String, Object?>{
                'updateType': versionMode,
                'latestVersionName': '2.0.0',
                'latestVersionCode': 99,
                'updateLog': '重大安全修复',
                'downloadUrl': 'https://example.com/store',
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: null);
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
        find.byKey(const ValueKey<String>('force_update_overlay')),
        findsOneWidget,
      );
      expect(find.text('重大安全修复'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('force_update_open_button')),
      );
      await tester.pump();
      expect(externalUrl.openedUrls, <String>['https://example.com/store']);

      // 切换回最新状态后进入 /about 验证双备案公示与跳转。
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      versionMode = 'UP_TO_DATE';
      await settleAsyncAction(
        tester,
        container.read(appVersionProvider.notifier).check(),
      );
      container.read(appRouterProvider).go(AppRoutes.about);
      await tester.pumpAndSettle();

      expect(find.text('v1.2.3 (45)'), findsOneWidget);
      expect(find.textContaining('沪ICP备20260001号-1'), findsOneWidget);
      expect(find.textContaining('沪ICP备20260001号-2A'), findsOneWidget);

      externalUrl.openedUrls.clear();
      await tester.tap(
        find.byKey(const ValueKey<String>('about_icp_filing_tile')),
      );
      await tester.pump();
      expect(externalUrl.openedUrls, <String>['https://beian.miit.gov.cn']);
    });
  });

  group('/scanner 原生扫一扫权限与安全分流', () {
    testWidgets('前置用途说明、永久拒绝跳设置、非白名单外链零外跳、聚合切店与无商城回首页', (tester) async {
      final externalUrl = FakeExternalUrlFacade();
      final permission = FakePermissionService(
        cameraStatus: AppPermissionStatus.denied,
        requestResult: AppPermissionStatus.permanentlyDenied,
      );
      ValueChanged<String>? emitScan;
      var clientMode = 'AGGREGATED';
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: '',
          wechatUniversalLink: '',
          deepLinkHost: 'app.example.com',
        ),
        externalUrl: externalUrl,
        permissionService: permission,
        scannerCameraBuilder: (context, onDetect) {
          emitScan = onDetect;
          return const SizedBox.expand(
            child: Center(child: Text('Stub Camera Preview')),
          );
        },
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(
              data: _bootConfig(
                clientMode: clientMode,
                tenantId: request.headers['X-Tenant-Id']?.toString() ?? '10001',
              ),
            );
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-scan',
                'expireIn': 3600,
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '扫码用户',
                'phoneBound': true,
                'isNewMember': false,
              },
            );
          }
          if (request.path == '/app/member/profile') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '扫码用户',
                'phoneBound': true,
                'registerChannel': 'MOCK',
                'createTime': '2026-12-28 12:00:00',
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: null);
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

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      final router = container.read(appRouterProvider);
      router.go(AppRoutes.scanner);
      await tester.pumpAndSettle();

      // 1. 首次进入展示前置用途说明，尚未调用 requestCameraPermission。
      expect(
        find.byKey(const ValueKey<String>('scanner_rationale_card')),
        findsOneWidget,
      );
      expect(permission.requestCallCount, 0);

      // 2. 拒绝且转为永久拒绝后温和引导跳转系统设置。
      await tester.tap(
        find.byKey(const ValueKey<String>('scanner_request_permission_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('scanner_permanent_denied_card')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('scanner_open_settings_button')),
      );
      await tester.pump();
      expect(permission.openSettingsCallCount, 1);

      // 3. 授权进入扫码预览，验证非白名单外链零自动外跳。
      permission.cameraStatus = AppPermissionStatus.granted;
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      router.go(AppRoutes.scanner);
      await tester.pumpAndSettle();
      expect(emitScan, isNotNull);

      emitScan!('https://phishing.example.net/login');
      await tester.pumpAndSettle();
      expect(find.text('未识别的应用二维码，仅支持门店或商品码'), findsOneWidget);
      expect(externalUrl.openedUrls, isEmpty);

      // 4. 已登录聚合态扫跨店码弹出二次确认。
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      emitScan!('${BrandConfig.current.urlScheme}://open?t=20002');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('scanner_switch_store_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('scanner_switch_store_confirm')),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
      expect(container.read(appLockProvider).enabled, isFalse);

      // 5. 纯会员态扫商品码友好提示未开通商城并返回首页。
      clientMode = 'STANDALONE';
      router.go(AppRoutes.scanner);
      await tester.pumpAndSettle();
      emitScan!('t=20002&p=8888');
      await tester.pumpAndSettle();
      expect(find.text('当前门店未开通商城服务'), findsOneWidget);
      expect(router.state.uri.path, AppRoutes.home);
    });
  });
}
