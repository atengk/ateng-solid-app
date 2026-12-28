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
import '../core/hooks/mall_slots.dart';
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
// === EXT:MALL:END ===

/// 构建应用启动期商城扩展 Provider 覆写清单。
///
/// 当前阶段仅装配路由解析委托，不在运行态注册假占位商城页面；
/// 后续商城浏览与交易切片将在此围栏内挂载真实分支与 UI 槽位。
List<Override> buildMallProviderOverrides() {
  return <Override>[
    // === EXT:MALL:START ===
    mallNavigationDelegateProvider.overrideWithValue(
      const DefaultMallNavigationDelegate(),
    ),
    // === EXT:MALL:END ===
  ];
}
