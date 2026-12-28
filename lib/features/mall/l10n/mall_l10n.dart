/// 商城自治双语字典（严格隔离于 `lib/features/mall/`，零写入核心 ARB）。
///
/// 物理裁剪商城模块时随目录整体移除，保证纯会员骨架词条零残留。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/widgets.dart';

/// 商城模块中英文双语文案集合。
final class MallL10n {
  const MallL10n._({required this.isEnglish});

  /// 当前生效语言是否为英文。
  final bool isEnglish;

  /// 从组件上下文读取当前生效的商城文案集合。
  static MallL10n of(BuildContext context) =>
      fromLocale(Localizations.localeOf(context));

  /// 按指定 [Locale] 构造商城文案集合（非英文统一回落简体中文）。
  static MallL10n fromLocale(Locale locale) =>
      MallL10n._(isEnglish: locale.languageCode.toLowerCase() == 'en');

  /// 关闭按钮文案。
  String get close => isEnglish ? 'Close' : '关闭';

  /// 画廊加载失败提示。
  String get galleryLoadFailed => isEnglish ? 'Unable to load image' : '图片加载失败';

  /// 画廊操作提示。
  String get galleryZoomHint =>
      isEnglish ? 'Pinch or double-tap to zoom' : '双指缩放或双击放大查看';

  /// 商品分享按钮文案。
  String get shareAction => isEnglish ? 'Share' : '分享';

  /// 分享失败提示。
  String get shareFailed =>
      isEnglish ? 'Unable to open share sheet' : '暂时无法调起系统分享';

  /// 微信支付渠道标题。
  String get payWechat => isEnglish ? 'WeChat Pay' : '微信支付';

  /// 支付宝支付渠道标题。
  String get payAlipay => isEnglish ? 'Alipay' : '支付宝';

  /// 模拟沙箱支付渠道标题。
  String get payMock => isEnglish ? 'Sandbox Mock Pay' : '模拟沙箱支付';

  /// 支付取消提示。
  String get payCancelled => isEnglish
      ? 'Payment cancelled. You can retry or switch method.'
      : '已取消支付，可重试或切换其他支付方式';

  /// 支付失败提示。
  String get payFailed => isEnglish
      ? 'Payment failed. Please retry or choose another channel.'
      : '支付未完成，请重试或更换支付方式';

  /// 支付结果确认中文案。
  String get payConfirming => isEnglish
      ? 'Confirming payment status, please refresh shortly.'
      : '支付结果确认中，请稍后刷新订单';

  /// 支付能力未开启降级提示。
  String get payUnavailable => isEnglish
      ? 'Online payment is currently unavailable for this store.'
      : '当前门店暂未开启在线支付';

  /// 通用重试按钮文案。
  String get retry => isEnglish ? 'Retry' : '重试';

  /// 通用刷新按钮文案。
  String get refresh => isEnglish ? 'Refresh' : '刷新';

  /// 凭证图片超过 5MB 提示。
  String get evidenceTooLarge =>
      isEnglish ? 'Each photo must be 5MB or smaller.' : '单张凭证图片不能超过 5MB';

  /// 凭证图片格式非法提示。
  String get evidenceUnsupportedFormat => isEnglish
      ? 'Only JPG, JPEG, PNG, or WEBP photos are supported.'
      : '仅支持 JPG、JPEG、PNG 或 WEBP 格式图片';

  /// 凭证图片为空提示。
  String get evidenceEmptyFile =>
      isEnglish ? 'Selected image is empty.' : '所选图片内容为空';

  // --- 首页橱窗 ---

  /// 首页胶囊搜索栏占位提示。
  String get homeSearchHint => isEnglish ? 'Search products' : '搜索商品';

  /// 首页精选分类区块标题。
  String get homeCategoriesTitle => isEnglish ? 'Categories' : '精选分类';

  /// 首页查看全部分类入口文案。
  String get homeAllCategories => isEnglish ? 'All Categories' : '全部分类';

  /// 首页推荐商品区块标题。
  String get homeRecommendedTitle => isEnglish ? 'Recommended' : '好物推荐';

  /// 首页空状态提示。
  String get homeEmpty =>
      isEnglish ? 'No products available in this store yet.' : '当前门店暂无上架商品';

  /// 首页加载失败提示。
  String get homeLoadFailed =>
      isEnglish ? 'Failed to load store showcase.' : '商城首页加载失败，请稍后重试';

  // --- 分类页 ---

  /// 分类页标题。
  String get categoryTitle => isEnglish ? 'Categories' : '商品分类';

  /// 分类为空提示。
  String get categoryEmpty =>
      isEnglish ? 'No categories configured yet.' : '当前门店暂无可用分类';

  /// 分类加载失败提示。
  String get categoryLoadFailed =>
      isEnglish ? 'Failed to load categories.' : '分类数据加载失败，请重试';

  /// 一级分类下查看全部商品入口。
  String get categoryViewAll =>
      isEnglish ? 'View all in this category' : '查看全部商品';

  /// 一级分类无子分类提示。
  String get categoryNoChildren =>
      isEnglish ? 'Browse all items under this category' : '点击上方按钮浏览该分类全部商品';

  // --- 商品搜索与列表页 ---

  /// 商品列表默认标题。
  String get productListTitle => isEnglish ? 'Products' : '商品列表';

  /// 搜索输入框提示。
  String get searchInputHint =>
      isEnglish ? 'Enter keyword to search' : '输入商品名称或关键词搜索';

  /// 搜索按钮文案。
  String get searchAction => isEnglish ? 'Search' : '搜索';

  /// 搜索历史标题。
  String get searchHistoryTitle => isEnglish ? 'Recent Searches' : '最近搜索';

  /// 清空搜索历史按钮文案。
  String get searchHistoryClear => isEnglish ? 'Clear' : '清空';

  /// 综合排序标签。
  String get sortDefault => isEnglish ? 'Default' : '综合';

  /// 销量排序标签。
  String get sortSalesDesc => isEnglish ? 'Sales' : '销量';

  /// 价格升序标签。
  String get sortPriceAsc => isEnglish ? 'Price ↑' : '价格低到高';

  /// 价格降序标签。
  String get sortPriceDesc => isEnglish ? 'Price ↓' : '价格高到低';

  /// 列表为空提示。
  String get productListEmpty =>
      isEnglish ? 'No matching products found.' : '未找到匹配的商品';

  /// 列表加载失败提示。
  String get productListLoadFailed =>
      isEnglish ? 'Failed to load products.' : '商品列表加载失败，请重试';

  /// 上拉加载更多文案。
  String get loadingMore => isEnglish ? 'Loading more…' : '正在加载更多…';

  /// 没有更多数据文案。
  String get noMoreData => isEnglish ? 'No more products' : '已加载全部商品';

  /// 商品销量前缀文案。
  String salesText(int count) => isEnglish ? '$count sold' : '已售 $count';

  // --- 商品详情与规格弹层 ---

  /// 商品详情页标题。
  String get productDetailTitle => isEnglish ? 'Product Details' : '商品详情';

  /// 商品详情加载失败提示。
  String get productDetailLoadFailed =>
      isEnglish ? 'Failed to load product details.' : '商品详情加载失败，请重试';

  /// 规格选择入口标签。
  String get specSelectLabel => isEnglish ? 'Specification' : '已选规格';

  /// 未选规格占位提示。
  String get specChoosePlaceholder => isEnglish ? 'Select options' : '请选择规格';

  /// 详情图文区块标题。
  String get detailSectionTitle => isEnglish ? 'Details' : '商品详情';

  /// 暂无详情内容提示。
  String get detailEmpty => isEnglish ? 'No extra detail blocks.' : '暂无更多图文详情';

  /// 底部栏加入购物车按钮。
  String get addToCartAction => isEnglish ? 'Add to Cart' : '加入购物车';

  /// 底部栏立即购买按钮。
  String get buyNowAction => isEnglish ? 'Buy Now' : '立即购买';

  /// 规格弹层确认加购文案。
  String get specConfirmAddToCart => isEnglish ? 'Add to Cart' : '确认加入购物车';

  /// 规格弹层确认直购文案。
  String get specConfirmBuyNow => isEnglish ? 'Buy Now' : '确认立即购买';

  /// 数量标签。
  String get quantityLabel => isEnglish ? 'Quantity' : '购买数量';

  /// 售罄状态文案。
  String get soldOutLabel => isEnglish ? 'Sold out' : '暂时缺货';

  /// 库存展示文案。
  String stockText(int stock) => isEnglish ? 'Stock: $stock' : '库存 $stock 件';

  /// 缺项规格提示。
  String specMissingPrompt(List<String> names) => isEnglish
      ? 'Please select: ${names.join(', ')}'
      : '请选择：${names.join('、')}';

  /// 单笔限购上限提示。
  String get maxQtyLimitHint =>
      isEnglish ? 'Up to 99 items per order.' : '单次最多选择 99 件';

  /// 刷新实时 SKU 失败提示。
  String get skuRefreshFailed => isEnglish
      ? 'Failed to refresh latest stock. Please try again.'
      : '刷新最新价格与库存失败，请稍后重试';

  /// 当前切片尚未接入交易动作提示。
  String get actionNotReadyHint => isEnglish
      ? 'Cart and checkout will be available after the trade module is enabled.'
      : '当前版本暂未接入加购与结算动作';

  /// 分享完成提示。
  String get shareSuccess => isEnglish ? 'Share sheet opened' : '已调起系统分享';
}
