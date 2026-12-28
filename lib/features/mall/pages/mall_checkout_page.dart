/// 结算确认页（路由：`/mall/checkout`，受登录守卫保护）。
///
/// 支持双结算路径与核心防并发防跳价机制：
/// 1. `CART`（购物车勾选有效项，成单后尽力刷新购物车且不阻断跳转收银台）；
/// 2. `DIRECT_BUY`（直购指定 SKU 与数量，不影响购物车已有商品）；
/// 3. `clientOrderToken` 防重复提交 + `expectedPayAmount` 防跳价；
/// 4. 捕获 `128023` 弹窗提示后自动刷新令牌并重拉预览更新金额；
/// 5. 捕获 `128024` 弹窗引导前往订单列表；清晰处置 `128015`/`128016`/`128017`/`128020`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../data/mall_trade_api.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../providers/cart_provider.dart';
import '../providers/checkout_session_provider.dart';
import '../utils/checkout_flow.dart';

/// 订单结算确认页面。
class MallCheckoutPage extends ConsumerStatefulWidget {
  /// 构造结算确认页面。
  const MallCheckoutPage({
    super.key,
    required this.source,
    this.skuId,
    this.qty,
  });

  /// 结算来源（购物车结算或直购结算）。
  final MallOrderSource source;

  /// 直购模式 SKU ID。
  final String? skuId;

  /// 直购模式购买数量。
  final int? qty;

  @override
  ConsumerState<MallCheckoutPage> createState() => _MallCheckoutPageState();
}

class _MallCheckoutPageState extends ConsumerState<MallCheckoutPage> {
  final TextEditingController _remarkController = TextEditingController();

  MallOrderPreview? _preview;
  MallAddress? _selectedAddress;
  String _clientOrderToken = '';
  bool _loading = true;
  bool _hasError = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _clientOrderToken = generateClientOrderToken();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadAll());
    });
  }

  @override
  void dispose() {
    _remarkController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    final pendingSelected = ref
        .read(selectedCheckoutAddressProvider.notifier)
        .consumeSelected();
    final api = ref.read(mallTradeApiProvider);
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        api.listAddresses(),
        api.previewOrder(
          source: widget.source,
          skuId: widget.skuId,
          qty: widget.qty,
        ),
      ]);
      if (!mounted) {
        return;
      }
      final addresses = results[0] as List<MallAddress>;
      final preview = results[1] as MallOrderPreview;
      setState(() {
        _preview = preview;
        _selectedAddress = pickDefaultAddress(
          addresses,
          preferredId: pendingSelected?.id ?? _selectedAddress?.id,
        );
        _loading = false;
        _hasError = false;
      });
    } on AppApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _hasError = true;
      });
      _showToast(_resolveErrorText(error, MallL10n.of(context)));
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _refreshPreview() async {
    try {
      final preview = await ref
          .read(mallTradeApiProvider)
          .previewOrder(
            source: widget.source,
            skuId: widget.skuId,
            qty: widget.qty,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _preview = preview;
        _hasError = false;
      });
    } on AppApiException catch (error) {
      _showToast(_resolveErrorText(error, MallL10n.of(context)));
    } catch (_) {
      _showToast(MallL10n.of(context).checkoutPreviewFailed);
    }
  }

  Future<void> _openAddressPicker() async {
    final location = Uri(
      path: AppRoutes.mallAddresses,
      queryParameters: <String, String>{
        'select': '1',
        if (_selectedAddress != null) 'selectedId': _selectedAddress!.id,
      },
    ).toString();
    await context.push(location);
    if (!mounted) {
      return;
    }
    final picked = ref
        .read(selectedCheckoutAddressProvider.notifier)
        .consumeSelected();
    try {
      final addresses = await ref.read(mallTradeApiProvider).listAddresses();
      if (!mounted) {
        return;
      }
      setState(() {
        _selectedAddress = pickDefaultAddress(
          addresses,
          preferredId: picked?.id ?? _selectedAddress?.id,
        );
      });
    } catch (_) {
      if (picked != null && mounted) {
        setState(() => _selectedAddress = picked);
      }
    }
  }

  Future<void> _submitOrder() async {
    if (_submitting) {
      return;
    }
    final l10n = MallL10n.of(context);
    final preview = _preview;
    final address = _selectedAddress;
    if (preview == null) {
      return;
    }
    if (address == null) {
      _showToast(l10n.checkoutSelectAddress);
      return;
    }

    setState(() => _submitting = true);
    try {
      final order = await ref
          .read(mallTradeApiProvider)
          .createOrder(
            MallOrderCreateRequest(
              source: widget.source,
              skuId: widget.source == MallOrderSource.directBuy
                  ? widget.skuId
                  : null,
              qty: widget.source == MallOrderSource.directBuy
                  ? widget.qty
                  : null,
              addressId: address.id,
              expectedPayAmount: preview.payAmount,
              clientOrderToken: _clientOrderToken,
              buyerRemark: _remarkController.text,
            ),
          );

      // 购物车结算成单后尽力刷新购物车与底栏角标，失败绝不阻断跳收银台。
      if (widget.source == MallOrderSource.cart) {
        try {
          await ref.read(cartProvider.notifier).fetchCart(silentError: true);
        } catch (_) {}
      }

      if (!mounted) {
        return;
      }
      context.pushReplacement(AppRoutes.mallCashierPath(order.orderNo));
    } on AppApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.code == AppErrorCodes.mallOrderPriceChanged) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            key: const ValueKey<String>('checkout_price_changed_dialog'),
            title: Text(l10n.checkoutPriceChangedTitle),
            content: Text(l10n.checkoutPriceChangedBody),
            actions: <Widget>[
              FilledButton(
                key: const ValueKey<String>('checkout_price_changed_confirm'),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.confirm),
              ),
            ],
          ),
        );
        // 价格变化后重发新防重令牌并重新拉取预览金额。
        _clientOrderToken = generateClientOrderToken();
        await _refreshPreview();
        return;
      }
      if (error.code == AppErrorCodes.mallOrderDuplicateSubmit) {
        final goOrders = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            key: const ValueKey<String>('checkout_duplicate_submit_dialog'),
            title: Text(l10n.checkoutDuplicateTitle),
            content: Text(l10n.checkoutDuplicateBody),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.close),
              ),
              FilledButton(
                key: const ValueKey<String>('checkout_go_orders_button'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.checkoutGoOrdersAction),
              ),
            ],
          ),
        );
        if (goOrders == true && mounted) {
          context.pushReplacement(AppRoutes.mallOrders);
        }
        return;
      }

      _showToast(_resolveErrorText(error, l10n));
      if (error.code == AppErrorCodes.mallStockInsufficient ||
          error.code == AppErrorCodes.mallCartItemInvalid) {
        await _refreshPreview();
      }
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _resolveErrorText(AppApiException error, MallL10n l10n) {
    return switch (error.code) {
      AppErrorCodes.mallStockInsufficient => l10n.errStockInsufficient,
      AppErrorCodes.mallCartLimitExceeded => l10n.errCartLimitExceeded,
      AppErrorCodes.mallCartItemInvalid => l10n.errCartItemInvalid,
      AppErrorCodes.mallItemQtyInvalid => l10n.errItemQtyInvalid,
      _ => error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
    };
  }

  void _showToast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final preview = _preview;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkoutTitle)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_hasError || preview == null)
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.checkoutPreviewFailed,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: _loadAll,
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(14),
                children: <Widget>[
                  _buildAddressCard(l10n, tokens),
                  const SizedBox(height: 12),
                  _buildItemsCard(preview, baseUrl, l10n, tokens),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: TextField(
                        key: const ValueKey<String>(
                          'mall_checkout_remark_input',
                        ),
                        controller: _remarkController,
                        maxLength: 255,
                        decoration: InputDecoration(
                          labelText: l10n.checkoutRemarkLabel,
                          hintText: l10n.checkoutRemarkHint,
                          border: InputBorder.none,
                          counterText: '',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAmountSummaryCard(preview, l10n, tokens),
                  if (!preview.payAvailable ||
                      preview.mockPayEnabled) ...<Widget>[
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
                                preview.mockPayEnabled
                                    ? l10n.checkoutMockPayHint
                                    : l10n.checkoutPayUnavailableHint,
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
      bottomNavigationBar: preview == null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                border: Border(top: BorderSide(color: tokens.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: <Widget>[
                    Text(
                      '${l10n.checkoutPayAmount}：',
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        MoneyFormat.formatYuanString(
                          preview.payAmount,
                          withSymbol: true,
                        ),
                        key: const ValueKey<String>('mall_checkout_pay_amount'),
                        style: SolidTheme.tabularFigures(
                          TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: tokens.price,
                          ),
                        ),
                      ),
                    ),
                    FilledButton(
                      key: const ValueKey<String>(
                        'mall_checkout_submit_button',
                      ),
                      onPressed: _submitting
                          ? null
                          : () => unawaited(_submitOrder()),
                      child: Text(l10n.checkoutSubmitAction),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAddressCard(MallL10n l10n, SolidThemeTokens tokens) {
    final address = _selectedAddress;
    return Card(
      child: ListTile(
        key: const ValueKey<String>('mall_checkout_address_card'),
        leading: Icon(Icons.location_on_outlined, color: tokens.primary),
        title: address == null
            ? Text(
                l10n.checkoutSelectAddress,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              )
            : Text(
                '${address.receiverName}  ${address.receiverPhone}',
                style: SolidTheme.tabularFigures(
                  TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
        subtitle: address == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  address.fullAddressText,
                  style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                ),
              ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => unawaited(_openAddressPicker()),
      ),
    );
  }

  Widget _buildItemsCard(
    MallOrderPreview preview,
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
            for (var i = 0; i < preview.items.length; i++) ...<Widget>[
              _buildOrderItemRow(preview.items[i], baseUrl, tokens),
              if (i < preview.items.length - 1)
                Divider(height: 18, color: tokens.border),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOrderItemRow(
    MallOrderItem item,
    String baseUrl,
    SolidThemeTokens tokens,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SolidNetworkImage(
          url: item.imageUrl,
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
                item.spuName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              if (item.specLabel.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  item.specLabel,
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Text(
                    MoneyFormat.formatYuanString(
                      item.unitPrice,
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
                    '× ${item.qty}',
                    style: SolidTheme.tabularFigures(
                      TextStyle(fontSize: 13, color: tokens.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAmountSummaryCard(
    MallOrderPreview preview,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: <Widget>[
            _SummaryRow(
              label: l10n.checkoutGoodsAmount,
              value: MoneyFormat.formatYuanString(
                preview.goodsAmount,
                withSymbol: true,
              ),
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: l10n.checkoutFreightAmount,
              value: MoneyFormat.formatYuanString(
                preview.freightAmount,
                withSymbol: true,
              ),
            ),
            Divider(height: 18, color: tokens.border),
            _SummaryRow(
              label: l10n.checkoutPayAmount,
              value: MoneyFormat.formatYuanString(
                preview.payAmount,
                withSymbol: true,
              ),
              highlight: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Row(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: highlight ? 14 : 13.5,
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w400,
            color: highlight ? tokens.textPrimary : tokens.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: SolidTheme.tabularFigures(
            TextStyle(
              fontSize: highlight ? 16 : 14,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              color: highlight ? tokens.price : tokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
