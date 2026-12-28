/// 原生 App 根应用冒烟壳（建仓基线阶段承载 Cobalt 双态主题与双语本地化展示）。
///
/// 下游切片将在此挂载单例 `GoRouter`、隐私冷启动门禁与四级全局覆层宿主。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../core/config/brand_config.dart';
import '../core/theme/solid_theme.dart';
import '../core/theme/solid_theme_tokens.dart';
import '../core/widgets/solid_brand_mark.dart';
import '../l10n/app_localizations.dart';

/// 根应用组件。
class SolidApp extends StatelessWidget {
  /// 构造根应用实例（支持在测试中覆盖 [themeMode] 与 [locale]）。
  const SolidApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.locale,
    this.brand = BrandConfig.current,
  });

  /// 外观模式（默认跟随系统）。
  final ThemeMode themeMode;

  /// 指定语言区域（为空时跟随系统并由代理自动解析）。
  final Locale? locale;

  /// 实例品牌配置单源。
  final BrandConfig brand;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: SolidTheme.light(brand: brand),
      darkTheme: SolidTheme.dark(brand: brand),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (deviceLocale != null) {
          for (final item in supportedLocales) {
            if (item.languageCode == deviceLocale.languageCode) {
              return item;
            }
          }
        }
        // 非中/英系统语言默认回落简体中文
        return const Locale('zh');
      },
      home: _FoundationReadyHome(brand: brand),
    );
  }
}

class _FoundationReadyHome extends StatelessWidget {
  const _FoundationReadyHome({required this.brand});

  final BrandConfig brand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SolidBrandMark(size: 56, brand: brand),
                    const SizedBox(height: 16),
                    Text(
                      l10n.appTitle,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.brandSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.shellReadyHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
