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
import 'package:go_router/go_router.dart';

import '../core/hooks/mall_slots.dart';
import '../features/mall/pages/mall_category_page.dart';
import '../features/mall/pages/mall_product_detail_page.dart';
import '../features/mall/pages/mall_product_list_page.dart';
import '../features/mall/widgets/mall_home_section.dart';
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

/// 构建当前切片的商城顶层公开浏览路由列表（暂不建假占位购物车 Tab）。
List<RouteBase> _buildMallPublicRoutes() => <RouteBase>[
  GoRoute(
    path: AppRoutes.category,
    builder: (context, state) => const MallCategoryPage(),
  ),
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
];
// === EXT:MALL:END ===

/// 构建应用启动期商城扩展 Provider 覆写清单。
///
/// 当前阶段挂载首页橱窗、公开浏览 3 页与深链委托，
/// 保持 `hasMallTabs == false` 以避免注册假占位购物车 Tab。
List<Override> buildMallProviderOverrides() {
  return <Override>[
    // === EXT:MALL:START ===
    mallNavigationDelegateProvider.overrideWithValue(
      const DefaultMallNavigationDelegate(),
    ),
    mallUiSlotsProvider.overrideWithValue(
      MallUiSlots(homeSectionBuilder: (context) => const MallHomeSection()),
    ),
    mallShellExtensionProvider.overrideWithValue(
      MallShellExtension(extraTopRoutes: _buildMallPublicRoutes()),
    ),
    // === EXT:MALL:END ===
  ];
}
