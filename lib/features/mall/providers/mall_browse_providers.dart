/// 商城公开浏览数据 Provider 与商品交易动作扩展钩子。
///
/// 通过 [MallProductActionHooks] 解耦公开商品详情页与后续加购/直购结算切片，
/// 确保购物车与结算模块可在零重构浏览页的前提下完成接线。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_public_api.dart';
import '../data/mall_public_models.dart';

/// 商品详情页加购/直购动作签名。
typedef MallSkuActionCallback = Future<void> Function(
  BuildContext context,
  MallPublicProductDetail product,
  MallPublicSku sku,
  int qty,
);

/// 商品详情页交易扩展钩子集合（当前浏览切片默认空实现，后续交易切片覆写注入）。
final class MallProductActionHooks {
  /// 构造商品详情交易动作钩子。
  const MallProductActionHooks({this.onAddToCart, this.onBuyNow});

  /// 确认加入购物车回调。
  final MallSkuActionCallback? onAddToCart;

  /// 确认立即购买（直购结算）回调。
  final MallSkuActionCallback? onBuyNow;

  /// 默认空钩子。
  static const MallProductActionHooks empty = MallProductActionHooks();
}

/// 商品详情交易扩展钩子提供者。
final mallProductActionHooksProvider = Provider<MallProductActionHooks>(
  (ref) => MallProductActionHooks.empty,
);

/// 公开商城首页聚合数据提供者（按当前门店 ID 与 `mallEnabled` 响应刷新）。
final mallHomeProvider = FutureProvider.autoDispose<MallPublicHome>((ref) {
  final bootState = ref.watch(tenantBootProvider);
  final mallEnabled = bootState.config?.mallEnabled ?? false;
  if (!mallEnabled) {
    return MallPublicHome.empty;
  }
  return ref.watch(mallPublicApiProvider).getHome();
});

/// 公开两级商品分类树数据提供者（按当前门店 ID 与 `mallEnabled` 响应刷新）。
final mallCategoriesProvider =
    FutureProvider.autoDispose<List<MallPublicCategory>>((ref) {
      final bootState = ref.watch(tenantBootProvider);
      final mallEnabled = bootState.config?.mallEnabled ?? false;
      if (!mallEnabled) {
        return const <MallPublicCategory>[];
      }
      return ref.watch(mallPublicApiProvider).getCategoryTree();
    });
