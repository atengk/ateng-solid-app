/// 订单/收银台/售后过渡承接页（归属 `lib/features/mall/`，随商城物理裁剪移除）。
///
/// TODO(Ateng): 在工单 #380/#381 中替换为真实收银台、订单列表/详情与整单售后 3 页。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../l10n/mall_l10n.dart';

/// 订单/收银台/售后路由过渡承接页。
class MallOrderHandoffPage extends StatelessWidget {
  /// 构造过渡承接页。
  const MallOrderHandoffPage({
    super.key,
    required this.titleBuilder,
    this.referenceNo,
  });

  /// 页面标题构造器。
  final String Function(MallL10n l10n) titleBuilder;

  /// 可选订单号或业务参考编号。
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
                    const SizedBox(height: 10),
                    Text(
                      l10n.handoffPendingMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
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
