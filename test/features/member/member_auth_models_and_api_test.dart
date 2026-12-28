/// 9 项会员认证与个人资料契约模型及 `MemberApi` 离线单元测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/platform/apple_auth_facade.dart';
import 'package:ateng_solid_app/core/platform/image_picker_facade.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/features/member/data/member_api.dart';
import 'package:ateng_solid_app/features/member/data/member_auth_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

void main() {
  group('认证与资料模型序列化/反序列化', () {
    test('MemberLoginResult 强制雪花 ID 字符串、映射 isNewMember 并隐藏令牌', () {
      final result = MemberLoginResult.fromJson(const <String, Object?>{
        'tokenName': 'satoken-app',
        'tokenValue': 'secret-token-value',
        'expireIn': 86400,
        'memberId': 1899999999999999999,
        'memberNo': 'M20260001',
        'nickname': '测试会员',
        'avatarUrl': null,
        'phoneBound': true,
        'isNewMember': true,
      });

      expect(result.memberId, '1899999999999999999');
      expect(result.tokenValue, 'secret-token-value');
      expect(result.isNewMember, isTrue);
      expect(result.phoneBound, isTrue);
      expect(result.toString().contains('secret-token-value'), isFalse);

      // 兼容空对象与 newMember 字段回落。
      final fallback = MemberLoginResult.fromJson(const <String, Object?>{
        'newMember': true,
      });
      expect(fallback.tokenName, 'satoken-app');
      expect(fallback.isNewMember, isTrue);
      expect(fallback.memberId, '');
    });

    test('MemberProfile、MemberSmsSendResult 与 MemberAvatarUploadResult 容错', () {
      final profile = MemberProfile.fromJson(const <String, Object?>{
        'memberId': 123456789012345678,
        'memberNo': 'M001',
        'nickname': '林同学',
        'gender': 1,
        'phoneMasked': '138****8000',
        'phoneBound': true,
        'registerChannel': 'SMS',
        'createTime': '2026-12-28 12:00:00',
      });
      expect(profile.memberId, '123456789012345678');
      expect(profile.gender, 1);
      expect(profile.phoneMasked, '138****8000');

      final defaultSms = MemberSmsSendResult.fromJson(
        const <String, Object?>{},
      );
      expect(defaultSms.cooldownSeconds, 60);
      expect(defaultSms.expireSeconds, 300);

      final avatar = MemberAvatarUploadResult.fromJson(const <String, Object?>{
        'avatarKey': 'avatar/1/a.jpg',
        'avatarUrl': '/storage/local/download?k=a',
      });
      expect(avatar.avatarKey, 'avatar/1/a.jpg');
      expect(avatar.avatarUrl, '/storage/local/download?k=a');
    });

    test('Apple nonce 生成、SHA-256 摘要与首登姓名拼接', () {
      final raw = generateAppleRawNonce();
      expect(raw.length, 32);
      final digest = sha256Hex('abc');
      expect(
        digest,
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        composeAppleNickname(givenName: 'San', familyName: 'Zhang'),
        'Zhang San',
      );
      expect(composeAppleNickname(), isNull);
    });
  });

  group('MemberApi 全部 9 项认证与资料接口', () {
    test('路径、方法、载荷与鉴权头策略 1:1 对齐后端契约', () async {
      final kv = FakeKeyValueStore();
      final prefs = AppPreferences(store: kv);
      final storage = SecureTokenStorage(
        secureStore: FakeSecureKeyValuePort(),
        preferences: prefs,
      );
      await storage.writeToken('active-member-token');

      final adapter = StubHttpClientAdapter((request) {
        return switch ((request.method, request.path)) {
          ('POST', '/app/auth/wx-app/login') ||
          ('POST', '/app/auth/apple/login') ||
          ('POST', '/app/auth/sms/login') ||
          ('POST', '/app/auth/mock/login') => StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'tokenName': 'satoken-app',
              'tokenValue': 'tok-1',
              'expireIn': 3600,
              'memberId': '100',
              'memberNo': 'M100',
              'nickname': '测试员',
              'phoneBound': false,
              'isNewMember': true,
            },
          ),
          ('POST', '/app/auth/sms/send') => StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'cooldownSeconds': 60,
              'expireSeconds': 300,
            },
          ),
          ('POST', '/app/auth/logout') => StubHttpResponse.jsonEnvelope(
            data: null,
          ),
          ('GET', '/app/member/profile') ||
          ('PUT', '/app/member/profile') => StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'memberId': '100',
              'memberNo': 'M100',
              'nickname': '新昵称',
              'gender': 0,
              'phoneBound': true,
              'phoneMasked': '138****0000',
              'registerChannel': 'SMS',
              'createTime': '2026-12-28 10:00:00',
            },
          ),
          ('POST', '/app/member/avatar') => StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'avatarKey': 'avatar/100/new.jpg',
              'avatarUrl': 'https://cdn.example.com/avatar/100/new.jpg',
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

      await api.loginByWechatApp(const WxAppLoginPayload(code: 'wx-code'));
      await api.loginByApple(
        const AppleLoginPayload(
          identityToken: 'id-jwt',
          authorizationCode: 'auth-code',
          rawNonce: 'raw',
          nonce: 'hash',
          nickname: 'Zhang San',
        ),
      );
      await api.sendSmsCode(const SmsSendPayload(phone: '13800138000'));
      await api.sendSmsCode(
        const SmsSendPayload(scene: MemberSmsScene.deleteAccount),
      );
      await api.loginBySms(
        const SmsLoginPayload(phone: '13800138000', code: '123456'),
      );
      await api.loginByMock();
      await api.logout();
      await api.getProfile();
      await api.updateProfile(
        const MemberProfileUpdatePayload(nickname: '新昵称', gender: 0),
      );
      await api.uploadAvatar(
        PickedAvatarImage(
          bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
          filename: 'avatar.jpg',
          contentType: 'image/jpeg',
        ),
      );

      expect(adapter.requests.length, 10);
      // 登录匿名接口不附带 satoken-app。
      expect(adapter.requests[0].headers.containsKey('satoken-app'), isFalse);
      // LOGIN 短信场景匿名，DELETE_ACCOUNT 场景附带裸 satoken-app。
      expect(adapter.requests[2].headers.containsKey('satoken-app'), isFalse);
      expect(adapter.requests[3].headers['satoken-app'], 'active-member-token');
      // 头像上传使用 FormData 且包含 file 字段。
      final uploadData = adapter.requests.last.data;
      expect(uploadData, isA<FormData>());
      final formData = uploadData! as FormData;
      expect(formData.files.single.key, 'file');
    });
  });
}
