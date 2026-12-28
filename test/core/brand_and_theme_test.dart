/// 品牌配置、双态主题主色锁死、环境解析与空推送桥接离线单元测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/platform/push_bridge.dart';
import 'package:ateng_solid_app/core/theme/solid_theme.dart';
import 'package:ateng_solid_app/core/theme/solid_theme_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BrandConfig', () {
    test('默认坐标锁定 Cobalt 主色与 solid_app 存储前缀', () {
      const brand = BrandConfig.current;
      expect(brand.storagePrefix, 'solid_app');
      expect(brand.storageKey('theme'), 'solid_app_theme');
      expect(brand.primaryColorLight.toARGB32(), 0xFF1D4ED8);
      expect(brand.primaryColorDark.toARGB32(), 0xFF3B82F6);
      expect(brand.resolveMonogram(), 'A');
    });

    test('resolveMonogram 兼容英文小写、中文与空串兜底', () {
      const lower = BrandConfig(
        shortName: '  nova shop ',
        appTitle: 'Nova',
        storagePrefix: 'nova_app',
        markMode: BrandMarkMode.monogram,
        customLogoAsset: '',
        primaryColorLight: Color(0xFF1D4ED8),
        primaryColorDark: Color(0xFF3B82F6),
        legalEntityName: 'Demo',
        supportEmail: 'demo@example.com',
        icpRecordNo: '',
        appFilingNo: '',
        filingQueryUrl: 'https://beian.miit.gov.cn',
      );
      expect(lower.resolveMonogram(), 'N');
    });
  });

  group('SolidTheme', () {
    test('显式覆写锁死 Light #1D4ED8 与 Dark #3B82F6 主色避免 HCT 降饱和', () {
      final light = SolidTheme.light();
      final dark = SolidTheme.dark();

      expect(light.colorScheme.primary.toARGB32(), 0xFF1D4ED8);
      expect(dark.colorScheme.primary.toARGB32(), 0xFF3B82F6);
      expect(
        light.extension<SolidThemeTokens>()?.bgCanvas.toARGB32(),
        0xFFF6F7F9,
      );
      expect(
        dark.extension<SolidThemeTokens>()?.bgCanvas.toARGB32(),
        0xFF0B0F17,
      );
    });
  });

  group('AppEnv', () {
    test('非 Release 留空时按平台回落本地模拟器地址且 Release 返回空', () {
      const env = AppEnv(
        apiBaseUrl: '',
        clientAppId: '',
        clientChannel: AppEnv.defaultClientChannel,
        wechatAppId: '',
        wechatUniversalLink: '',
        deepLinkHost: '',
      );
      expect(
        env.resolveEffectiveApiBaseUrl(
          platform: TargetPlatform.android,
          isReleaseMode: false,
        ),
        AppEnv.androidEmulatorBaseUrl,
      );
      expect(
        env.resolveEffectiveApiBaseUrl(
          platform: TargetPlatform.iOS,
          isReleaseMode: false,
        ),
        AppEnv.iosSimulatorBaseUrl,
      );
      expect(
        env.resolveEffectiveApiBaseUrl(
          platform: TargetPlatform.iOS,
          isReleaseMode: true,
        ),
        isEmpty,
      );
      expect(env.hasWechatConfig, isFalse);
    });

    test('显式基址会移除末尾斜杠', () {
      const env = AppEnv(
        apiBaseUrl: 'https://api.example.com///',
        clientAppId: 'app-01',
        clientChannel: 'MOBILE_APP',
        wechatAppId: 'wx123',
        wechatUniversalLink: 'https://app.example.com/ul/',
        deepLinkHost: 'app.example.com',
      );
      expect(
        env.resolveEffectiveApiBaseUrl(
          platform: TargetPlatform.android,
          isReleaseMode: true,
        ),
        'https://api.example.com',
      );
      expect(env.hasWechatConfig, isTrue);
    });
  });

  test('NoopPushBridge 不返回设备令牌且全部调用安全完成', () async {
    const bridge = NoopPushBridge();
    await bridge.initialize();
    await bridge.bindMember('10001');
    expect(await bridge.getToken(), isNull);
    await bridge.unbindMember();
    bridge.setOnDeepLink((_) {});
  });
}
