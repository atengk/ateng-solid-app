/// `EntryLinkParser`、三态版本更新状态机与非中英语言回落单元测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:ui';

import 'package:ateng_solid_app/app/overlays/overlay_slots.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/core/routing/entry_link_parser.dart';
import 'package:ateng_solid_app/features/member/data/app_version_models.dart';
import 'package:ateng_solid_app/features/member/providers/app_version_provider.dart';
import 'package:ateng_solid_app/features/member/providers/preferences_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';
import '../support/stub_http_client_adapter.dart';

void main() {
  group('EntryLinkParser 三格式解析与防钓鱼拦截', () {
    const allowedHost = 'app.example.com';

    test('支持紧凑 scene 单次与二次 URL 解码', () {
      final once = EntryLinkParser.parse(
        't=1001&p=2002&c=3003',
        allowedDeepLinkHost: allowedHost,
      );
      expect(once.recognized, isTrue);
      expect(once.target?.tenantId, '1001');
      expect(once.target?.spuId, '2002');
      expect(once.target?.categoryId, '3003');

      final doubleEncoded = Uri.encodeComponent(
        Uri.encodeComponent('t=8801&p=9902'),
      );
      final twice = EntryLinkParser.parse(
        doubleEncoded,
        allowedDeepLinkHost: allowedHost,
      );
      expect(twice.recognized, isTrue);
      expect(twice.target?.tenantId, '8801');
      expect(twice.target?.spuId, '9902');
    });

    test('支持自定义 Scheme 查询参数与路径别名', () {
      final scheme = BrandConfig.current.urlScheme;
      final openUri = EntryLinkParser.parse(
        '$scheme://open?t=101&p=202&c=303',
        allowedDeepLinkHost: allowedHost,
      );
      expect(openUri.recognized, isTrue);
      expect(openUri.target?.tenantId, '101');
      expect(openUri.target?.spuId, '202');
      expect(openUri.target?.categoryId, '303');

      final storeAlias = EntryLinkParser.parse(
        '$scheme://open/store/555',
        allowedDeepLinkHost: allowedHost,
      );
      expect(storeAlias.recognized, isTrue);
      expect(storeAlias.target?.tenantId, '555');

      final productAlias = EntryLinkParser.parse(
        '$scheme://product/777',
        allowedDeepLinkHost: allowedHost,
      );
      expect(productAlias.recognized, isTrue);
      expect(productAlias.target?.spuId, '777');
    });

    test('白名单 HTTPS 大小写不敏感匹配；非白名单外链与纯文本一律拦截', () {
      final validHttps = EntryLinkParser.parse(
        'https://APP.EXAMPLE.COM/category/42?t=1009',
        allowedDeepLinkHost: allowedHost,
      );
      expect(validHttps.recognized, isTrue);
      expect(validHttps.target?.tenantId, '1009');
      expect(validHttps.target?.categoryId, '42');

      final phishing = EntryLinkParser.parse(
        'https://evil.example.org/store/1009',
        allowedDeepLinkHost: allowedHost,
      );
      expect(phishing.recognized, isFalse);

      final plainText = EntryLinkParser.parse(
        'hello world',
        allowedDeepLinkHost: allowedHost,
      );
      expect(plainText.recognized, isFalse);

      final jsScheme = EntryLinkParser.parse(
        'javascript:alert(1)',
        allowedDeepLinkHost: allowedHost,
      );
      expect(jsScheme.recognized, isFalse);
    });
  });

  group('AppVersionNotifier 三态更新与节流策略', () {
    test('UP_TO_DATE 静默、OPTIONAL 同日同版节流与跨日/新版重弹、FORCE 置强更、异常零阻断', () async {
      final clock = FakeClock(DateTime(2026, 12, 28, 10, 0));
      var responsePayload = const <String, Object?>{'updateType': 'UP_TO_DATE'};
      var throwHttpError = false;

      final container = ProviderContainer.test(
        overrides: [
          appEnvProvider.overrideWithValue(defaultTestEnv),
          targetPlatformProvider.overrideWithValue(TargetPlatform.android),
          keyValueStoreProvider.overrideWithValue(FakeKeyValueStore()),
          secureKeyValuePortProvider.overrideWithValue(
            FakeSecureKeyValuePort(),
          ),
          packageInfoFacadeProvider.overrideWithValue(
            const FakePackageInfoFacade(),
          ),
          clockProvider.overrideWithValue(clock.now),
          dioHttpClientAdapterProvider.overrideWithValue(
            StubHttpClientAdapter((_) {
              if (throwHttpError) {
                return const StubHttpResponse(
                  statusCode: 500,
                  body: 'server down',
                );
              }
              return StubHttpResponse.jsonEnvelope(data: responsePayload);
            }),
          ),
        ],
      );

      final notifier = container.read(appVersionProvider.notifier);

      // 1. UP_TO_DATE 静默无红点无弹窗。
      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).showOptionalPrompt, isFalse);
      expect(
        container.read(appVersionProvider).hasOptionalUpdateBadge,
        isFalse,
      );
      expect(container.read(forceUpdateOverlayStateProvider), isNull);

      // 2. OPTIONAL 同日同版首次弹出，第二次冷启动节流不弹但红点保留。
      responsePayload = const <String, Object?>{
        'updateType': 'OPTIONAL',
        'latestVersionName': '1.3.0',
        'latestVersionCode': 50,
        'updateLog': '常规体验优化',
        'downloadUrl': 'https://example.com/app',
      };
      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).showOptionalPrompt, isTrue);
      expect(container.read(appVersionProvider).hasOptionalUpdateBadge, isTrue);

      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).showOptionalPrompt, isFalse);
      expect(container.read(appVersionProvider).hasOptionalUpdateBadge, isTrue);

      // 3. 跨自然日再次提示。
      clock.advance(const Duration(days: 1));
      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).showOptionalPrompt, isTrue);

      // 4. 新目标构建号同日仍提示。
      responsePayload = const <String, Object?>{
        'updateType': 'OPTIONAL',
        'latestVersionName': '1.3.1',
        'latestVersionCode': 51,
      };
      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).showOptionalPrompt, isTrue);

      // 5. FORCE 拉起强更覆层。
      responsePayload = <String, Object?>{
        'updateType': 'FORCE',
        'latestVersionName': '2.0.0',
        'latestVersionCode': 100,
        'updateLog': '安全基线升级',
        'downloadUrl':
            'market://details?id=${BrandConfig.current.defaultPackageName}',
      };
      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).isForceUpdate, isTrue);
      expect(
        container.read(forceUpdateOverlayStateProvider)?.latestVersion,
        '2.0.0',
      );

      // 6. 检查接口报错绝不抛异常阻断启动。
      throwHttpError = true;
      await notifier.checkOnColdStart();
      expect(container.read(appVersionProvider).checking, isFalse);
    });

    test('resolveAppLocale 将非中英系统语言默认回落简体中文', () {
      expect(resolveAppLocale(const Locale('ja')), const Locale('zh'));
      expect(resolveAppLocale(const Locale('fr', 'FR')), const Locale('zh'));
      expect(resolveAppLocale(const Locale('en', 'US')), const Locale('en'));
      expect(resolveAppLocale(const Locale('zh', 'CN')), const Locale('zh'));
      expect(resolveAppLocale(null), const Locale('zh'));
    });

    test('未知 updateType 安全回落 upToDate', () {
      final parsed = AppVersionCheckResult.fromJson(const <String, Object?>{
        'updateType': 'UNKNOWN_FUTURE_MODE',
      });
      expect(parsed.updateType, AppVersionUpdateType.upToDate);
    });
  });
}
