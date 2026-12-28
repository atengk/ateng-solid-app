/// “我的”页商城快捷入口组件（通过 `mallUiSlotsProvider` 插入资料卡正下方）。
///
/// 游客态与已登录态均可见：点击订单快捷项或收货地址行时由 `GoRouter` 登录守卫
/// 拦截跳转 `/login?redirect=...`，登录完成后原路返回目标页。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../l10n/mall_l10n.dart';

/// “我的”页订单快捷卡与收货地址入口区块。
class MallMineSection extends StatelessWidget {
  /// 构造“我的”页商城区块。
  const MallMineSection({super.key});

  void _openOrders(BuildContext context, {String? status}) {
    final location = (status == null || status.isEmpty)
        ? AppRoutes.mallOrders
        : Uri(
            path: AppRoutes.mallOrders,
            queryParameters: <String, String>{'status': status},
          ).toString();
    unawaited(context.push(location));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          key: const ValueKey<String>('mall_mine_orders_card'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.mineOrdersTitle,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey<String>('mall_mine_orders_all'),
                      onPressed: () => _openOrders(context),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
                      label: Text(l10n.mineOrdersAll),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _QuickActionItem(
                          key: const ValueKey<String>(
                            'mall_mine_orders_pending_pay',
                          ),
                          icon: Icons.payments_outlined,
                          label: l10n.mineOrderPendingPay,
                          onTap: () =>
                              _openOrders(context, status: 'PENDING_PAY'),
                        ),
                      ),
                      Expanded(
                        child: _QuickActionItem(
                          key: const ValueKey<String>(
                            'mall_mine_orders_pending_ship',
                          ),
                          icon: Icons.inventory_2_outlined,
                          label: l10n.mineOrderPendingShip,
                          onTap: () =>
                              _openOrders(context, status: 'PENDING_SHIP'),
                        ),
                      ),
                      Expanded(
                        child: _QuickActionItem(
                          key: const ValueKey<String>(
                            'mall_mine_orders_shipped',
                          ),
                          icon: Icons.local_shipping_outlined,
                          label: l10n.mineOrderShipped,
                          onTap: () => _openOrders(context, status: 'SHIPPED'),
                        ),
                      ),
                      Expanded(
                        child: _QuickActionItem(
                          key: const ValueKey<String>('mall_mine_after_sales'),
                          icon: Icons.assignment_return_outlined,
                          label: l10n.mineAfterSales,
                          onTap: () =>
                              unawaited(context.push(AppRoutes.mallAfterSales)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            key: const ValueKey<String>('mall_mine_addresses_tile'),
            leading: Icon(Icons.location_on_outlined, color: tokens.primary),
            title: Text(l10n.mineAddressesTitle),
            subtitle: Text(l10n.mineAddressesDesc),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => unawaited(context.push(AppRoutes.mallAddresses)),
          ),
        ),
      ],
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  const _QuickActionItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 24, color: tokens.primary),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: tokens.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
