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

  // --- 我的页商城快捷入口 ---

  /// 我的订单快捷卡标题。
  String get mineOrdersTitle => isEnglish ? 'My Orders' : '我的订单';

  /// 查看全部订单入口。
  String get mineOrdersAll => isEnglish ? 'All Orders' : '全部订单';

  /// 待付款入口文案。
  String get mineOrderPendingPay => isEnglish ? 'To Pay' : '待付款';

  /// 待发货入口文案。
  String get mineOrderPendingShip => isEnglish ? 'To Ship' : '待发货';

  /// 待收货入口文案。
  String get mineOrderShipped => isEnglish ? 'To Receive' : '待收货';

  /// 售后服务入口文案。
  String get mineAfterSales => isEnglish ? 'After-Sales' : '售后服务';

  /// 收货地址入口标题。
  String get mineAddressesTitle => isEnglish ? 'Shipping Addresses' : '收货地址';

  /// 收货地址入口说明。
  String get mineAddressesDesc =>
      isEnglish ? 'Manage delivery addresses' : '管理收货人与默认地址';

  // --- 购物车 ---

  /// 购物车标题。
  String get cartTitle => isEnglish ? 'Cart' : '购物车';

  /// 游客态引导标题。
  String get cartGuestTitle =>
      isEnglish ? 'Sign in to view your cart' : '登录后查看购物车';

  /// 游客态引导说明。
  String get cartGuestSubtitle => isEnglish
      ? 'Your cart stays synced across devices once signed in.'
      : '登录后即可跨端同步购物车、勾选结算与查看最新库存';

  /// 游客态去登录按钮。
  String get cartGuestLoginAction => isEnglish ? 'Sign In Now' : '去登录';

  /// 购物车为空提示。
  String get cartEmpty => isEnglish ? 'Your cart is empty.' : '购物车还是空的，去逛逛好物吧';

  /// 去逛逛按钮。
  String get cartGoShopping => isEnglish ? 'Browse Products' : '去逛逛';

  /// 购物车加载失败提示。
  String get cartLoadFailed =>
      isEnglish ? 'Failed to load cart.' : '购物车加载失败，请重试';

  /// 失效商品分组标题。
  String get cartInvalidSectionTitle =>
      isEnglish ? 'Unavailable Items' : '已失效商品';

  /// 失效默认标签。
  String get cartInvalidDefaultReason =>
      isEnglish ? 'Item unavailable' : '商品已失效';

  /// 一键清理失效商品按钮。
  String get cartClearInvalid => isEnglish ? 'Clear Invalid' : '一键清理失效商品';

  /// 删除按钮文案。
  String get cartDelete => isEnglish ? 'Remove' : '删除';

  /// 全选文案。
  String get cartSelectAll => isEnglish ? 'All' : '全选';

  /// 合计前缀文案。
  String get cartTotalPrefix => isEnglish ? 'Total: ' : '合计：';

  /// 去结算按钮文案。
  String cartCheckoutAction(int count) =>
      isEnglish ? 'Checkout ($count)' : '去结算 ($count)';

  /// 加购成功提示。
  String get addToCartSuccess => isEnglish ? 'Added to cart' : '已加入购物车';

  /// 库存不足错误提示（`128015`）。
  String get errStockInsufficient => isEnglish
      ? 'Insufficient stock. Please adjust quantity.'
      : '商品库存不足，请调整数量';

  /// 购物车种类上限错误提示（`128016`）。
  String get errCartLimitExceeded =>
      isEnglish ? 'Cart limit reached (up to 50 items).' : '购物车商品种类已达上限（50 种）';

  /// 无有效结算商品提示（`128017`）。
  String get errCartItemInvalid =>
      isEnglish ? 'No valid selected items to check out.' : '暂无有效可结算商品，请刷新购物车';

  /// 数量越界提示（`128020`）。
  String get errItemQtyInvalid =>
      isEnglish ? 'Quantity must be between 1 and 99.' : '购买数量须在 1 到 99 之间';

  /// 通用操作失败提示。
  String get actionFailed =>
      isEnglish ? 'Action failed. Please try again.' : '操作失败，请稍后重试';

  // --- 收货地址 ---

  /// 收货地址列表标题。
  String get addressListTitle => isEnglish ? 'Shipping Addresses' : '收货地址';

  /// 选择地址标题。
  String get addressSelectTitle => isEnglish ? 'Select Address' : '选择收货地址';

  /// 地址为空提示。
  String get addressEmpty =>
      isEnglish ? 'No shipping addresses saved yet.' : '暂无收货地址，请先新增';

  /// 默认地址徽标。
  String get addressDefaultBadge => isEnglish ? 'Default' : '默认';

  /// 设为默认按钮。
  String get addressSetDefault => isEnglish ? 'Set Default' : '设为默认';

  /// 编辑按钮。
  String get addressEditAction => isEnglish ? 'Edit' : '编辑';

  /// 删除按钮。
  String get addressDeleteAction => isEnglish ? 'Delete' : '删除';

  /// 删除地址确认标题。
  String get addressDeleteConfirmTitle =>
      isEnglish ? 'Delete Address' : '确认删除地址';

  /// 删除地址确认正文。
  String get addressDeleteConfirmBody => isEnglish
      ? 'Remove this shipping address? This will not affect existing orders.'
      : '删除后不影响已创建订单的收货快照，是否继续？';

  /// 新增地址按钮。
  String get addressAddAction => isEnglish ? 'Add Address' : '新增收货地址';

  /// 新增地址页标题。
  String get addressCreateTitle => isEnglish ? 'Add Address' : '新增收货地址';

  /// 编辑地址页标题。
  String get addressEditTitle => isEnglish ? 'Edit Address' : '编辑收货地址';

  /// 地址上限提示（20 条 / `128019`）。
  String get addressLimitExceeded => isEnglish
      ? 'You can save up to 20 shipping addresses.'
      : '收货地址数量已达上限（20 条）';

  /// 收货人标签。
  String get addressReceiverLabel => isEnglish ? 'Recipient' : '收货人';

  /// 收货人占位。
  String get addressReceiverHint => isEnglish ? 'Enter full name' : '请输入收货人姓名';

  /// 手机号标签。
  String get addressPhoneLabel => isEnglish ? 'Phone Number' : '手机号';

  /// 手机号占位。
  String get addressPhoneHint =>
      isEnglish ? '11-digit mobile number' : '请输入 11 位中国大陆手机号';

  /// 所在地区标签。
  String get addressRegionLabel => isEnglish ? 'Region' : '所在地区';

  /// 所在地区占位。
  String get addressRegionHint =>
      isEnglish ? 'Select province / city / district' : '请选择省 / 市 / 区县';

  /// 详细地址标签。
  String get addressDetailLabel => isEnglish ? 'Street Address' : '详细地址';

  /// 详细地址占位。
  String get addressDetailHint =>
      isEnglish ? 'Building, unit, room number' : '请输入街道、楼栋、门牌号';

  /// 默认地址开关文案。
  String get addressDefaultSwitchLabel =>
      isEnglish ? 'Set as default address' : '设为默认收货地址';

  /// 保存地址按钮。
  String get addressSaveAction => isEnglish ? 'Save Address' : '保存地址';

  /// 收货人必填提示。
  String get addressReceiverRequired =>
      isEnglish ? 'Please enter recipient name.' : '请输入收货人姓名';

  /// 手机号格式校验提示。
  String get addressPhoneInvalid => isEnglish
      ? 'Please enter a valid 11-digit mobile number.'
      : '请输入正确的 11 位手机号码';

  /// 所在地区必填提示。
  String get addressRegionRequired =>
      isEnglish ? 'Please select province, city, and district.' : '请选择完整的省市区';

  /// 详细地址必填提示。
  String get addressDetailRequired =>
      isEnglish ? 'Please enter street address.' : '请输入详细收货地址';

  /// 三级地区选择器标题。
  String get regionPickerTitle => isEnglish ? 'Select Region' : '选择所在地区';

  /// 确认按钮通用文案。
  String get confirm => isEnglish ? 'Confirm' : '确定';

  /// 取消按钮通用文案。
  String get cancel => isEnglish ? 'Cancel' : '取消';

  // --- 结算确认页 ---

  /// 结算页标题。
  String get checkoutTitle => isEnglish ? 'Checkout' : '确认订单';

  /// 请选择收货地址占位。
  String get checkoutSelectAddress =>
      isEnglish ? 'Add or select a shipping address' : '请添加或选择收货地址';

  /// 商品清单区块标题。
  String get checkoutItemsTitle => isEnglish ? 'Order Items' : '商品清单';

  /// 买家留言标签。
  String get checkoutRemarkLabel => isEnglish ? 'Order Note' : '买家留言';

  /// 买家留言占位。
  String get checkoutRemarkHint => isEnglish
      ? 'Optional note for the store (up to 255 chars)'
      : '选填，最多 255 字';

  /// 商品总价标签。
  String get checkoutGoodsAmount => isEnglish ? 'Subtotal' : '商品总价';

  /// 运费标签。
  String get checkoutFreightAmount => isEnglish ? 'Shipping' : '运费';

  /// 应付金额标签。
  String get checkoutPayAmount => isEnglish ? 'Total Payable' : '应付总额';

  /// 支付通道不可用提示。
  String get checkoutPayUnavailableHint => isEnglish
      ? 'Online payment is currently unavailable. You can still submit the order and pay later.'
      : '当前门店暂未开启在线支付，提交后可在订单中查看支付状态';

  /// 模拟沙箱支付提示。
  String get checkoutMockPayHint => isEnglish
      ? 'Sandbox mock payment is enabled in this environment.'
      : '当前环境已开启受控模拟沙箱支付，可在收银台完成联调付款';

  /// 提交订单按钮。
  String get checkoutSubmitAction => isEnglish ? 'Place Order' : '提交订单';

  /// 结算预览加载失败。
  String get checkoutPreviewFailed =>
      isEnglish ? 'Failed to load checkout summary.' : '结算预览加载失败，请重试';

  /// 价格变动弹窗标题（`128023`）。
  String get checkoutPriceChangedTitle =>
      isEnglish ? 'Price Updated' : '商品价格已变动';

  /// 价格变动弹窗正文（`128023`）。
  String get checkoutPriceChangedBody => isEnglish
      ? 'Item prices have changed. We will refresh the latest total and order token for your confirmation.'
      : '商品价格或应付金额已更新，确认后将为您刷新最新金额与防重令牌，请核对后重新提交。';

  /// 重复提交弹窗标题（`128024`）。
  String get checkoutDuplicateTitle =>
      isEnglish ? 'Order Already Submitted' : '订单已提交';

  /// 重复提交弹窗正文（`128024`）。
  String get checkoutDuplicateBody => isEnglish
      ? 'This order is being processed. Please check your order list instead of submitting again.'
      : '请勿重复下单，您可前往「我的订单」查看最新订单状态。';

  /// 前往订单列表按钮。
  String get checkoutGoOrdersAction => isEnglish ? 'View Orders' : '前往订单列表';

  // --- 订单/收银台/售后过渡承接 ---

  /// 收银台过渡标题。
  String get cashierHandoffTitle => isEnglish ? 'Cashier' : '订单收银台';

  /// 售后过渡标题。
  String get afterSalesHandoffTitle => isEnglish ? 'After-Sales' : '售后记录';

  /// 订单过渡说明。
  String get handoffPendingMessage => isEnglish
      ? 'Order created successfully. Full cashier, order list, and after-sales views will be connected in the upcoming slice.'
      : '路由已安全接通，完整收银台、订单与售后视图将在后续工单替换接入。';

  // --- 倒计时 ---

  /// 倒计时前缀文案。
  String get countdownPayRemaining => isEnglish ? 'Time left ' : '剩余支付时间 ';

  /// 倒计时过期文案。
  String get countdownExpired => isEnglish ? 'Expired' : '已超时';

  // --- 动态收银台与原生双渠道支付 ---

  /// 收银台标题。
  String get cashierTitle => isEnglish ? 'Cashier' : '订单收银台';

  /// 应付金额标签。
  String get cashierAmountLabel => isEnglish ? 'Amount Payable' : '应付金额';

  /// 选择支付方式标题。
  String get cashierSelectChannelTitle =>
      isEnglish ? 'Payment Method' : '选择支付方式（实物商品）';

  /// 立即支付按钮文案。
  String get cashierPayNow => isEnglish ? 'Pay Now' : '立即支付';

  /// 刷新支付状态按钮文案。
  String get cashierRefreshStatus =>
      isEnglish ? 'Refresh Payment Status' : '刷新支付状态';

  /// 微信支付渠道副标题。
  String get payWechatDesc =>
      isEnglish ? 'Pay securely with WeChat App' : '拉起微信客户端完成实物订单付款';

  /// 支付宝渠道副标题。
  String get payAlipayDesc =>
      isEnglish ? 'Pay securely with Alipay App' : '拉起支付宝客户端完成实物订单付款';

  /// 模拟沙箱支付副标题。
  String get payMockDesc =>
      isEnglish ? 'Non-production sandbox verification' : '非生产环境受控模拟回调确认';

  /// 支付成功标题。
  String get cashierPaidTitle => isEnglish ? 'Payment Successful' : '支付成功';

  /// 支付成功说明。
  String get cashierPaidSubtitle => isEnglish
      ? 'Your order has been paid and is awaiting shipment.'
      : '订单已付款成功，门店将尽快为您安排发货';

  /// 订单已关闭标题。
  String get cashierClosedTitle => isEnglish ? 'Order Closed' : '订单已关闭';

  /// 查看订单详情按钮。
  String get cashierViewOrder => isEnglish ? 'View Order' : '查看订单详情';

  /// 返回首页按钮。
  String get cashierBackHome => isEnglish ? 'Back to Home' : '返回首页';

  /// 微信未安装提示。
  String get payWechatNotInstalled =>
      isEnglish ? 'WeChat app is not installed on this device.' : '未检测到微信客户端';

  /// 微信未配置提示。
  String get payWechatMissingConfig => isEnglish
      ? 'WeChat Pay is not configured for this build.'
      : '当前构建未配置微信开放平台支付参数';

  /// 支付宝未安装提示。
  String get payAlipayNotInstalled =>
      isEnglish ? 'Alipay app is not installed on this device.' : '未检测到支付宝客户端';

  /// 支付宝未配置提示。
  String get payAlipayMissingConfig =>
      isEnglish ? 'Alipay parameters are unavailable.' : '支付宝调起参数缺失，请稍后重试';

  /// 订单已超时关闭错码提示（`128025`）。
  String get errOrderExpired => isEnglish
      ? 'This order has expired and been closed.'
      : '订单已超时关闭，正在刷新最新状态';

  /// 支付服务未启用提示（`128027`）。
  String get errPayServiceUnavailable =>
      isEnglish ? 'Payment service is currently unavailable.' : '当前门店支付服务未启用';

  /// 模拟支付被禁用提示（`128029`）。
  String get errMockPayDisabled =>
      isEnglish ? 'Sandbox mock payment is disabled.' : '当前环境未启用模拟支付';

  /// 订单已支付提示（`126008`）。
  String get errOrderAlreadyPaid => isEnglish
      ? 'This order is already paid. Refreshing status.'
      : '订单已完成支付，正在刷新状态';

  /// 支付状态不允许提示（`126010`）。
  String get errOrderStateNotAllowed => isEnglish
      ? 'Order state no longer allows payment. Refreshing.'
      : '当前订单状态不允许支付，正在刷新';

  /// 支付并发锁繁忙提示（`126011`）。
  String get errPayLockBusy => isEnglish
      ? 'Payment is being processed. Please retry shortly.'
      : '支付请求处理中，请稍后重试';

  /// 支付网关异常提示（`126014`）。
  String get errPayGatewayFailed => isEnglish
      ? 'Payment gateway request failed. Please retry.'
      : '支付渠道请求失败，请重试或切换渠道';

  // --- 订单列表与详情 ---

  /// 订单列表标题。
  String get orderListTitle => isEnglish ? 'My Orders' : '我的订单';

  /// 订单详情标题。
  String get orderDetailTitle => isEnglish ? 'Order Details' : '订单详情';

  /// 全部状态 Tab。
  String get orderTabAll => isEnglish ? 'All' : '全部';

  /// 待付款状态文案。
  String get orderStatusPendingPay => isEnglish ? 'To Pay' : '待付款';

  /// 待发货状态文案。
  String get orderStatusPendingShip => isEnglish ? 'To Ship' : '待发货';

  /// 待收货状态文案。
  String get orderStatusShipped => isEnglish ? 'To Receive' : '待收货';

  /// 已完成状态文案。
  String get orderStatusCompleted => isEnglish ? 'Completed' : '已完成';

  /// 已关闭状态文案。
  String get orderStatusClosed => isEnglish ? 'Closed' : '已关闭';

  /// 订单列表空状态。
  String get orderListEmpty => isEnglish ? 'No orders found.' : '暂无相关订单';

  /// 订单列表加载失败。
  String get orderListLoadFailed =>
      isEnglish ? 'Failed to load orders.' : '订单列表加载失败，请重试';

  /// 订单详情加载失败。
  String get orderDetailLoadFailed =>
      isEnglish ? 'Failed to load order details.' : '订单详情加载失败，请重试';

  /// 订单号标签。
  String get orderNoLabel => isEnglish ? 'Order No.' : '订单编号';

  /// 支付单号标签。
  String get payOrderNoLabel => isEnglish ? 'Payment No.' : '支付单号';

  /// 支付方式标签。
  String get payChannelLabel => isEnglish ? 'Payment Method' : '支付方式';

  /// 下单时间标签。
  String get orderCreateTimeLabel => isEnglish ? 'Placed At' : '下单时间';

  /// 付款时间标签。
  String get orderPayTimeLabel => isEnglish ? 'Paid At' : '付款时间';

  /// 发货时间标签。
  String get orderShipTimeLabel => isEnglish ? 'Shipped At' : '发货时间';

  /// 收货时间标签。
  String get orderReceiveTimeLabel => isEnglish ? 'Received At' : '收货时间';

  /// 关单时间标签。
  String get orderCloseTimeLabel => isEnglish ? 'Closed At' : '关闭时间';

  /// 关单原因标签。
  String get orderCloseReasonLabel => isEnglish ? 'Close Reason' : '关闭原因';

  /// 物流信息标题。
  String get orderLogisticsTitle => isEnglish ? 'Shipping Info' : '物流信息';

  /// 复制物流单号按钮。
  String get orderCopyShipNo => isEnglish ? 'Copy' : '复制单号';

  /// 物流单号已复制提示。
  String get orderShipNoCopied =>
      isEnglish ? 'Tracking number copied.' : '物流单号已复制';

  /// 收货信息标题。
  String get orderReceiverTitle => isEnglish ? 'Shipping Address' : '收货信息';

  /// 订单信息标题。
  String get orderMetaTitle => isEnglish ? 'Order Info' : '订单信息';

  /// 售后摘要标题。
  String get orderAfterSaleSummaryTitle => isEnglish ? 'After-Sales' : '售后信息';

  /// 去支付按钮。
  String get orderPayAction => isEnglish ? 'Pay Now' : '去支付';

  /// 取消订单按钮。
  String get orderCancelAction => isEnglish ? 'Cancel Order' : '取消订单';

  /// 取消订单确认标题。
  String get orderCancelConfirmTitle => isEnglish ? 'Cancel Order' : '确认取消订单';

  /// 取消订单确认正文。
  String get orderCancelConfirmBody => isEnglish
      ? 'Cancel this unpaid order and release reserved stock?'
      : '取消后订单将关闭并释放锁定库存，是否继续？';

  /// 取消订单成功提示。
  String get orderCancelSuccess => isEnglish ? 'Order cancelled' : '订单已取消';

  /// 确认收货按钮。
  String get orderConfirmReceiveAction =>
      isEnglish ? 'Confirm Receipt' : '确认收货';

  /// 确认收货弹窗标题。
  String get orderConfirmReceiveTitle =>
      isEnglish ? 'Confirm Receipt' : '确认已收到货品';

  /// 确认收货弹窗正文。
  String get orderConfirmReceiveBody => isEnglish
      ? 'Confirm that you have received all items in good condition?'
      : '请确认您已收到完整商品后再确认收货，是否继续？';

  /// 确认收货成功提示。
  String get orderConfirmReceiveSuccess =>
      isEnglish ? 'Order completed' : '已确认收货';

  /// 进行中售后禁确认收货提示。
  String get orderReceiveBlockedByAfterSale => isEnglish
      ? 'Receipt confirmation is paused during an active after-sales request.'
      : '当前订单有处理中的售后申请，暂不可确认收货';

  /// 申请售后按钮。
  String get orderApplyAfterSale => isEnglish ? 'Request After-Sales' : '申请售后';

  /// 查看售后进度按钮。
  String get orderViewAfterSale => isEnglish ? 'View After-Sales' : '查看售后进度';

  /// 订单售后详情过渡标题。
  String get afterSaleApplyHandoffTitle =>
      isEnglish ? 'Apply After-Sales' : '申请整单售后';

  /// 售后详情过渡标题。
  String get afterSaleDetailHandoffTitle =>
      isEnglish ? 'After-Sales Details' : '售后详情';

  /// 返回订单列表按钮。
  String orderCountSuffix(int count) =>
      isEnglish ? '$count item(s)' : '共 $count 件';

  // --- 整单售后 3 页 ---

  /// 售后列表页标题。
  String get afterSaleListTitle => isEnglish ? 'After-Sales' : '售后记录';

  /// 售后申请页标题。
  String get afterSaleApplyTitle => isEnglish ? 'Apply After-Sales' : '申请整单售后';

  /// 售后详情页标题。
  String get afterSaleDetailTitle => isEnglish ? 'After-Sales Details' : '售后详情';

  /// 售后类型：仅退款。
  String get afterSaleTypeRefundOnly => isEnglish ? 'Refund Only' : '仅退款';

  /// 售后类型：退货退款。
  String get afterSaleTypeReturnRefund =>
      isEnglish ? 'Return & Refund' : '退货退款';

  /// 售后状态：待审核。
  String get afterSaleStatusApplied => isEnglish ? 'Pending' : '待审核';

  /// 售后状态：待退货（已通过）。
  String get afterSaleStatusApproved => isEnglish ? 'To Return' : '待退货';

  /// 售后状态：退款中。
  String get afterSaleStatusRefunding => isEnglish ? 'Refunding' : '退款中';

  /// 售后状态：已退款。
  String get afterSaleStatusRefunded => isEnglish ? 'Refunded' : '已退款';

  /// 售后状态：已驳回。
  String get afterSaleStatusRejected => isEnglish ? 'Rejected' : '已驳回';

  /// 售后状态：已撤销。
  String get afterSaleStatusCanceled => isEnglish ? 'Canceled' : '已撤销';

  /// 售后列表为空提示。
  String get afterSaleListEmpty =>
      isEnglish ? 'No after-sales records yet.' : '暂无售后记录';

  /// 售后列表加载失败提示。
  String get afterSaleListLoadFailed =>
      isEnglish ? 'Failed to load after-sales list.' : '售后列表加载失败，请重试';

  /// 售后详情加载失败提示。
  String get afterSaleDetailLoadFailed =>
      isEnglish ? 'Failed to load after-sales details.' : '售后详情加载失败，请重试';

  /// 售后类型锁定说明。
  String get afterSaleTypeLockedHint => isEnglish
      ? 'Automatically locked based on order status (whole-order after-sales).'
      : '系统已按当前订单主状态自动锁定整单售后类型';

  /// 当前订单不支持发起售后提示。
  String get afterSaleOrderNotEligible => isEnglish
      ? 'This order status does not support after-sales requests.'
      : '当前订单状态暂不支持发起整单售后';

  /// 退款金额标签。
  String get afterSaleRefundAmountLabel =>
      isEnglish ? 'Refund Amount' : '申请退款金额';

  /// 申请原因标签。
  String get afterSaleReasonLabel => isEnglish ? 'Reason' : '申请原因';

  /// 申请原因占位。
  String get afterSaleReasonHint =>
      isEnglish ? 'Select or enter a reason' : '请选择快捷原因或填写具体原因';

  /// 申请原因必填提示。
  String get afterSaleReasonRequired =>
      isEnglish ? 'Please enter or select a reason.' : '请填写或选择申请原因';

  /// 补充说明标签。
  String get afterSaleDescLabel => isEnglish ? 'Description' : '补充说明（选填）';

  /// 补充说明占位。
  String get afterSaleDescHint => isEnglish
      ? 'Add details to help review (up to 500 chars)'
      : '请补充问题描述，最多 500 字';

  /// 仅退款快捷原因选项。
  List<String> get refundOnlyQuickReasons => isEnglish
      ? const <String>[
          'Ordered by mistake',
          'Long wait before dispatch',
          'Changed my mind',
        ]
      : const <String>['拍错/多拍', '未按约定时间发货', '不想要了'];

  /// 退货退款快捷原因选项。
  List<String> get returnRefundQuickReasons => isEnglish
      ? const <String>[
          'Product damaged or defective',
          'Wrong item received',
          'Does not match description',
        ]
      : const <String>['商品破损/质量问题', '发错货/漏发配件', '与商品描述不符'];

  /// 凭证上传区块标题。
  String get afterSaleEvidenceTitle =>
      isEnglish ? 'Evidence Photos (up to 6)' : '上传凭证（最多 6 张，单张 ≤ 5MB）';

  /// 从相册选择按钮。
  String get afterSalePickGallery => isEnglish ? 'Album' : '从相册选择';

  /// 拍照上传按钮。
  String get afterSalePickCamera => isEnglish ? 'Camera' : '拍照上传';

  /// 拍照前相机用途说明弹窗标题。
  String get afterSaleCameraRationaleTitle =>
      isEnglish ? 'Camera Access' : '相机权限用途说明';

  /// 拍照前相机用途说明弹窗正文。
  String get afterSaleCameraRationaleBody => isEnglish
      ? 'Camera access is used only to capture after-sales evidence photos.'
      : '拍摄售后凭证仅用于提交问题照片核验，不会用于其他用途。';

  /// 前往系统设置按钮。
  String get afterSaleOpenSettings => isEnglish ? 'Open Settings' : '去设置';

  /// 凭证上传成功提示。
  String get afterSaleEvidenceUploaded =>
      isEnglish ? 'Photo uploaded' : '凭证上传成功';

  /// 凭证上传失败提示。
  String get afterSaleEvidenceUploadFailed =>
      isEnglish ? 'Failed to upload photo.' : '凭证上传失败，请重试';

  /// 已达 6 张上限提示。
  String get afterSaleEvidenceLimitReached =>
      isEnglish ? 'Up to 6 photos can be uploaded.' : '最多上传 6 张凭证图片';

  /// 提交售后申请按钮。
  String get afterSaleSubmitAction => isEnglish ? 'Submit Request' : '提交售后申请';

  /// 审核备注标签。
  String get afterSaleAuditRemarkLabel => isEnglish ? 'Review Note' : '审核备注';

  /// 退款失败原因标签。
  String get afterSaleRefundFailLabel =>
      isEnglish ? 'Refund Failed Reason' : '退款失败原因';

  /// 退货指引标题。
  String get afterSaleReturnInstructionsLabel =>
      isEnglish ? 'Return Instructions' : '退货须知';

  /// 凭证预览标题。
  String get afterSaleEvidencePreviewTitle =>
      isEnglish ? 'Evidence Photos' : '凭证图片（点击放大查看）';

  /// 退货物流表单标题。
  String get afterSaleReturnLogisticsTitle =>
      isEnglish ? 'Return Logistics' : '退货物流';

  /// 退货物流公司标签。
  String get afterSaleReturnCompanyLabel =>
      isEnglish ? 'Courier Company' : '快递公司';

  /// 退货物流单号标签。
  String get afterSaleReturnNoLabel => isEnglish ? 'Tracking No.' : '物流单号';

  /// 物流信息必填提示。
  String get afterSaleLogisticsRequired => isEnglish
      ? 'Please enter both courier and tracking number.'
      : '请填写完整的快递公司与运单号';

  /// 提交/更新退货物流按钮。
  String get afterSaleSubmitLogisticsAction =>
      isEnglish ? 'Save Tracking Info' : '提交退货物流';

  /// 物流提交成功提示。
  String get afterSaleLogisticsSaved =>
      isEnglish ? 'Return tracking updated.' : '退货物流已更新';

  /// 售后单号标签。
  String get afterSaleNoLabel => isEnglish ? 'After-Sales No.' : '售后单号';

  /// 支付退款单号标签。
  String get afterSalePayRefundNoLabel => isEnglish ? 'Refund Ref.' : '支付退款单号';

  /// 申请时间标签。
  String get afterSaleCreateTimeLabel => isEnglish ? 'Applied At' : '申请时间';

  /// 审核时间标签。
  String get afterSaleAuditTimeLabel => isEnglish ? 'Reviewed At' : '审核时间';

  /// 退款时间标签。
  String get afterSaleRefundTimeLabel => isEnglish ? 'Refunded At' : '退款时间';

  /// 撤销申请按钮。
  String get afterSaleCancelAction => isEnglish ? 'Cancel Request' : '撤销申请';

  /// 撤销确认标题。
  String get afterSaleCancelConfirmTitle =>
      isEnglish ? 'Cancel After-Sales' : '确认撤销申请';

  /// 撤销确认正文。
  String get afterSaleCancelConfirmBody => isEnglish
      ? 'Cancel this after-sales request and restore the order status?'
      : '撤销后将恢复原订单状态，是否继续？';

  /// 撤销成功提示。
  String get afterSaleCancelSuccess =>
      isEnglish ? 'After-sales request canceled.' : '已撤销售后申请';

  /// 在途售后冲突错码（`128026`）。
  String get errOrderHasActiveAfterSale => isEnglish
      ? 'This order already has an active after-sales request.'
      : '当前订单存在处理中的售后申请';

  /// 重复售后错码（`128031`）。
  String get errAfterSaleDuplicate =>
      isEnglish ? 'Duplicate after-sales request.' : '请勿重复提交售后申请';

  /// 超售后窗口错码（`128032`）。
  String get errAfterSaleWindowExpired => isEnglish
      ? 'This order has passed the after-sales window.'
      : '当前订单已超过售后申请有效期';

  /// 售后状态不允许错码（`128033`）。
  String get errAfterSaleStateNotAllowed => isEnglish
      ? 'This action is not allowed in the current state.'
      : '当前售后状态不允许此操作';

  /// 售后凭证不合法错码（`128034`）。
  String get errAfterSaleEvidenceInvalid => isEnglish
      ? 'Invalid evidence photo or count exceeds 6.'
      : '售后凭证不合法或超过张数上限（6 张）';
}
