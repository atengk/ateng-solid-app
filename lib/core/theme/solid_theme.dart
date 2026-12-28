/// Material 3 双态主题构建器（Precision Slate & Cobalt）。
///
/// 通过 `ColorScheme.fromSeed` 生成辅色阶后显式 `.copyWith` 锁死品牌主色与中性画布色，
/// 避免 HCT 色调映射算法降低高饱和钴蓝纯度。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../config/brand_config.dart';
import 'solid_theme_tokens.dart';

/// 应用全局主题工厂。
final class SolidTheme {
  const SolidTheme._();

  /// 构建浅色主题（默认主色锁死 Light `#1D4ED8`，自定义主色自动派生悬停与浅底色）。
  static ThemeData light({BrandConfig brand = BrandConfig.current}) {
    final primary = brand.primaryColorLight;
    final isDefaultPrimary =
        primary.toARGB32() == SolidThemeTokens.light.primary.toARGB32();
    final tokens = SolidThemeTokens.light.copyWith(
      primary: primary,
      primaryHover: isDefaultPrimary
          ? SolidThemeTokens.light.primaryHover
          : (Color.lerp(primary, Colors.black, 0.18) ?? primary),
      primarySoft: isDefaultPrimary
          ? SolidThemeTokens.light.primarySoft
          : (Color.lerp(primary, Colors.white, 0.92) ?? primary),
    );
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          surface: tokens.bgSurface,
          onSurface: tokens.textPrimary,
          onSurfaceVariant: tokens.textSecondary,
          error: tokens.price,
          onError: Colors.white,
          outlineVariant: tokens.border,
        );
    return _buildTheme(scheme: scheme, tokens: tokens);
  }

  /// 构建深色主题（默认主色锁死 Dark `#3B82F6`，自定义主色自动派生悬停与浅底色）。
  static ThemeData dark({BrandConfig brand = BrandConfig.current}) {
    final primary = brand.primaryColorDark;
    final isDefaultPrimary =
        primary.toARGB32() == SolidThemeTokens.dark.primary.toARGB32();
    final tokens = SolidThemeTokens.dark.copyWith(
      primary: primary,
      primaryHover: isDefaultPrimary
          ? SolidThemeTokens.dark.primaryHover
          : (Color.lerp(primary, Colors.black, 0.14) ?? primary),
      primarySoft: isDefaultPrimary
          ? SolidThemeTokens.dark.primarySoft
          : primary.withValues(alpha: 0.14),
    );
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          surface: tokens.bgSurface,
          onSurface: tokens.textPrimary,
          onSurfaceVariant: tokens.textSecondary,
          error: tokens.price,
          onError: const Color(0xFF0F172A),
          outlineVariant: tokens.border,
        );
    return _buildTheme(scheme: scheme, tokens: tokens);
  }

  /// 生成启用等宽数字特性的文本样式（用于编号、版本、倒计时与金额）。
  static TextStyle tabularFigures(TextStyle base) {
    return base.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required SolidThemeTokens tokens,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.bgCanvas,
      dividerColor: tokens.border,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: tokens.bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tokens.border),
        ),
      ),
    );
  }
}
