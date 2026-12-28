/// 双端自愈安全存储与核心网络传输链离线单元测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/network/api_result.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';
import '../support/stub_http_client_adapter.dart';

void main() {
  group('SecureTokenStorage 双端自愈', () {
    test('Android 解密异常时自动删除损坏键并降级未登录态', () async {
      final kv = FakeKeyValueStore();
      final prefs = AppPreferences(store: kv, brand: BrandConfig.current);
      final securePort = FakeSecureKeyValuePort();
      final storage = SecureTokenStorage(
        secureStore: securePort,
        preferences: prefs,
        brand: BrandConfig.current,
      );

      securePort.data[storage.tokenKey] = 'corrupted-ciphertext';
      securePort.throwOnRead = true;

      final token = await storage.readToken();
      expect(token, isNull);
      expect(storage.recoveredFromCorruption, isTrue);
      expect(securePort.deleteCount, 1);
      expect(securePort.data.containsKey(storage.tokenKey), isFalse);
    });

    test('iOS 卸载重装首次运行标记未置位时主动清理残留 Keychain 旧令牌', () async {
      final kv = FakeKeyValueStore();
      final prefs = AppPreferences(store: kv, brand: BrandConfig.current);
      final securePort = FakeSecureKeyValuePort();
      final storage = SecureTokenStorage(
        secureStore: securePort,
        preferences: prefs,
        brand: BrandConfig.current,
      );

      securePort.data[storage.tokenKey] = 'stale-ios-keychain-token';

      await storage.initializeAfterPrivacyConsent();
      expect(await prefs.isFirstLaunchCompleted(), isTrue);
      expect(securePort.data.containsKey(storage.tokenKey), isFalse);

      // 再次初始化时不应误删当前安装周期内新写入的令牌。
      await storage.writeToken('fresh-token');
      await storage.initializeAfterPrivacyConsent();
      expect(await storage.readToken(), 'fresh-token');
    });
  });

  group('ApiClient 请求头、信封解包与媒体工具', () {
    test('正确注入 8 项请求头（含裸 satoken-app 无 Bearer 前缀）', () async {
      final kv = FakeKeyValueStore();
      final prefs = AppPreferences(store: kv);
      final securePort = FakeSecureKeyValuePort();
      final storage = SecureTokenStorage(
        secureStore: securePort,
        preferences: prefs,
      );
      await storage.writeToken('raw-sa-token-123');

      final adapter = StubHttpClientAdapter(
        (_) => StubHttpResponse.jsonEnvelope(data: const <String, Object?>{}),
      );
      final client = ApiClient(
        env: defaultTestEnv,
        platform: TargetPlatform.iOS,
        isReleaseMode: false,
        tokenStorage: storage,
        packageInfoFacade: const FakePackageInfoFacade(),
        tenantIdProvider: () => '20260001',
        acceptLanguageProvider: () => 'en-US',
        httpClientAdapter: adapter,
      );

      await client.get<Object?>('/app/member/profile', parser: (data) => data);

      final headers = adapter.requests.single.headers;
      expect(headers['satoken-app'], 'raw-sa-token-123');
      expect(headers['X-Tenant-Id'], '20260001');
      expect(headers['X-Client-App-Id'], 'app_solid_test');
      expect(headers['X-Client-Channel'], 'MOBILE_APP');
      expect(headers['X-App-Platform'], 'IOS');
      expect(headers['X-App-Version'], '1.2.3+45');
      expect(headers['X-Trace-Id'], isA<String>());
      expect((headers['X-Trace-Id'] as String).isNotEmpty, isTrue);
      expect(headers['Accept-Language'], 'en-US');
    });

    test('clientAppId 为空时省略应用标识与渠道头，tenantId 缺省回落 0', () async {
      final kv = FakeKeyValueStore();
      final prefs = AppPreferences(store: kv);
      final storage = SecureTokenStorage(
        secureStore: FakeSecureKeyValuePort(),
        preferences: prefs,
      );
      final adapter = StubHttpClientAdapter(
        (_) => StubHttpResponse.jsonEnvelope(data: const <String, Object?>{}),
      );
      final client = ApiClient(
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: '',
          clientChannel: 'MOBILE_APP',
          wechatAppId: '',
          wechatUniversalLink: '',
          deepLinkHost: '',
        ),
        platform: TargetPlatform.android,
        isReleaseMode: false,
        tokenStorage: storage,
        packageInfoFacade: const FakePackageInfoFacade(),
        tenantIdProvider: () => null,
        acceptLanguageProvider: () => 'zh-CN',
        httpClientAdapter: adapter,
      );

      await client.get<Object?>(
        '/app/auth/boot-config',
        parser: (data) => data,
      );

      final headers = adapter.requests.single.headers;
      expect(headers['X-Tenant-Id'], '0');
      expect(headers.containsKey('X-Client-App-Id'), isFalse);
      expect(headers.containsKey('X-Client-Channel'), isFalse);
      expect(headers['X-App-Platform'], 'ANDROID');
    });

    test('仅在 HTTP 200 且业务码 200 时解包，否则抛出 AppApiException', () {
      expect(
        () => unwrapApiEnvelope<Object?>(
          statusCode: 500,
          body: const <String, Object?>{'code': 200, 'msg': 'ok', 'data': 'x'},
          requestTraceId: 't1',
          parser: (data) => data,
        ),
        throwsA(isA<AppApiException>()),
      );

      expect(
        () => unwrapApiEnvelope<Object?>(
          statusCode: 200,
          body: const <String, Object?>{
            'code': 127002,
            'msg': 'disabled',
            'data': null,
            'traceId': 'srv-trace',
          },
          requestTraceId: 't2',
          parser: (data) => data,
        ),
        throwsA(
          isA<AppApiException>()
              .having((e) => e.code, 'code', 127002)
              .having((e) => e.traceId, 'traceId', 'srv-trace'),
        ),
      );
    });

    test('相对媒体路径拼接与预签名链接去查询参数稳定缓存键', () {
      expect(
        ApiClient.resolveMediaUrl(
          '/file/avatar/a.png',
          baseUrl: 'https://api.example.com/',
        ),
        'https://api.example.com/file/avatar/a.png',
      );
      expect(
        ApiClient.resolveMediaUrl(
          'https://cdn.example.com/x.png',
          baseUrl: 'https://api.example.com',
        ),
        'https://cdn.example.com/x.png',
      );
      expect(
        ApiClient.stableMediaCacheKey(
          'https://cdn.example.com/x.png?X-Amz-Signature=abc&exp=123#frag',
        ),
        'https://cdn.example.com/x.png',
      );
    });

    test('并发 401/127002 单飞执行一次，101005/127005-08/127023/128001 正确分发', () async {
      final kv = FakeKeyValueStore();
      final prefs = AppPreferences(store: kv);
      final storage = SecureTokenStorage(
        secureStore: FakeSecureKeyValuePort(),
        preferences: prefs,
      );

      var authCount = 0;
      var tenantCount = 0;
      var fatalCount = 0;
      var mallCount = 0;

      final adapter = StubHttpClientAdapter((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return switch (request.path) {
          '/c401' => StubHttpResponse.jsonEnvelope(code: 401, msg: 'unauth'),
          '/c101005' => StubHttpResponse.jsonEnvelope(
            code: 101005,
            msg: 'tenant down',
          ),
          '/c127023' => StubHttpResponse.jsonEnvelope(
            code: 127023,
            msg: 'member package missing',
          ),
          '/c128001' => StubHttpResponse.jsonEnvelope(
            code: 128001,
            msg: 'mall missing',
          ),
          _ => StubHttpResponse.jsonEnvelope(data: const <String, Object?>{}),
        };
      });

      final client = ApiClient(
        env: defaultTestEnv,
        platform: TargetPlatform.android,
        isReleaseMode: false,
        tokenStorage: storage,
        packageInfoFacade: const FakePackageInfoFacade(),
        tenantIdProvider: () => '1',
        acceptLanguageProvider: () => 'zh-CN',
        httpClientAdapter: adapter,
        onAuthInvalid: (_) async {
          authCount++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
        },
        onTenantUnavailable: (_) async {
          tenantCount++;
        },
        onBootFatal: (_) async {
          fatalCount++;
        },
        onMallNotGranted: (_) async {
          mallCount++;
        },
      );

      await Future.wait(<Future<void>>[
        client.get<Object?>('/c401', parser: (d) => d).catchError((_) => null),
        client.get<Object?>('/c401', parser: (d) => d).catchError((_) => null),
      ]);
      expect(authCount, 1);

      await expectLater(
        client.get<Object?>('/c101005', parser: (d) => d),
        throwsA(isA<AppApiException>()),
      );
      await expectLater(
        client.get<Object?>('/c127023', parser: (d) => d),
        throwsA(isA<AppApiException>()),
      );
      await expectLater(
        client.get<Object?>('/c128001', parser: (d) => d),
        throwsA(isA<AppApiException>()),
      );
      expect(tenantCount, 1);
      expect(fatalCount, 1);
      expect(mallCount, 1);
    });
  });
}
