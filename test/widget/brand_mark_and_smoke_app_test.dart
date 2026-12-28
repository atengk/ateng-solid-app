/// 三态品牌主标组件与双语双态冒烟应用 Widget 测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/theme/solid_theme.dart';
import 'package:ateng_solid_app/core/widgets/solid_brand_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';

void main() {
  testWidgets('SolidBrandMark 默认态渲染 CustomPaint，custom 缺图降级为首字母徽标', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SolidTheme.light(),
        home: const Scaffold(body: SolidBrandMark()),
      ),
    );
    expect(find.byType(CustomPaint), findsWidgets);

    const customWithoutAsset = BrandConfig(
      shortName: 'Cobalt',
      appTitle: 'Cobalt App',
      storagePrefix: 'cobalt_app',
      urlScheme: 'cobalt',
      defaultPackageName: 'com.cobalt.app',
      markMode: BrandMarkMode.custom,
      customLogoAsset: '',
      primaryColorLight: Color(0xFF1D4ED8),
      primaryColorDark: Color(0xFF3B82F6),
      legalEntityName: 'Demo',
      supportEmail: 'demo@example.com',
      icpRecordNo: '',
      appFilingNo: '',
      filingQueryUrl: 'https://beian.miit.gov.cn',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: SolidTheme.dark(),
        home: const Scaffold(body: SolidBrandMark(brand: customWithoutAsset)),
      ),
    );
    expect(
      find.byKey(const ValueKey<String>('solid_brand_mark_monogram')),
      findsOneWidget,
    );
    expect(find.text('C'), findsOneWidget);
  });

  testWidgets('SolidApp 在中英文与深浅色模式下均正常渲染隐私冷启动门禁', (tester) async {
    final zhHarness = TestAppHarness();
    await tester.pumpWidget(
      zhHarness.wrap(
        const SolidApp(themeMode: ThemeMode.light, locale: Locale('zh')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('隐私保护与服务协议提示'), findsOneWidget);
    expect(find.text('同意并继续'), findsOneWidget);

    final enHarness = TestAppHarness();
    await tester.pumpWidget(
      enHarness.wrap(
        const SolidApp(themeMode: ThemeMode.dark, locale: Locale('en')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Privacy & Terms Notice'), findsOneWidget);
    expect(find.text('Agree & Continue'), findsOneWidget);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      materialApp.onGenerateTitle?.call(
        tester.element(find.byType(MaterialApp)),
      ),
      BrandConfig.current.appTitle,
    );
  });
}
