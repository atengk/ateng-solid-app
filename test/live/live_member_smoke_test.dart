/// 纯会员主链路真连后端冒烟测试（默认跳过，严禁反向依赖商城模块）。
///
/// 使用方式：
/// `flutter test --tags live-backend --run-skipped --dart-define=...` 或通过环境变量
/// `SOLID_LIVE_API_BASE_URL`（默认 `http://127.0.0.1:28100`）指定目标后端。
///
/// 作者：Ateng
/// 日期：2026-12-28
@Tags(<String>['live-backend'])
library;

import 'dart:io';

import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/features/member/data/member_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';

String _readLiveBaseUrl() {
  final raw = Platform.environment['SOLID_LIVE_API_BASE_URL']?.trim() ?? '';
  return raw.isEmpty ? 'http://127.0.0.1:28100' : raw;
}

void main() {
  test('会员启动引导、版本检查、受控 Mock 登录、资料查询与登出真连闭环', () async {
    final env = AppEnv(
      apiBaseUrl: _readLiveBaseUrl(),
      clientAppId:
          Platform.environment['SOLID_LIVE_CLIENT_APP_ID']?.trim() ?? '',
      clientChannel: AppEnv.defaultClientChannel,
      wechatAppId: '',
      wechatUniversalLink: '',
      deepLinkHost: '',
    );
    final kv = FakeKeyValueStore();
    final securePort = FakeSecureKeyValuePort();
    final tokenStorage = SecureTokenStorage(
      secureStore: securePort,
      preferences: AppPreferences(store: kv),
    );
    var activeTenantId =
        Platform.environment['SOLID_LIVE_TENANT_ID']?.trim() ?? '0';

    final apiClient = ApiClient(
      env: env,
      platform: TargetPlatform.android,
      isReleaseMode: false,
      tokenStorage: tokenStorage,
      packageInfoFacade: const FakePackageInfoFacade(),
      tenantIdProvider: () => activeTenantId,
      acceptLanguageProvider: () => 'zh-CN',
    );
    final memberApi = MemberApi(apiClient);

    // 1. 拉取启动引导并对齐生效门店上下文。
    final boot = await memberApi.getBootConfig();
    expect(boot.effectiveTenantId, isNotEmpty);
    activeTenantId = boot.effectiveTenantId;

    // 2. 检查原生 App 版本策略端点（确保异常外围字段完整反序列化）。
    final version = await memberApi.checkAppVersion(
      platform: 'ANDROID',
      versionCode: 1,
    );
    expect(version.updateType.wireValue, isNotEmpty);

    // 3. 校验非生产环境受控 Mock 登录、读取脱敏资料，并在 finally 中安全登出。
    expect(
      boot.mockLoginEnabled,
      isTrue,
      reason: '真连冒烟测试需要目标非生产后端开启受控 mockLoginEnabled',
    );
    final loginResult = await memberApi.loginByMock();
    expect(loginResult.tokenValue, isNotEmpty);
    await tokenStorage.writeToken(loginResult.tokenValue);

    try {
      final profile = await memberApi.getProfile();
      expect(profile.memberId, loginResult.memberId);
      expect(profile.memberNo, isNotEmpty);
    } finally {
      try {
        await memberApi.logout();
      } catch (_) {
        // 清理期远端异常不掩盖主断言结果。
      }
      await tokenStorage.deleteToken();
    }
  });
}
