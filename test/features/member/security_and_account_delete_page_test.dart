/// 安全中心、第三方身份管理、双轨自助注销与生物识别锁屏遮罩 Widget 测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

Map<String, Object?> _bootConfig() => const <String, Object?>{
  'tenantEnabled': true,
  'effectiveTenantId': '10001',
  'tenantName': '安全测试门店',
  'clientMode': 'AGGREGATED',
  'wechatMpEnabled': false,
  'wechatAppEnabled': true,
  'appleLoginEnabled': true,
  'smsLoginEnabled': true,
  'mallEnabled': false,
  'mockLoginEnabled': true,
  'publicTenantListEnabled': true,
};

Map<String, Object?> _loginJson() => const <String, Object?>{
  'tokenName': 'satoken-app',
  'tokenValue': 'tok-sec',
  'expireIn': 3600,
  'memberId': '7001',
  'memberNo': 'M7001',
  'nickname': '安全用户',
  'phoneBound': true,
  'isNewMember': false,
};

Map<String, Object?> _profileJson({bool phoneBound = true}) =>
    <String, Object?>{
      'memberId': '7001',
      'memberNo': 'M7001',
      'nickname': '安全用户',
      'gender': 2,
      'phoneBound': phoneBound,
      'phoneMasked': phoneBound ? '138****8000' : null,
      'registerChannel': phoneBound ? 'SMS' : 'APPLE',
      'createTime': '2026-12-28 12:00:00',
    };

void main() {
  group('/member/security 账号安全中心', () {
    testWidgets('底部弹窗绑手机 127003、身份补绑 127024、最后凭证禁解绑及无硬件降级提示', (tester) async {
      final biometric = FakeBiometricAuthFacade(supported: false);
      final harness = TestAppHarness(
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: 'wx_test_app_id',
          wechatUniversalLink: 'https://example.com/wechat/',
          deepLinkHost: 'example.com',
        ),
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        platform: TargetPlatform.iOS,
        biometric: biometric,
        httpAdapter: StubHttpClientAdapter((request) {
          return switch ((request.method, request.path)) {
            ('GET', '/app/auth/boot-config') => StubHttpResponse.jsonEnvelope(
              data: _bootConfig(),
            ),
            ('POST', '/app/auth/mock/login') => StubHttpResponse.jsonEnvelope(
              data: _loginJson(),
            ),
            ('GET', '/app/member/profile') => StubHttpResponse.jsonEnvelope(
              data: _profileJson(),
            ),
            ('GET', '/app/member/identities') => StubHttpResponse.jsonEnvelope(
              data: const <Map<String, Object?>>[
                <String, Object?>{
                  'channelType': 'APPLE',
                  'boundTime': '2026-12-28 10:00:00',
                  'unbindable': false,
                },
              ],
            ),
            ('POST', '/app/member/bind-phone') => StubHttpResponse.jsonEnvelope(
              code: 127003,
              msg: 'phone already bound',
            ),
            ('POST', '/app/member/bind-wx-app') =>
              StubHttpResponse.jsonEnvelope(
                code: 127024,
                msg: 'identity already bound',
              ),
            _ => StubHttpResponse.jsonEnvelope(data: null),
          };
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
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      container.read(appRouterProvider).go(AppRoutes.memberSecurity);
      await tester.pumpAndSettle();

      // 不可解绑身份按钮处于禁用状态并展示底线提示。
      final unbindBtn = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey<String>('security_unbind_APPLE_button')),
      );
      expect(unbindBtn.onPressed, isNull);
      expect(find.textContaining('至少保留一种可用登录方式'), findsOneWidget);

      // 底部弹窗绑定手机号命中 127003 时内联提示冲突不可合并。
      await tester.tap(
        find.byKey(const ValueKey<String>('security_bind_phone_button')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('bind_phone_input')),
        '13900139000',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('bind_phone_code_input')),
        '123456',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('bind_phone_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('bind_phone_error_banner')),
        findsOneWidget,
      );
      expect(find.textContaining('不支持自动合并'), findsOneWidget);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();

      // 补绑微信 App 命中 127024 清晰提示不可合并。
      await tester.tap(
        find.byKey(const ValueKey<String>('security_bind_WECHAT_APP_button')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('该第三方身份已被同门店其他账号绑定'), findsOneWidget);

      // 无硬件支持时开启应用锁弹出优雅降级提示。
      await tester.tap(
        find.byKey(const ValueKey<String>('security_app_lock_switch')),
      );
      await tester.pumpAndSettle();
      expect(find.text('当前设备不支持生物识别或锁屏密码验证'), findsOneWidget);
    });
  });

  group('/member/account-delete 双轨自助注销与逃生口', () {
    testWidgets('纯三方轨 127027 复验直返、127026 阻断与注销成功保留隐私偏好', (tester) async {
      var deleteCode = 127026;
      final harness = TestAppHarness(
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: 'wx_test_app_id',
          wechatUniversalLink: 'https://example.com/wechat/',
          deepLinkHost: 'example.com',
        ),
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        httpAdapter: StubHttpClientAdapter((request) {
          return switch ((request.method, request.path)) {
            ('GET', '/app/auth/boot-config') => StubHttpResponse.jsonEnvelope(
              data: _bootConfig(),
            ),
            ('POST', '/app/auth/mock/login') => StubHttpResponse.jsonEnvelope(
              data: _loginJson(),
            ),
            ('GET', '/app/member/profile') => StubHttpResponse.jsonEnvelope(
              data: _profileJson(phoneBound: false),
            ),
            ('POST', '/app/member/account/delete') =>
              deleteCode == 200
                  ? StubHttpResponse.jsonEnvelope(data: null)
                  : StubHttpResponse.jsonEnvelope(
                      code: deleteCode,
                      msg: deleteCode == 127026
                          ? '存在 1 笔在途订单'
                          : 'reauth required',
                    ),
            _ => StubHttpResponse.jsonEnvelope(data: null),
          };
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
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await container
          .read(appLockProvider.notifier)
          .enable(localizedReason: '启用');
      container.read(appRouterProvider).go(AppRoutes.memberAccountDelete);
      await tester.pumpAndSettle();

      // 勾选确认并命中 127026 阻断提示。
      await tester.tap(
        find.byKey(const ValueKey<String>('delete_account_confirm_checkbox')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('delete_account_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('存在 1 笔在途订单'), findsOneWidget);

      // 命中 127027 弹窗直跳 /login?reauth=1&redirect=/member/account-delete。
      deleteCode = 127027;
      await tester.tap(
        find.byKey(const ValueKey<String>('delete_account_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('delete_account_reauth_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('delete_account_reauth_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('login_reauth_banner')),
        findsOneWidget,
      );

      // 复验重登直返注销向导并成功注销。
      deleteCode = 200;
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_agreement_checkbox')),
      );
      await tester.pump();
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_mock_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(appRouterProvider).state.uri.path,
        AppRoutes.memberAccountDelete,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('delete_account_confirm_checkbox')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('delete_account_submit_button')),
      );
      await tester.pumpAndSettle();

      // 注销后回到游客首页、关闭应用锁，但仍保留隐私同意标记。
      expect(
        container
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri
            .path,
        AppRoutes.home,
      );
      expect(container.read(authSessionProvider).isLoggedIn, isFalse);
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(
        await container.read(appPreferencesProvider).isPrivacyAccepted(),
        isTrue,
      );
    });

    testWidgets('BiometricLockOverlay 支持底部逃生口退出登录并关闭应用锁', (tester) async {
      final harness = TestAppHarness(
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: 'wx_test_app_id',
          wechatUniversalLink: 'https://example.com/wechat/',
          deepLinkHost: 'example.com',
        ),
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        httpAdapter: StubHttpClientAdapter((request) {
          return switch ((request.method, request.path)) {
            ('GET', '/app/auth/boot-config') => StubHttpResponse.jsonEnvelope(
              data: _bootConfig(),
            ),
            ('POST', '/app/auth/mock/login') => StubHttpResponse.jsonEnvelope(
              data: _loginJson(),
            ),
            ('GET', '/app/member/profile') => StubHttpResponse.jsonEnvelope(
              data: _profileJson(),
            ),
            _ => StubHttpResponse.jsonEnvelope(data: null),
          };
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
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await container
          .read(appLockProvider.notifier)
          .enable(localizedReason: '启用');
      await container
          .read(appLockProvider.notifier)
          .initializeForAuthenticatedSession();
      await tester.pumpAndSettle();

      expect(find.text('应用已锁定'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('biometric_escape_logout_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('biometric_escape_confirm_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('应用已锁定'), findsNothing);
      expect(container.read(authSessionProvider).isLoggedIn, isFalse);
      expect(container.read(appLockProvider).enabled, isFalse);
    });
  });
}
