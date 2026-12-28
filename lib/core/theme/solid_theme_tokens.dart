/// 应用语义化设计令牌扩展（Precision Slate & Cobalt 浅色/深色双态）。
///
/// 通过 Material 3 `ThemeExtension` 承接画布、卡片、价格、语义状态色与结构细边框，
/// 避免业务组件硬编码十六进制色值。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

/// 语义化视觉令牌集合。
@immutable
final class SolidThemeTokens extends ThemeExtension<SolidThemeTokens> {
  /// 构造语义令牌集合。
  const SolidThemeTokens({
    required this.primary,
    required this.primaryHover,
    required this.primarySoft,
    required this.bgCanvas,
    required this.bgSurface,
    required this.price,
    required this.success,
    required this.warning,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.markSecondaryOpacity,
    required this.markTertiaryOpacity,
  });

  /// 品牌主色（按钮、激活指示、聚焦态与链接）。
  final Color primary;

  /// 主色按压反馈色。
  final Color primaryHover;

  /// 主色浅底高亮色。
  final Color primarySoft;

  /// 页面全局画布背景色。
  final Color bgCanvas;

  /// 卡片与容器表面底色。
  final Color bgSurface;

  /// 价格、角标与危险语义色。
  final Color price;

  /// 成功语义色。
  final Color success;

  /// 警示语义色。
  final Color warning;

  /// 主文本墨色。
  final Color textPrimary;

  /// 次要说明文本色。
  final Color textSecondary;

  /// 结构细边框色。
  final Color border;

  /// 三阶品牌主标中层透明度。
  final double markSecondaryOpacity;

  /// 三阶品牌主标底层透明度。
  final double markTertiaryOpacity;

  /// 浅色基线语义令牌（对齐 `Precision Slate & Cobalt` 设计系统）。
  static const SolidThemeTokens light = SolidThemeTokens(
    primary: Color(0xFF1D4ED8),
    primaryHover: Color(0xFF1E40AF),
    primarySoft: Color(0xFFEFF6FF),
    bgCanvas: Color(0xFFF6F7F9),
    bgSurface: Color(0xFFFFFFFF),
    price: Color(0xFFDC2626),
    success: Color(0xFF047857),
    warning: Color(0xFF92400E),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    border: Color(0x1A0F172A),
    markSecondaryOpacity: 0.80,
    markTertiaryOpacity: 0.62,
  );

  /// 深色基线语义令牌（对齐 `Precision Slate & Cobalt` 深色规范）。
  static const SolidThemeTokens dark = SolidThemeTokens(
    primary: Color(0xFF3B82F6),
    primaryHover: Color(0xFF2563EB),
    primarySoft: Color(0x243B82F6),
    bgCanvas: Color(0xFF0B0F17),
    bgSurface: Color(0xFF111827),
    price: Color(0xFFF87171),
    success: Color(0xFF10B981),
    warning: Color(0xFFF59E0B),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    border: Color(0x1FE2E8F0),
    markSecondaryOpacity: 0.84,
    markTertiaryOpacity: 0.68,
  );

  @override
  SolidThemeTokens copyWith({
    Color? primary,
    Color? primaryHover,
    Color? primarySoft,
    Color? bgCanvas,
    Color? bgSurface,
    Color? price,
    Color? success,
    Color? warning,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    double? markSecondaryOpacity,
    double? markTertiaryOpacity,
  }) {
    return SolidThemeTokens(
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      primarySoft: primarySoft ?? this.primarySoft,
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      price: price ?? this.price,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      markSecondaryOpacity: markSecondaryOpacity ?? this.markSecondaryOpacity,
      markTertiaryOpacity: markTertiaryOpacity ?? this.markTertiaryOpacity,
    );
  }

  @override
  SolidThemeTokens lerp(ThemeExtension<SolidThemeTokens>? other, double t) {
    if (other is! SolidThemeTokens) {
      return this;
    }
    return SolidThemeTokens(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryHover:
          Color.lerp(primaryHover, other.primaryHover, t) ?? primaryHover,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t) ?? bgCanvas,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t) ?? bgSurface,
      price: Color.lerp(price, other.price, t) ?? price,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      border: Color.lerp(border, other.border, t) ?? border,
      markSecondaryOpacity:
          markSecondaryOpacity +
          (other.markSecondaryOpacity - markSecondaryOpacity) * t,
      markTertiaryOpacity:
          markTertiaryOpacity +
          (other.markTertiaryOpacity - markTertiaryOpacity) * t,
    );
  }
}

/// 便捷读取当前上下文语义令牌扩展。
extension SolidThemeTokensContext on BuildContext {
  /// 读取当前主题绑定的 [SolidThemeTokens]（缺失时按亮度安全回落）。
  SolidThemeTokens get solidTokens {
    final ext = Theme.of(this).extension<SolidThemeTokens>();
    if (ext != null) {
      return ext;
    }
    return Theme.of(this).brightness == Brightness.dark
        ? SolidThemeTokens.dark
        : SolidThemeTokens.light;
  }
}
