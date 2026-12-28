/// 应用壳层商城扩展单点装配文件（所有商城 Provider 覆写统一收口于此）。
///
/// 当 `scripts/check-mall-prune.sh` 剥离 `EXT:MALL` 围栏后，
/// 本文件无任何残留商城引用并安全返回空覆写列表。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/misc.dart';

// === EXT:MALL:START ===
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/hooks/mall_slots.dart';
import '../core/network/api_result.dart';
import '../core/network/app_error_codes.dart';
import '../features/mall/data/mall_trade_models.dart';
import '../features/mall/l10n/mall_l10n.dart';
import '../features/mall/pages/mall_address_edit_page.dart';
import '../features/mall/pages/mall_address_list_page.dart';
import '../features/mall/pages/mall_cart_page.dart';
import '../features/mall/pages/mall_cashier_page.dart';
import '../features/mall/pages/mall_category_page.dart';
import '../features/mall/pages/mall_checkout_page.dart';
import '../features/mall/pages/mall_order_detail_page.dart';
import '../features/mall/pages/mall_order_handoff_page.dart';
import '../features/mall/pages/mall_order_list_page.dart';
import '../features/mall/pages/mall_product_detail_page.dart';
import '../features/mall/pages/mall_product_list_page.dart';
import '../features/mall/providers/cart_provider.dart';
import '../features/mall/providers/mall_browse_providers.dart';
import '../features/mall/widgets/mall_home_section.dart';
import '../features/mall/widgets/mall_mine_section.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';

/// 默认商城路由解析委托实现（映射至商品详情与分类筛选列表）。
final class DefaultMallNavigationDelegate implements MallNavigationDelegate {
  /// 构造默认商城路由解析委托。
  const DefaultMallNavigationDelegate();

  @override
  String? resolveProductLocation(String spuId) {
    final trimmed = spuId.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return AppRoutes.mallProductDetailPath(trimmed);
  }

  @override
  String? resolveCategoryLocation(String categoryId) {
    final trimmed = categoryId.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return Uri(
      path: AppRoutes.mallProducts,
      queryParameters: <String, String>{'categoryId': trimmed},
    ).toString();
  }
}

/// 构建分类 Tab 静态分支。
StatefulShellBranch _buildMallCategoryBranch() => StatefulShellBranch(
  navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'categoryNav'),
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.category,
      builder: (context, state) => const MallCategoryPage(),
    ),
  ],
);

/// 构建购物车 Tab 静态分支。
StatefulShellBranch _buildMallCartBranch() => StatefulShellBranch(
  navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'cartNav'),
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.cart,
      builder: (context, state) => const MallCartPage(),
    ),
  ],
);

/// 构建商城顶层二级路由列表。
///
/// TODO(Ateng): 在工单 #381 中将整单售后 3 页过渡承接替换为真实业务页面。
List<RouteBase> _buildMallTopRoutes() => <RouteBase>[
  GoRoute(
    path: AppRoutes.mallProducts,
    builder: (context, state) => MallProductListPage(
      initialKeyword: state.uri.queryParameters['keyword'],
      categoryId: state.uri.queryParameters['categoryId'],
      title: state.uri.queryParameters['title'],
    ),
  ),
  GoRoute(
    path: AppRoutes.mallProductDetail,
    builder: (context, state) =>
        MallProductDetailPage(productId: state.pathParameters['id'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.mallAddresses,
    builder: (context, state) => MallAddressListPage(
      selectMode: state.uri.queryParameters['select'] == '1',
      selectedId: state.uri.queryParameters['selectedId'],
    ),
  ),
  GoRoute(
    path: AppRoutes.mallAddressEdit,
    builder: (context, state) => MallAddressEditPage(
      addressId: state.uri.queryParameters['id'],
      selectAfterSave: state.uri.queryParameters['select'] == '1',
    ),
  ),
  GoRoute(
    path: AppRoutes.mallCheckout,
    builder: (context, state) => MallCheckoutPage(
      source: MallOrderSource.fromRaw(state.uri.queryParameters['source']),
      skuId: state.uri.queryParameters['skuId'],
      qty: int.tryParse(state.uri.queryParameters['qty'] ?? ''),
    ),
  ),
  GoRoute(
    path: AppRoutes.mallCashier,
    builder: (context, state) =>
        MallCashierPage(orderNo: state.pathParameters['orderNo'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.mallOrders,
    builder: (context, state) =>
        MallOrderListPage(initialStatus: state.uri.queryParameters['status']),
  ),
  GoRoute(
    path: AppRoutes.mallOrderDetail,
    builder: (context, state) =>
        MallOrderDetailPage(orderNo: state.pathParameters['orderNo'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.mallAfterSales,
    builder: (context, state) => MallOrderHandoffPage(
      titleBuilder: (l10n) => l10n.afterSalesHandoffTitle,
    ),
  ),
  GoRoute(
    path: AppRoutes.mallAfterSaleApply,
    builder: (context, state) => MallOrderHandoffPage(
      titleBuilder: (l10n) => l10n.afterSaleApplyHandoffTitle,
      referenceNo: state.uri.queryParameters['orderNo'],
    ),
  ),
  GoRoute(
    path: AppRoutes.mallAfterSaleDetail,
    builder: (context, state) => MallOrderHandoffPage(
      titleBuilder: (l10n) => l10n.afterSaleDetailHandoffTitle,
      referenceNo: state.pathParameters['afterSaleNo'],
    ),
  ),
];

/// 构建商品详情页加购与直购结算真实动作钩子。
MallProductActionHooks _buildMallProductActionHooks(Ref ref) {
  return MallProductActionHooks(
    onAddToCart: (context, product, sku, qty) async {
      final l10n = MallL10n.of(context);
      try {
        await ref.read(cartProvider.notifier).addItem(skuId: sku.id, qty: qty);
        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.addToCartSuccess)));
      } on AppApiException catch (error) {
        if (!context.mounted) {
          return;
        }
        final message = switch (error.code) {
          AppErrorCodes.mallStockInsufficient => l10n.errStockInsufficient,
          AppErrorCodes.mallCartLimitExceeded => l10n.errCartLimitExceeded,
          AppErrorCodes.mallItemQtyInvalid => l10n.errItemQtyInvalid,
          _ =>
            error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
        };
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      } catch (_) {
        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.actionFailed)));
      }
    },
    onBuyNow: (context, product, sku, qty) async {
      final location = Uri(
        path: AppRoutes.mallCheckout,
        queryParameters: <String, String>{
          'source': MallOrderSource.directBuy.apiValue,
          'skuId': sku.id,
          'qty': '$qty',
        },
      ).toString();
      unawaited(context.push(location));
    },
  );
}
// === EXT:MALL:END ===

/// 构建应用启动期商城扩展 Provider 覆写清单。
///
/// 挂载 4 Tab 静态分支、首页/我的页槽位、购物车生命周期监听与加购/直购结算动作。
List<Override> buildMallProviderOverrides() {
  return <Override>[
    // === EXT:MALL:START ===
    mallSessionBootstrapProvider.overrideWith((ref) {
      ref.read(cartProvider.notifier);
    }),
    mallNavigationDelegateProvider.overrideWithValue(
      const DefaultMallNavigationDelegate(),
    ),
    mallUiSlotsProvider.overrideWithValue(
      MallUiSlots(
        homeSectionBuilder: (context) => const MallHomeSection(),
        mineSectionBuilder: (context) => const MallMineSection(),
      ),
    ),
    mallProductActionHooksProvider.overrideWith(_buildMallProductActionHooks),
    mallShellExtensionProvider.overrideWithValue(
      MallShellExtension(
        categoryBranch: _buildMallCategoryBranch(),
        cartBranch: _buildMallCartBranch(),
        extraTopRoutes: _buildMallTopRoutes(),
      ),
    ),
    // === EXT:MALL:END ===
  ];
}
