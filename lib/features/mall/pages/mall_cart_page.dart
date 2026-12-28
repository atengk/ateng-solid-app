/// 购物车 Tab 页面（路由：`/cart`，游客温和引导留驻 + 已登录服务端真源）。
///
/// 关键约束：
/// - 游客态绝不强制弹飞离开 `/cart`，温和展示“登录后查看购物车”引导卡与去登录按钮；
/// - 已登录态按有效与失效商品分组，支持单选、全选（后端跳过失效项）、加减数量 `1..99`、
///   单条删除与一键清理失效商品，并实时同步底栏角标。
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
import '../../member/providers/auth_session_provider.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../providers/cart_provider.dart';
import '../utils/mall_sku_matrix.dart';

/// 购物车页面。
class MallCartPage extends ConsumerStatefulWidget {
  /// 构造购物车页面。
  const MallCartPage({super.key});

  @override
  ConsumerState<MallCartPage> createState() => _MallCartPageState();
}

class _MallCartPageState extends ConsumerState<MallCartPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final notifier = ref.read(cartProvider.notifier);
      if (notifier.canSyncCart) {
        unawaited(notifier.fetchCart(silentError: true));
      }
    });
  }

  void _showToast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _runCartAction(Future<Object?> Function() action) async {
    final l10n = MallL10n.of(context);
    try {
      await action();
    } on AppApiException catch (error) {
      final message = switch (error.code) {
        AppErrorCodes.mallStockInsufficient => l10n.errStockInsufficient,
        AppErrorCodes.mallCartLimitExceeded => l10n.errCartLimitExceeded,
        AppErrorCodes.mallCartItemInvalid => l10n.errCartItemInvalid,
        AppErrorCodes.mallItemQtyInvalid => l10n.errItemQtyInvalid,
        _ =>
          error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
      };
      _showToast(message);
    } catch (_) {
      _showToast(l10n.actionFailed);
    }
  }

  void _goToCheckout() {
    final location = Uri(
      path: AppRoutes.mallCheckout,
      queryParameters: <String, String>{
        'source': MallOrderSource.cart.apiValue,
      },
    ).toString();
    unawaited(context.push(location));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final auth = ref.watch(authSessionProvider);
    final cartState = ref.watch(cartProvider);
    final baseUrl = ref.watch(apiClientProvider).baseUrl;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cartTitle)),
      body: SafeArea(
        child: !auth.isLoggedIn
            ? _buildGuestGuide(context, l10n, tokens)
            : _buildAuthenticatedBody(cartState, baseUrl, l10n, tokens),
      ),
      bottomNavigationBar: (auth.isLoggedIn && cartState.validItems.isNotEmpty)
          ? _buildCheckoutBar(cartState, l10n, tokens)
          : null,
    );
  }

  Widget _buildGuestGuide(
    BuildContext context,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Card(
            key: const ValueKey<String>('mall_cart_guest_card'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 48,
                    color: tokens.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.cartGuestTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.cartGuestSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey<String>(
                        'mall_cart_guest_login_button',
                      ),
                      onPressed: () => unawaited(
                        context.push(
                          AppRoutes.buildLoginLocation(
                            redirect: AppRoutes.cart,
                          ),
                        ),
                      ),
                      child: Text(l10n.cartGuestLoginAction),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthenticatedBody(
    CartState state,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    if (state.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.hasError && state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: tokens.textSecondary,
              ),
              const SizedBox(height: 10),
              Text(
                l10n.cartLoadFailed,
                style: TextStyle(color: tokens.textSecondary),
              ),
              const SizedBox(height: 14),
              FilledButton.tonal(
                onPressed: () => _runCartAction(
                  () => ref.read(cartProvider.notifier).fetchCart(),
                ),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(cartProvider.notifier).fetchCart(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: <Widget>[
            SizedBox(
              height: 400,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.remove_shopping_cart_outlined,
                    size: 48,
                    color: tokens.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.cartEmpty,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: () => context.go(AppRoutes.home),
                    child: Text(l10n.cartGoShopping),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final validItems = state.validItems;
    final invalidItems = state.invalidItems;

    return RefreshIndicator(
      onRefresh: () => ref.read(cartProvider.notifier).fetchCart(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: <Widget>[
          for (final item in validItems) ...<Widget>[
            _buildValidItemCard(item, baseUrl, l10n, tokens, state.mutating),
            const SizedBox(height: 10),
          ],
          if (invalidItems.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Card(
              key: const ValueKey<String>('mall_cart_invalid_section'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.cartInvalidSectionTitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey<String>(
                            'mall_cart_clear_invalid',
                          ),
                          onPressed: state.mutating
                              ? null
                              : () => _runCartAction(
                                  () => ref
                                      .read(cartProvider.notifier)
                                      .clearInvalidItems(),
                                ),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.cartClearInvalid),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < invalidItems.length; i++) ...<Widget>[
                      _buildInvalidItemRow(
                        invalidItems[i],
                        baseUrl,
                        l10n,
                        tokens,
                        state.mutating,
                      ),
                      if (i < invalidItems.length - 1)
                        Divider(height: 16, color: tokens.border),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildValidItemCard(
    MallCartItem item,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
    bool busy,
  ) {
    final maxAllowed = item.stock > 0
        ? item.stock.clamp(1, maxPurchaseQty)
        : maxPurchaseQty;
    return Card(
      key: ValueKey<String>('mall_cart_item_${item.skuId}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 10, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Checkbox(
              key: ValueKey<String>('mall_cart_select_${item.skuId}'),
              value: item.selected,
              onChanged: busy
                  ? null
                  : (value) => _runCartAction(
                      () => ref
                          .read(cartProvider.notifier)
                          .toggleItemSelected(
                            skuId: item.skuId,
                            selected: value ?? false,
                          ),
                    ),
            ),
            SolidNetworkImage(
              url: item.imageUrl,
              baseUrl: baseUrl,
              width: 72,
              height: 72,
              memCacheWidth: 240,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.spuName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        key: ValueKey<String>('mall_cart_delete_${item.skuId}'),
                        tooltip: l10n.cartDelete,
                        visualDensity: VisualDensity.compact,
                        onPressed: busy
                            ? null
                            : () => _runCartAction(
                                () => ref
                                    .read(cartProvider.notifier)
                                    .deleteItems(<String>[item.skuId]),
                              ),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (item.specLabel.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      item.specLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          MoneyFormat.formatYuanString(
                            item.price,
                            withSymbol: true,
                          ),
                          style: SolidTheme.tabularFigures(
                            TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: tokens.price,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        key: ValueKey<String>('mall_cart_minus_${item.skuId}'),
                        visualDensity: VisualDensity.compact,
                        onPressed: (busy || item.qty <= 1)
                            ? null
                            : () => _runCartAction(
                                () => ref
                                    .read(cartProvider.notifier)
                                    .updateItemQty(
                                      skuId: item.skuId,
                                      qty: item.qty - 1,
                                    ),
                              ),
                        icon: const Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 20,
                        ),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${item.qty}',
                          key: ValueKey<String>('mall_cart_qty_${item.skuId}'),
                          textAlign: TextAlign.center,
                          style: SolidTheme.tabularFigures(
                            const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        key: ValueKey<String>('mall_cart_plus_${item.skuId}'),
                        visualDensity: VisualDensity.compact,
                        onPressed: (busy || item.qty >= maxAllowed)
                            ? null
                            : () => _runCartAction(
                                () => ref
                                    .read(cartProvider.notifier)
                                    .updateItemQty(
                                      skuId: item.skuId,
                                      qty: item.qty + 1,
                                    ),
                              ),
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 20,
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

  Widget _buildInvalidItemRow(
    MallCartItem item,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
    bool busy,
  ) {
    return Row(
      children: <Widget>[
        Opacity(
          opacity: 0.5,
          child: SolidNetworkImage(
            url: item.imageUrl,
            baseUrl: baseUrl,
            width: 56,
            height: 56,
            memCacheWidth: 160,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                item.spuName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: tokens.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                item.invalidReason.isNotEmpty
                    ? item.invalidReason
                    : l10n.cartInvalidDefaultReason,
                style: TextStyle(fontSize: 12, color: tokens.warning),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: l10n.cartDelete,
          onPressed: busy
              ? null
              : () => _runCartAction(
                  () => ref.read(cartProvider.notifier).deleteItems(<String>[
                    item.skuId,
                  ]),
                ),
          icon: Icon(
            Icons.close_rounded,
            size: 18,
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutBar(
    CartState state,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            Checkbox(
              key: const ValueKey<String>('mall_cart_select_all'),
              value: state.allSelected,
              onChanged: state.mutating
                  ? null
                  : (value) => _runCartAction(
                      () => ref
                          .read(cartProvider.notifier)
                          .toggleSelectAll(value ?? !state.allSelected),
                    ),
            ),
            Text(
              l10n.cartSelectAll,
              style: TextStyle(fontSize: 13, color: tokens.textPrimary),
            ),
            const Spacer(),
            Text(
              l10n.cartTotalPrefix,
              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
            ),
            Text(
              MoneyFormat.formatYuanString(
                state.selectedAmount,
                withSymbol: true,
              ),
              key: const ValueKey<String>('mall_cart_selected_amount'),
              style: SolidTheme.tabularFigures(
                TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: tokens.price,
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              key: const ValueKey<String>('mall_cart_checkout_button'),
              onPressed: state.selectedQty > 0 && !state.mutating
                  ? _goToCheckout
                  : null,
              child: Text(l10n.cartCheckoutAction(state.selectedQty)),
            ),
          ],
        ),
      ),
    );
  }
}
