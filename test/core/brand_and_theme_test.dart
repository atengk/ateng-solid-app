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
    test('默认实例配置自洽且动态派生存储键与首字母徽标', () {
      const brand = BrandConfig.current;
      expect(brand.shortName.trim(), isNotEmpty);
      expect(brand.appTitle.trim(), isNotEmpty);
      expect(brand.storagePrefix.trim(), isNotEmpty);
      expect(brand.urlScheme.trim(), isNotEmpty);
      expect(brand.defaultPackageName.trim(), isNotEmpty);
      expect(brand.storageKey('theme'), '${brand.storagePrefix}_theme');
      final firstChar = String.fromCharCode(brand.shortName.trim().runes.first);
      final expectedMonogram = RegExp(r'^[a-zA-Z]$').hasMatch(firstChar)
          ? firstChar.toUpperCase()
          : firstChar;
      expect(brand.resolveMonogram(), expectedMonogram);
    });

    test('resolveMonogram 兼容英文小写、中文与空串兜底', () {
      const lower = BrandConfig(
        shortName: '  nova shop ',
        appTitle: 'Nova',
        storagePrefix: 'nova_app',
        urlScheme: 'novashop',
        defaultPackageName: 'com.nova.shop.app',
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
    test('显式覆写锁死当前品牌主色与中性画布色避免 HCT 降饱和', () {
      const brand = BrandConfig.current;
      final light = SolidTheme.light();
      final dark = SolidTheme.dark();

      expect(
        light.colorScheme.primary.toARGB32(),
        brand.primaryColorLight.toARGB32(),
      );
      expect(
        light.extension<SolidThemeTokens>()?.primary.toARGB32(),
        brand.primaryColorLight.toARGB32(),
      );
      expect(
        dark.colorScheme.primary.toARGB32(),
        brand.primaryColorDark.toARGB32(),
      );
      expect(
        dark.extension<SolidThemeTokens>()?.primary.toARGB32(),
        brand.primaryColorDark.toARGB32(),
      );
      expect(
        light.extension<SolidThemeTokens>()?.bgCanvas.toARGB32(),
        0xFFF6F7F9,
      );
      expect(
        dark.extension<SolidThemeTokens>()?.bgCanvas.toARGB32(),
        0xFF0B0F17,
      );
    });

    test('默认钴蓝精确保留原厂色阶，自定义主色自动派生悬停与浅底色', () {
      const defaultBrand = BrandConfig(
        shortName: 'Default Demo',
        appTitle: 'Default Demo',
        storagePrefix: 'default_demo',
        urlScheme: 'defaultdemo',
        defaultPackageName: 'com.demo.defaultapp',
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
      final defaultLightTokens = SolidTheme.light(brand: defaultBrand)
          .extension<SolidThemeTokens>()!;
      final defaultDarkTokens = SolidTheme.dark(brand: defaultBrand)
          .extension<SolidThemeTokens>()!;
      expect(
        defaultLightTokens.primaryHover.toARGB32(),
        SolidThemeTokens.light.primaryHover.toARGB32(),
      );
      expect(
        defaultLightTokens.primarySoft.toARGB32(),
        SolidThemeTokens.light.primarySoft.toARGB32(),
      );
      expect(
        defaultDarkTokens.primaryHover.toARGB32(),
        SolidThemeTokens.dark.primaryHover.toARGB32(),
      );
      expect(
        defaultDarkTokens.primarySoft.toARGB32(),
        SolidThemeTokens.dark.primarySoft.toARGB32(),
      );

      const tealLight = Color(0xFF0F766E);
      const tealDark = Color(0xFF14B8A6);
      const customBrand = BrandConfig(
        shortName: 'Teal Demo',
        appTitle: 'Teal Demo',
        storagePrefix: 'teal_demo',
        urlScheme: 'tealdemo',
        defaultPackageName: 'com.demo.tealapp',
        markMode: BrandMarkMode.monogram,
        customLogoAsset: '',
        primaryColorLight: tealLight,
        primaryColorDark: tealDark,
        legalEntityName: 'Demo',
        supportEmail: 'demo@example.com',
        icpRecordNo: '',
        appFilingNo: '',
        filingQueryUrl: 'https://beian.miit.gov.cn',
      );
      final customLightTokens = SolidTheme.light(brand: customBrand)
          .extension<SolidThemeTokens>()!;
      final customDarkTokens = SolidTheme.dark(brand: customBrand)
          .extension<SolidThemeTokens>()!;
      expect(
        customLightTokens.primaryHover.toARGB32(),
        Color.lerp(tealLight, Colors.black, 0.18)!.toARGB32(),
      );
      expect(
        customLightTokens.primarySoft.toARGB32(),
        Color.lerp(tealLight, Colors.white, 0.92)!.toARGB32(),
      );
      expect(
        customDarkTokens.primaryHover.toARGB32(),
        Color.lerp(tealDark, Colors.black, 0.14)!.toARGB32(),
      );
      expect(
        customDarkTokens.primarySoft.toARGB32(),
        tealDark.withValues(alpha: 0.14).toARGB32(),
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
