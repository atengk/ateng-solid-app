/// 商城扩展无环 UI 槽位与导航委托抽象（严禁 `core` 与 `member` 反向引用 `mall`）。
///
/// 通过默认空实现与应用壳层单点注入承载三类解耦接缝：
/// 1. 首页橱窗视图构建槽（商城开启态替换首页主体）；
/// 2. “我的”页订单快捷卡与收货地址入口槽；
/// 3. 扫码与外部深链到商品详情或分类列表的路由解析委托。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 商城分区视图构造签名。
typedef MallSectionWidgetBuilder = Widget Function(BuildContext context);

/// 商城 UI 扩展槽位不可变集合（纯会员运行态默认全空）。
final class MallUiSlots {
  /// 构造商城 UI 槽位集合。
  const MallUiSlots({this.homeSectionBuilder, this.mineSectionBuilder});

  /// 首页商城橱窗主体构建器（保持顶部门店/扫码栏不变）。
  final MallSectionWidgetBuilder? homeSectionBuilder;

  /// “我的”页个人资料卡下方的订单快捷卡与收货地址入口构建器。
  final MallSectionWidgetBuilder? mineSectionBuilder;

  /// 是否已装配首页橱窗视图。
  bool get hasHomeSection => homeSectionBuilder != null;

  /// 是否已装配“我的”页商城入口视图。
  bool get hasMineSection => mineSectionBuilder != null;

  /// 默认空槽位（纯会员壳态）。
  static const MallUiSlots empty = MallUiSlots();
}

/// 商城深链与扫码目标导航解析委托。
abstract interface class MallNavigationDelegate {
  /// 解析商品详情站内路由地址（未安装商城时返回 `null`）。
  String? resolveProductLocation(String spuId);

  /// 解析商品分类筛选列表站内路由地址（未安装商城时返回 `null`）。
  String? resolveCategoryLocation(String categoryId);
}

/// 默认空商城导航委托（纯会员壳态）。
final class NoopMallNavigationDelegate implements MallNavigationDelegate {
  /// 构造空商城导航委托。
  const NoopMallNavigationDelegate();

  @override
  String? resolveProductLocation(String spuId) => null;

  @override
  String? resolveCategoryLocation(String categoryId) => null;
}

/// 商城 UI 扩展槽位提供者（由应用壳层 `EXT:MALL` 围栏或离线测试覆写）。
final mallUiSlotsProvider = Provider<MallUiSlots>((ref) => MallUiSlots.empty);

/// 商城目标路由解析委托提供者（由应用壳层 `EXT:MALL` 围栏或离线测试覆写）。
final mallNavigationDelegateProvider = Provider<MallNavigationDelegate>(
  (ref) => const NoopMallNavigationDelegate(),
);

/// 商城会话级无环启动挂钩（在 `AppShell` 首次渲染前激活购物车监听与钩子注册）。
final mallSessionBootstrapProvider = Provider<void>((ref) {});
