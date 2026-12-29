/// 商城通用商品卡片组件（双列网格与筛选列表复用，适配浅/深色令牌）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../data/mall_public_models.dart';
import '../l10n/mall_l10n.dart';

/// 商品卡片组件。
class MallProductCard extends StatelessWidget {
  /// 构造商品卡片。
  const MallProductCard({
    super.key,
    required this.product,
    required this.baseUrl,
    required this.onTap,
  });

  /// 商品概要数据。
  final MallPublicProductCard product;

  /// 当前后端入口基础地址（用于拼接相对封面图路径）。
  final String baseUrl;

  /// 点击卡片回调。
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    final l10n = MallL10n.of(context);
    final minFormatted = MoneyFormat.formatYuanString(
      product.minPrice,
      withSymbol: true,
    );
    final minCents =
        MoneyFormat.parseYuanToCents(product.minPrice) ?? BigInt.zero;
    final maxCents =
        MoneyFormat.parseYuanToCents(product.maxPrice) ?? BigInt.zero;
    final priceText = maxCents > minCents
        ? l10n.priceStartingFrom(minFormatted)
        : minFormatted;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: SolidNetworkImage(
                  url: product.coverUrl,
                  baseUrl: baseUrl,
                  fit: BoxFit.cover,
                  memCacheWidth: 480,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    height: 36,
                    child: Text(
                      product.spuName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          priceText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SolidTheme.tabularFigures(
                            TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.price,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.salesText(product.salesCount),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
