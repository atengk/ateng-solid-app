/// 商城测试专用轻量路由承接页（仅用于切片测试隔离下游目标页，随 `test/features/mall/` 裁剪）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/core/theme/solid_theme.dart';
import 'package:ateng_solid_app/core/theme/solid_theme_tokens.dart';
import 'package:ateng_solid_app/features/mall/l10n/mall_l10n.dart';
import 'package:flutter/material.dart';

/// 仅供商城切片离线测试使用的轻量路由承接页。
class TestMallHandoffPage extends StatelessWidget {
  /// 构造测试承接页。
  const TestMallHandoffPage({
    super.key,
    required this.titleBuilder,
    this.referenceNo,
  });

  /// 页面标题构造器。
  final String Function(MallL10n l10n) titleBuilder;

  /// 可选订单号、售后单号或状态筛选参考值。
  final String? referenceNo;

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final refNo = referenceNo?.trim() ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(titleBuilder(l10n))),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              key: const ValueKey<String>('mall_order_handoff_card'),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 44,
                      color: tokens.primary,
                    ),
                    if (refNo.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        refNo,
                        key: const ValueKey<String>('mall_order_handoff_no'),
                        style: SolidTheme.tabularFigures(
                          TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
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
