/// 订单详情页（路由：`/mall/orders/:orderNo`，受登录守卫保护）。
///
/// 展示不可变收货信息与商品快照、物流单号一键复制、等宽倒计时（归零防抖刷新），
/// 并严格依据订单主状态与 `afterSaleStatus` 门控取消、确认收货与售后入口。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_result.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_order_api.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../widgets/order_countdown_text.dart';

/// 订单详情与履约操作页面。
class MallOrderDetailPage extends ConsumerStatefulWidget {
  /// 构造订单详情页。
  const MallOrderDetailPage({super.key, required this.orderNo});

  /// 商城业务订单号。
  final String orderNo;

  @override
  ConsumerState<MallOrderDetailPage> createState() =>
      _MallOrderDetailPageState();
}

class _MallOrderDetailPageState extends ConsumerState<MallOrderDetailPage> {
  MallOrder? _order;
  bool _loading = true;
  bool _hasError = false;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadDetail(initial: true));
    });
  }

  Future<void> _loadDetail({bool initial = false}) async {
    if (initial) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }
    try {
      final order = await ref
          .read(mallOrderApiProvider)
          .getOrderDetail(widget.orderNo);
      if (!mounted) {
        return;
      }
      setState(() {
        _order = order;
        _loading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        if (initial || _order == null) {
          _hasError = true;
        }
      });
    }
  }

  void _showToast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyShipNo(String shipNo) async {
    await Clipboard.setData(ClipboardData(text: shipNo));
    if (!mounted) {
      return;
    }
    _showToast(MallL10n.of(context).orderShipNoCopied);
  }

  Future<void> _handleCancel(MallOrder order) async {
    final l10n = MallL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.orderCancelConfirmTitle),
        content: Text(l10n.orderCancelConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey<String>('order_detail_cancel_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _mutating = true);
    try {
      final updated = await ref
          .read(mallOrderApiProvider)
          .cancelOrder(order.orderNo);
      if (!mounted) {
        return;
      }
      setState(() => _order = updated);
      _showToast(l10n.orderCancelSuccess);
    } on AppApiException catch (error) {
      _showToast(
        error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
      );
      await _loadDetail();
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _mutating = false);
      }
    }
  }

  Future<void> _handleConfirmReceive(MallOrder order) async {
    final l10n = MallL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.orderConfirmReceiveTitle),
        content: Text(l10n.orderConfirmReceiveBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey<String>('order_detail_receive_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _mutating = true);
    try {
      final updated = await ref
          .read(mallOrderApiProvider)
          .confirmReceive(order.orderNo);
      if (!mounted) {
        return;
      }
      setState(() => _order = updated);
      _showToast(l10n.orderConfirmReceiveSuccess);
    } on AppApiException catch (error) {
      _showToast(
        error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
      );
      await _loadDetail();
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _mutating = false);
      }
    }
  }

  Future<void> _goCashier(MallOrder order) async {
    await context.push(AppRoutes.mallCashierPath(order.orderNo));
    if (!mounted) {
      return;
    }
    await _loadDetail();
  }

  Future<void> _goApplyAfterSale(MallOrder order) async {
    final location = Uri(
      path: AppRoutes.mallAfterSaleApply,
      queryParameters: <String, String>{'orderNo': order.orderNo},
    ).toString();
    await context.push(location);
    if (!mounted) {
      return;
    }
    await _loadDetail();
  }

  Future<void> _goViewAfterSale(MallOrder order) async {
    final afterSaleNo = order.latestAfterSale?.afterSaleNo.trim() ?? '';
    final location = afterSaleNo.isNotEmpty
        ? AppRoutes.mallAfterSaleDetailPath(afterSaleNo)
        : AppRoutes.mallAfterSales;
    await context.push(location);
    if (!mounted) {
      return;
    }
    await _loadDetail();
  }

  String _statusLabel(MallOrderStatus status, MallL10n l10n) =>
      switch (status) {
        MallOrderStatus.pendingPay => l10n.orderStatusPendingPay,
        MallOrderStatus.pendingShip => l10n.orderStatusPendingShip,
        MallOrderStatus.shipped => l10n.orderStatusShipped,
        MallOrderStatus.completed => l10n.orderStatusCompleted,
        MallOrderStatus.closed => l10n.orderStatusClosed,
      };

  String _formatPayChannel(String raw, MallL10n l10n) =>
      switch (raw.trim().toUpperCase()) {
        'WECHAT_PAY' => l10n.payWechat,
        'ALIPAY' => l10n.payAlipay,
        'MOCK' => l10n.payMock,
        _ => raw,
      };

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      if (previous?.config?.effectiveTenantId !=
              next.config?.effectiveTenantId &&
          next.status == BootStatus.ready) {
        unawaited(_loadDetail(initial: true));
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final order = _order;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.orderDetailTitle)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_hasError || order == null)
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.orderDetailLoadFailed,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => _loadDetail(initial: true),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadDetail,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(14),
                  children: <Widget>[
                    _buildStatusBanner(order, l10n, tokens),
                    const SizedBox(height: 12),
                    if (order.shipCompany.isNotEmpty ||
                        order.shipNo.isNotEmpty) ...<Widget>[
                      _buildLogisticsCard(order, l10n, tokens),
                      const SizedBox(height: 12),
                    ],
                    _buildReceiverCard(order, l10n, tokens),
                    const SizedBox(height: 12),
                    _buildItemsCard(order, baseUrl, l10n, tokens),
                    const SizedBox(height: 12),
                    _buildAmountsCard(order, l10n, tokens),
                    const SizedBox(height: 12),
                    _buildMetaCard(order, l10n, tokens),
                    if (order.afterSaleStatus ==
                        MallOrderAfterSaleStatus.inProgress) ...<Widget>[
                      const SizedBox(height: 12),
                      Card(
                        color: tokens.primarySoft,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: tokens.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.orderReceiveBlockedByAfterSale,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: tokens.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
      bottomNavigationBar: order == null
          ? null
          : _buildBottomActions(order, l10n, tokens),
    );
  }

  Widget _buildStatusBanner(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final bgColor = switch (order.status) {
      MallOrderStatus.closed => tokens.bgSurface,
      MallOrderStatus.completed => tokens.success.withValues(alpha: 0.12),
      _ => tokens.primarySoft,
    };
    final fgColor = switch (order.status) {
      MallOrderStatus.closed => tokens.textSecondary,
      MallOrderStatus.completed => tokens.success,
      _ => tokens.primary,
    };

    return Card(
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _statusLabel(order.status, l10n),
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: fgColor,
              ),
            ),
            if (order.status == MallOrderStatus.pendingPay &&
                order.expireTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              OrderCountdownText(
                key: const ValueKey<String>('order_detail_countdown'),
                expireTime: order.expireTime,
                style: TextStyle(fontSize: 13.5, color: tokens.warning),
                onExpired: () => unawaited(_loadDetail()),
              ),
            ],
            if (order.status == MallOrderStatus.closed &&
                order.closeReason.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                order.closeReason,
                style: TextStyle(fontSize: 13, color: tokens.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLogisticsCard(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(Icons.local_shipping_outlined, color: tokens.primary),
        title: Text(
          order.shipCompany.isNotEmpty
              ? order.shipCompany
              : l10n.orderLogisticsTitle,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
        subtitle: order.shipNo.isNotEmpty
            ? Text(
                order.shipNo,
                style: SolidTheme.tabularFigures(
                  TextStyle(fontSize: 13, color: tokens.textSecondary),
                ),
              )
            : null,
        trailing: order.shipNo.isNotEmpty
            ? TextButton(
                key: const ValueKey<String>('order_detail_copy_ship_no'),
                onPressed: () => unawaited(_copyShipNo(order.shipNo)),
                child: Text(l10n.orderCopyShipNo),
              )
            : null,
      ),
    );
  }

  Widget _buildReceiverCard(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.orderReceiverTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${order.receiverName}  ${order.receiverPhone}',
              style: SolidTheme.tabularFigures(
                TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${formatOrderRegionText(order.receiverRegion)} ${order.receiverAddress}'
                  .trim(),
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: tokens.textSecondary,
              ),
            ),
            if (order.buyerRemark.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Divider(height: 1, color: tokens.border),
              const SizedBox(height: 8),
              Text(
                '${l10n.checkoutRemarkLabel}：${order.buyerRemark}',
                style: TextStyle(fontSize: 13, color: tokens.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemsCard(
    MallOrder order,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.checkoutItemsTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < order.items.length; i++) ...<Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SolidNetworkImage(
                    url: order.items[i].imageUrl,
                    baseUrl: baseUrl,
                    width: 64,
                    height: 64,
                    memCacheWidth: 200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          order.items[i].spuName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                        if (order.items[i].specLabel.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            order.items[i].specLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            Text(
                              MoneyFormat.formatYuanString(
                                order.items[i].unitPrice,
                                withSymbol: true,
                              ),
                              style: SolidTheme.tabularFigures(
                                TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.price,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '× ${order.items[i].qty}',
                              style: SolidTheme.tabularFigures(
                                TextStyle(
                                  fontSize: 13,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (i < order.items.length - 1)
                Divider(height: 18, color: tokens.border),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAmountsCard(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: <Widget>[
            _InfoRow(
              label: l10n.checkoutGoodsAmount,
              value: MoneyFormat.formatYuanString(
                order.goodsAmount,
                withSymbol: true,
              ),
              tabular: true,
            ),
            const SizedBox(height: 8),
            _InfoRow(
              label: l10n.checkoutFreightAmount,
              value: MoneyFormat.formatYuanString(
                order.freightAmount,
                withSymbol: true,
              ),
              tabular: true,
            ),
            Divider(height: 18, color: tokens.border),
            _InfoRow(
              label: l10n.checkoutPayAmount,
              value: MoneyFormat.formatYuanString(
                order.payAmount,
                withSymbol: true,
              ),
              tabular: true,
              highlight: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaCard(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.orderMetaTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            _InfoRow(
              label: l10n.orderNoLabel,
              value: order.orderNo,
              tabular: true,
            ),
            if (order.createTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.orderCreateTimeLabel,
                value: order.createTime,
                tabular: true,
              ),
            ],
            if (order.payOrderNo.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.payOrderNoLabel,
                value: order.payOrderNo,
                tabular: true,
              ),
            ],
            if (order.payChannel.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.payChannelLabel,
                value: _formatPayChannel(order.payChannel, l10n),
              ),
            ],
            if (order.payTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.orderPayTimeLabel,
                value: order.payTime,
                tabular: true,
              ),
            ],
            if (order.shipTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.orderShipTimeLabel,
                value: order.shipTime,
                tabular: true,
              ),
            ],
            if (order.receiveTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.orderReceiveTimeLabel,
                value: order.receiveTime,
                tabular: true,
              ),
            ],
            if (order.closeTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.orderCloseTimeLabel,
                value: order.closeTime,
                tabular: true,
              ),
            ],
            if (order.latestAfterSale != null) ...<Widget>[
              const SizedBox(height: 8),
              _InfoRow(
                label: l10n.orderAfterSaleSummaryTitle,
                value: order.latestAfterSale!.afterSaleNo,
                tabular: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget? _buildBottomActions(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final buttons = <Widget>[];
    final hasAfterSale =
        order.latestAfterSale != null ||
        order.afterSaleStatus != MallOrderAfterSaleStatus.none;
    final canApplyAfterSale =
        !hasAfterSale &&
        (order.status == MallOrderStatus.pendingShip ||
            order.status == MallOrderStatus.shipped ||
            order.status == MallOrderStatus.completed);
    final canConfirmReceive =
        order.status == MallOrderStatus.shipped &&
        order.afterSaleStatus != MallOrderAfterSaleStatus.inProgress;

    if (order.status == MallOrderStatus.pendingPay) {
      buttons.add(
        OutlinedButton(
          key: const ValueKey<String>('order_detail_cancel_button'),
          onPressed: _mutating ? null : () => unawaited(_handleCancel(order)),
          child: Text(l10n.orderCancelAction),
        ),
      );
      buttons.add(
        FilledButton(
          key: const ValueKey<String>('order_detail_pay_button'),
          onPressed: _mutating ? null : () => unawaited(_goCashier(order)),
          child: Text(l10n.orderPayAction),
        ),
      );
    } else {
      if (hasAfterSale) {
        buttons.add(
          OutlinedButton(
            key: const ValueKey<String>('order_detail_view_after_sale_button'),
            onPressed: _mutating
                ? null
                : () => unawaited(_goViewAfterSale(order)),
            child: Text(l10n.orderViewAfterSale),
          ),
        );
      } else if (canApplyAfterSale) {
        buttons.add(
          OutlinedButton(
            key: const ValueKey<String>('order_detail_apply_after_sale_button'),
            onPressed: _mutating
                ? null
                : () => unawaited(_goApplyAfterSale(order)),
            child: Text(l10n.orderApplyAfterSale),
          ),
        );
      }
      if (canConfirmReceive) {
        buttons.add(
          FilledButton(
            key: const ValueKey<String>('order_detail_confirm_receive_button'),
            onPressed: _mutating
                ? null
                : () => unawaited(_handleConfirmReceive(order)),
            child: Text(l10n.orderConfirmReceiveAction),
          ),
        );
      }
    }

    if (buttons.isEmpty) {
      return null;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            for (var i = 0; i < buttons.length; i++) ...<Widget>[
              Expanded(child: buttons[i]),
              if (i < buttons.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.tabular = false,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool tabular;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    final valueStyle = TextStyle(
      fontSize: highlight ? 16 : 13.5,
      fontWeight: highlight ? FontWeight.w800 : FontWeight.w500,
      color: highlight ? tokens.price : tokens.textPrimary,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 13.5, color: tokens.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: tabular ? SolidTheme.tabularFigures(valueStyle) : valueStyle,
          ),
        ),
      ],
    );
  }
}
