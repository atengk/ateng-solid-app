/// 6 项账号安全与注销契约模型及生物识别应用锁全生命周期离线单元测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/core/hooks/session_hooks.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/features/member/data/member_api.dart';
import 'package:ateng_solid_app/features/member/data/member_auth_models.dart';
import 'package:ateng_solid_app/features/member/data/member_security_models.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

void main() {
  group('账号安全与注销 6 项契约与 API', () {
    test('请求载荷脱敏且 6 项接口路径/方法/鉴权头 1:1 对齐后端', () async {
      const bindPhone = MemberBindPhonePayload(
        phone: '13800138000',
        code: '654321',
      );
      expect(bindPhone.toString().contains('13800138000'), isFalse);
      expect(bindPhone.toString().contains('654321'), isFalse);

      const bindApple = MemberBindApplePayload(
        identityToken: 'secret-apple-jwt',
        authorizationCode: 'secret-auth-code',
        rawNonce: 'secret-nonce',
        nonce: 'hashed-nonce',
      );
      expect(bindApple.toString().contains('secret-apple-jwt'), isFalse);

      const deleteReq = MemberDeleteAccountPayload(
        smsCode: '888888',
        confirmed: true,
      );
      expect(deleteReq.toString().contains('888888'), isFalse);

      final storage = SecureTokenStorage(
        secureStore: FakeSecureKeyValuePort(),
        preferences: AppPreferences(store: FakeKeyValueStore()),
      );
      await storage.writeToken('member-sec-token');

      final adapter = StubHttpClientAdapter((request) {
        return switch ((request.method, request.path)) {
          ('POST', '/app/member/bind-phone') => StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'memberId': '100',
              'memberNo': 'M100',
              'nickname': '测试会员',
              'phoneBound': true,
              'phoneMasked': '138****8000',
              'registerChannel': 'SMS',
              'createTime': '2026-12-28 12:00:00',
            },
          ),
          ('GET', '/app/member/identities') ||
          ('POST', '/app/member/bind-wx-app') ||
          ('POST', '/app/member/bind-apple') ||
          (
            'DELETE',
            '/app/member/identities/WECHAT_APP',
          ) => StubHttpResponse.jsonEnvelope(
            data: const <Map<String, Object?>>[
              <String, Object?>{
                'channelType': 'WECHAT_APP',
                'boundTime': '2026-12-28 10:00:00',
                'lastLoginTime': '2026-12-28 11:00:00',
                'unbindable': false,
              },
            ],
          ),
          ('POST', '/app/member/account/delete') =>
            StubHttpResponse.jsonEnvelope(data: null),
          ('POST', '/app/auth/sms/send') => StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'cooldownSeconds': 60,
              'expireSeconds': 300,
            },
          ),
          _ => StubHttpResponse.jsonEnvelope(code: 404, msg: 'not found'),
        };
      });

      final client = ApiClient(
        env: defaultTestEnv,
        platform: TargetPlatform.iOS,
        isReleaseMode: false,
        tokenStorage: storage,
        packageInfoFacade: const FakePackageInfoFacade(),
        tenantIdProvider: () => '10001',
        acceptLanguageProvider: () => 'zh-CN',
        httpClientAdapter: adapter,
      );
      final api = MemberApi(client);

      await api.bindPhone(bindPhone);
      final list = await api.listIdentities();
      expect(list.single.channelType, MemberIdentityChannel.wechatApp);
      expect(list.single.unbindable, isFalse);

      await api.bindWechatApp(const MemberBindWxAppPayload(code: 'wx-code'));
      await api.bindApple(bindApple);
      await api.unbindIdentity(MemberIdentityChannel.wechatApp);
      await api.sendSmsCode(
        const SmsSendPayload(scene: MemberSmsScene.deleteAccount),
      );
      await api.deleteAccount(
        const MemberDeleteAccountPayload(confirmed: true),
      );

      for (final req in adapter.requests) {
        expect(req.headers['satoken-app'], 'member-sec-token');
      }
      final smsReq = adapter.requests[5].data! as Map<String, Object?>;
      expect(smsReq['scene'], 'DELETE_ACCOUNT');
      expect(smsReq.containsKey('phone'), isFalse);
    });
  });

  group('AppLockNotifier 全生命周期与宽限期边界', () {
    test('冷启动立即上锁、29s 不锁 / 30s 上锁、外跳挂起计数防误锁及清态关锁', () async {
      final kv = FakeKeyValueStore();
      final secure = FakeSecureKeyValuePort();
      final biometric = FakeBiometricAuthFacade();
      final clock = FakeClock();
      final hooks = SessionHooksRegistry();
      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/auth/mock/login') {
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'tokenName': 'satoken-app',
              'tokenValue': 'tok-lock',
              'expireIn': 3600,
              'memberId': '1001',
              'memberNo': 'M1001',
              'nickname': '安全测试员',
              'phoneBound': true,
              'isNewMember': false,
            },
          );
        }
        if (request.path == '/app/member/profile') {
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'memberId': '1001',
              'memberNo': 'M1001',
              'nickname': '安全测试员',
              'phoneBound': true,
              'phoneMasked': '138****0000',
              'registerChannel': 'MOCK',
              'createTime': '2026-12-28 12:00:00',
            },
          );
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      final container = ProviderContainer.test(
        overrides: [
          appEnvProvider.overrideWithValue(defaultTestEnv),
          targetPlatformProvider.overrideWithValue(TargetPlatform.android),
          keyValueStoreProvider.overrideWithValue(kv),
          secureKeyValuePortProvider.overrideWithValue(secure),
          biometricAuthFacadeProvider.overrideWithValue(biometric),
          clockProvider.overrideWithValue(clock.now),
          sessionHooksProvider.overrideWithValue(hooks),
          dioHttpClientAdapterProvider.overrideWithValue(adapter),
        ],
      );

      final lockNotifier = container.read(appLockProvider.notifier);
      final authNotifier = container.read(authSessionProvider.notifier);
      await authNotifier.loginByMock();

      // 开启应用锁须允许回退系统锁屏密码（biometricOnly: false）。
      final enabled = await lockNotifier.enable(localizedReason: '开启应用锁');
      expect(enabled, isTrue);
      expect(biometric.lastBiometricOnly, isFalse);
      expect(
        await container.read(appPreferencesProvider).isAppLockEnabled(),
        isTrue,
      );

      // 模拟冷启动恢复：已开启应用锁时立即处于锁定状态。
      await lockNotifier.initializeForAuthenticatedSession();
      expect(container.read(appLockProvider).locked, isTrue);

      // 解锁成功。
      expect(await lockNotifier.unlock(localizedReason: '解锁'), isTrue);
      expect(container.read(appLockProvider).locked, isFalse);

      // 切后台 29 秒不触发上锁。
      lockNotifier.onAppBackgrounded();
      clock.advance(const Duration(seconds: 29));
      lockNotifier.onAppResumed();
      expect(container.read(appLockProvider).locked, isFalse);

      // 切后台满 30 秒立即上锁。
      lockNotifier.onAppBackgrounded();
      clock.advance(const Duration(seconds: 30));
      lockNotifier.onAppResumed();
      expect(container.read(appLockProvider).locked, isTrue);
      expect(await lockNotifier.unlock(localizedReason: '解锁'), isTrue);

      // 外跳挂起引用计数期间即使超过 30 秒也不误锁。
      await lockNotifier.runSuspended(() async {
        lockNotifier.onAppBackgrounded();
        clock.advance(const Duration(seconds: 120));
        lockNotifier.onAppResumed();
      });
      expect(container.read(appLockProvider).locked, isFalse);

      // 登出自动关闭并持久化重置应用锁开关。
      await authNotifier.logout();
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(container.read(appLockProvider).locked, isFalse);
      expect(
        await container.read(appPreferencesProvider).isAppLockEnabled(),
        isFalse,
      );
    });
  });
}
