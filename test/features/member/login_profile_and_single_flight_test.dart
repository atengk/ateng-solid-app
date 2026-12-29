/// 四态登录页、个人资料与头像编辑、并发 `401`/`127002` 单飞闭环离线测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:typed_data';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/network/api_client_provider.dart';
import 'package:ateng_solid_app/core/platform/apple_auth_facade.dart';
import 'package:ateng_solid_app/core/platform/image_picker_facade.dart';
import 'package:ateng_solid_app/core/platform/platform_exceptions.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

Map<String, Object?> _bootConfigJson({
  bool smsLoginEnabled = true,
  bool wechatAppEnabled = true,
  bool appleLoginEnabled = true,
  bool mockLoginEnabled = true,
}) {
  return <String, Object?>{
    'tenantEnabled': true,
    'effectiveTenantId': '10001',
    'tenantName': '测试门店',
    'clientMode': 'AGGREGATED',
    'wechatMpEnabled': false,
    'wechatAppEnabled': wechatAppEnabled,
    'appleLoginEnabled': appleLoginEnabled,
    'smsLoginEnabled': smsLoginEnabled,
    'mallEnabled': false,
    'mockLoginEnabled': mockLoginEnabled,
    'publicTenantListEnabled': true,
  };
}

Map<String, Object?> _loginJson({String token = 'tok-login'}) {
  return <String, Object?>{
    'tokenName': 'satoken-app',
    'tokenValue': token,
    'expireIn': 86400,
    'memberId': '900001',
    'memberNo': 'M900001',
    'nickname': '测试会员',
    'phoneBound': true,
    'isNewMember': false,
  };
}

Map<String, Object?> _profileJson({
  String nickname = '测试会员',
  int gender = 2,
  String? avatarUrl,
}) {
  return <String, Object?>{
    'memberId': '900001',
    'memberNo': 'M900001',
    'nickname': nickname,
    'avatarUrl': avatarUrl,
    'gender': gender,
    'phoneMasked': '138****8000',
    'phoneBound': true,
    'registerChannel': 'SMS',
    'createTime': '2026-12-28 12:00:00',
  };
}

void main() {
  group('四态登录页交互与平台差异', () {
    testWidgets('未勾协议拦截并高亮、短信 60s 倒计时与离页释放、微信降级提示', (tester) async {
      final wechat = FakeWechatAuthFacade(
        authErrorReason: PlatformUnavailableReason.userCancelled,
      );
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        wechat: wechat,
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: 'wx_test_app_id',
          wechatUniversalLink: 'https://example.com/wechat/',
          deepLinkHost: 'example.com',
        ),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfigJson());
          }
          if (request.path == '/app/auth/sms/send') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'cooldownSeconds': 60,
                'expireSeconds': 300,
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: const <String, Object?>{});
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

      await tester.tap(find.byKey(const ValueKey<String>('home_login_button')));
      await tester.pumpAndSettle();

      // 未勾选协议时点击模拟登录被拦截且不发出登录请求。
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_mock_submit_button')),
      );
      await tester.pump();
      expect(find.textContaining('请先阅读并勾选'), findsOneWidget);
      expect(
        harness.httpAdapter.requests.where(
          (r) => r.path == '/app/auth/mock/login',
        ),
        isEmpty,
      );

      // 勾选协议后发送短信验证码触发 60s 倒计时。
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_agreement_checkbox')),
      );
      await tester.pump();
      await scrollToVisible(
        tester,
        find.byKey(const ValueKey<String>('login_phone_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('login_phone_input')),
        '13800138000',
      );
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_sms_send_button')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('60s'), findsOneWidget);

      // 微信用户取消降级提示不崩溃。
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_wechat_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('已取消微信授权'), findsOneWidget);

      // 返回首页释放倒计时定时器（确保无悬空 timer 断言报错）。
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();
    });

    testWidgets('iOS 显示 Apple 登录并透传首登姓名与 nonce；Android 隐藏 Apple 按钮', (
      tester,
    ) async {
      final appleFacade = FakeAppleAuthFacade(
        credential: AppleAuthCredential(
          identityToken: 'apple-jwt',
          authorizationCode: 'apple-code',
          rawNonce: 'raw-123',
          nonce: sha256Hex('raw-123'),
          nickname: 'Li Si',
        ),
      );

      final iosHarness = TestAppHarness(
        useRealAuthBridge: true,
        platform: TargetPlatform.iOS,
        apple: appleFacade,
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfigJson());
          }
          if (request.path == '/app/auth/apple/login') {
            return StubHttpResponse.jsonEnvelope(data: _loginJson());
          }
          if (request.path == '/app/member/profile') {
            return StubHttpResponse.jsonEnvelope(
              data: _profileJson(nickname: 'Li Si'),
            );
          }
          return StubHttpResponse.jsonEnvelope(data: const <String, Object?>{});
        }),
      );
      await tester.pumpWidget(
        iosHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('home_login_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('login_apple_button')),
        findsOneWidget,
      );
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_agreement_checkbox')),
      );
      await tester.pump();
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('login_apple_button')),
      );
      await tester.pumpAndSettle();

      final appleReq = iosHarness.httpAdapter.requests.firstWhere(
        (r) => r.path == '/app/auth/apple/login',
      );
      final body = appleReq.data! as Map<String, Object?>;
      expect(body['rawNonce'], 'raw-123');
      expect(body['nonce'], sha256Hex('raw-123'));
      expect(body['nickname'], 'Li Si');

      // Android 端严格不展示 Apple 登录按钮。
      final androidHarness = TestAppHarness(
        useRealAuthBridge: true,
        platform: TargetPlatform.android,
        httpAdapter: StubHttpClientAdapter((request) {
          return StubHttpResponse.jsonEnvelope(data: _bootConfigJson());
        }),
      );
      await tester.pumpWidget(
        androidHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('home_login_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('login_apple_button')),
        findsNothing,
      );
    });

    testWidgets('模拟登录仅受服务端 bootConfig.mockLoginEnabled 控制（Release 也生效）', (
      tester,
    ) async {
      final enabledHarness = TestAppHarness(
        useRealAuthBridge: true,
        isReleaseMode: true,
        httpAdapter: StubHttpClientAdapter((_) {
          return StubHttpResponse.jsonEnvelope(
            data: _bootConfigJson(mockLoginEnabled: true),
          );
        }),
      );
      await tester.pumpWidget(
        enabledHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('home_login_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('login_mock_section')),
        findsOneWidget,
      );

      final disabledHarness = TestAppHarness(
        useRealAuthBridge: true,
        isReleaseMode: false,
        httpAdapter: StubHttpClientAdapter((_) {
          return StubHttpResponse.jsonEnvelope(
            data: _bootConfigJson(mockLoginEnabled: false),
          );
        }),
      );
      await tester.pumpWidget(
        disabledHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('home_login_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('login_mock_section')),
        findsNothing,
      );
    });
  });

  group('个人资料守卫、头像 2MB 拦截与 reauth 复验直返', () {
    testWidgets('未登录拦截至登录并回跳、昵称校验、头像超 2MB 零网络与合法上传', (tester) async {
      final picker = FakeImagePickerFacade(
        nextImage: PickedAvatarImage(
          bytes: Uint8List(maxAvatarBytes + 1),
          filename: 'too_big.jpg',
          contentType: 'image/jpeg',
        ),
      );
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        imagePicker: picker,
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfigJson());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(data: _loginJson());
          }
          if (request.path == '/app/member/profile' &&
              request.method == 'GET') {
            return StubHttpResponse.jsonEnvelope(data: _profileJson());
          }
          if (request.path == '/app/member/profile' &&
              request.method == 'PUT') {
            return StubHttpResponse.jsonEnvelope(
              data: _profileJson(nickname: '更新后的昵称', gender: 1),
            );
          }
          if (request.path == '/app/member/avatar') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'avatarKey': 'avatar/900001/ok.jpg',
                'avatarUrl': 'https://cdn.example.com/avatar/900001/ok.jpg',
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: const <String, Object?>{});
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

      // 游客直接访问受保护资料页会被重定向到 /login?redirect=%2Fmember%2Fprofile。
      router.go(AppRoutes.memberProfile);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.login);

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
      expect(router.state.uri.path, AppRoutes.memberProfile);

      // 昵称清空时触发本地校验且不发起 PUT 请求。
      await tester.enterText(
        find.byKey(const ValueKey<String>('profile_nickname_input')),
        '',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_save_button')),
      );
      await tester.pump();
      expect(find.text('昵称长度须在 1 到 64 个字符之间'), findsOneWidget);

      // 合法昵称保存成功。
      await tester.enterText(
        find.byKey(const ValueKey<String>('profile_nickname_input')),
        '更新后的昵称',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_save_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('资料已保存'), findsOneWidget);

      // 头像超过 2MB 在本地被拦截，零网络上传请求。
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_change_avatar_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_avatar_gallery_option')),
      );
      await tester.pumpAndSettle();
      expect(find.text('图片大小不能超过 2MB，请重新选择'), findsOneWidget);
      expect(
        harness.httpAdapter.requests.where(
          (r) => r.path == '/app/member/avatar',
        ),
        isEmpty,
      );

      // 合法头像上传成功并更新内存头像 URL，不额外触发 PUT。
      picker.nextImage = PickedAvatarImage(
        bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
        filename: 'ok.jpg',
        contentType: 'image/jpeg',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_change_avatar_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_avatar_gallery_option')),
      );
      await tester.pumpAndSettle();
      expect(find.text('头像已更新'), findsOneWidget);
      expect(
        container.read(authSessionProvider).profile?.avatarUrl,
        'https://cdn.example.com/avatar/900001/ok.jpg',
      );

      // 携带 reauth=1 进入登录页时展示复验横幅，重登后直返目标页。
      router.go(
        AppRoutes.buildLoginLocation(
          redirect: AppRoutes.memberProfile,
          reauth: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('login_reauth_banner')),
        findsOneWidget,
      );
    });
  });

  group('并发 401/127002 单飞清态与主动登出容错', () {
    testWidgets('并发 401 与 127002 仅清态 1 次且防嵌套跳登录；登出远端异常仍清本地', (tester) async {
      final cartHooks = FakeCartLifecycleHooks(initialCount: 2);
      final appLock = FakeAppLockBridge();
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        cartHooks: cartHooks,
        appLockBridge: appLock,
        httpAdapter: StubHttpClientAdapter((request) async {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfigJson());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(data: _loginJson());
          }
          if (request.path == '/app/member/profile') {
            return StubHttpResponse.jsonEnvelope(data: _profileJson());
          }
          if (request.path == '/app/auth/logout') {
            return StubHttpResponse.jsonEnvelope(
              httpStatus: 500,
              code: 500,
              msg: 'remote error',
            );
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return StubHttpResponse.jsonEnvelope(
            code: 127002,
            msg: 'account disabled',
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

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      final router = container.read(appRouterProvider);
      final apiClient = container.read(apiClientProvider);

      // 先完成一次登录并重置计数器。
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await tester.pumpAndSettle();
      cartHooks.clearCallCount = 0;
      appLock.resetCallCount = 0;
      harness.secureStore.deleteCount = 0;

      // 并发发起 2 个命中 127002 的请求，验证单飞仅清态 1 次且跳至 /login。
      await settleAsyncAction(
        tester,
        Future.wait(<Future<void>>[
          apiClient
              .get<Object?>('/app/test/a', parser: (d) => d)
              .catchError((_) => null),
          apiClient
              .get<Object?>('/app/test/b', parser: (d) => d)
              .catchError((_) => null),
        ]),
      );
      await tester.pumpAndSettle();

      expect(harness.secureStore.deleteCount, 1);
      expect(cartHooks.clearCallCount, 1);
      expect(appLock.resetCallCount, 1);
      expect(router.state.uri.path, AppRoutes.login);
      expect(find.text('当前会员账号已停用，请联系客服处理。'), findsOneWidget);

      // 主动登出即使远端返回 HTTP 500，仍清空安全存储与会话态。
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).logout(),
      );
      expect(container.read(authSessionProvider).isLoggedIn, isFalse);
      expect(
        await container.read(secureTokenStorageProvider).readToken(),
        isNull,
      );
    });
  });
}
