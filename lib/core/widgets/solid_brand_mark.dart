/// 零依赖三态品牌图形主标组件（复刻三阶精密基座矢量几何）。
///
/// 不引入 `flutter_svg`，直接通过 [CustomPainter] 绘制 `32×32` 网格上的三层斜切实体块，
/// 并支持默认几何、首字母几何徽标与自定义图片资源（缺失自动降级）三态渲染。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../config/brand_config.dart';
import '../theme/solid_theme_tokens.dart';

/// 品牌图形主标组件。
class SolidBrandMark extends StatelessWidget {
  /// 构造品牌图形主标。
  const SolidBrandMark({
    super.key,
    this.size = 40,
    this.brand = BrandConfig.current,
    this.color,
  });

  /// 图标正方形尺寸（逻辑像素）。
  final double size;

  /// 品牌配置来源（默认读取全站单源 [BrandConfig.current]）。
  final BrandConfig brand;

  /// 覆盖主标前景色（默认读取当前主题品牌主色）。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    final foreground = color ?? tokens.primary;

    if (brand.markMode == BrandMarkMode.custom &&
        brand.customLogoAsset.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset(
          brand.customLogoAsset.trim(),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildMonogram(
            background: foreground,
            text: brand.resolveMonogram(),
          ),
        ),
      );
    }

    if (brand.markMode == BrandMarkMode.monogram ||
        brand.markMode == BrandMarkMode.custom) {
      return _buildMonogram(
        background: foreground,
        text: brand.resolveMonogram(),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TriLayerStackPainter(
          color: foreground,
          middleOpacity: tokens.markSecondaryOpacity,
          bottomOpacity: tokens.markTertiaryOpacity,
        ),
      ),
    );
  }

  Widget _buildMonogram({required Color background, required String text}) {
    return Container(
      key: const ValueKey<String>('solid_brand_mark_monogram'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.5,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      ),
    );
  }
}

/// 三阶精密基座矢量绘制器（严格对齐 `32×32` 网格坐标）。
final class _TriLayerStackPainter extends CustomPainter {
  const _TriLayerStackPainter({
    required this.color,
    required this.middleOpacity,
    required this.bottomOpacity,
  });

  final Color color;
  final double middleOpacity;
  final double bottomOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 32.0;
    final sy = size.height / 32.0;

    Path parallelogram(
      double x1,
      double x2,
      double x3,
      double x4,
      double y1,
      double y2,
    ) {
      return Path()
        ..moveTo(x1 * sx, y1 * sy)
        ..lineTo(x2 * sx, y1 * sy)
        ..lineTo(x3 * sx, y2 * sy)
        ..lineTo(x4 * sx, y2 * sy)
        ..close();
    }

    final topPaint = Paint()..color = color;
    final middlePaint = Paint()..color = color.withValues(alpha: middleOpacity);
    final bottomPaint = Paint()..color = color.withValues(alpha: bottomOpacity);

    canvas
      ..drawPath(parallelogram(11, 24, 21, 8, 5, 10), topPaint)
      ..drawPath(parallelogram(9, 26, 23, 6, 13.5, 18.5), middlePaint)
      ..drawPath(parallelogram(7, 28, 25, 4, 22, 27), bottomPaint);
  }

  @override
  bool shouldRepaint(covariant _TriLayerStackPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.middleOpacity != middleOpacity ||
        oldDelegate.bottomOpacity != bottomOpacity;
  }
}
