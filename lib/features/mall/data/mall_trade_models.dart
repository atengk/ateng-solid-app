/// C 端商城购物车、收货地址与订单结算强类型模型（对齐后端 `/app/mall/**` 契约）。
///
/// 契约约束：
/// - 所有雪花主外键 ID 一律以 `String` 接收，杜绝大整数精度丢失；
/// - 所有金额字段均以十进制字符串保存，渲染统一经 [MoneyFormat.formatYuanString] 处理；
/// - 布尔标志兼容服务端 `0|1` 与布尔字面量，列表字段统一防御性兜底空集合。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../../../core/utils/money_format.dart';

/// 订单结算来源枚举。
enum MallOrderSource {
  /// 购物车勾选有效商品结算。
  cart('CART'),

  /// 商品详情页直购结算（不影响购物车已有商品）。
  directBuy('DIRECT_BUY');

  const MallOrderSource(this.apiValue);

  /// 传给后端的枚举值。
  final String apiValue;

  /// 解析服务端结算来源字段。
  static MallOrderSource fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return normalized == 'DIRECT_BUY'
        ? MallOrderSource.directBuy
        : MallOrderSource.cart;
  }
}

/// 订单主状态枚举。
enum MallOrderStatus {
  /// 待付款。
  pendingPay('PENDING_PAY'),

  /// 待发货。
  pendingShip('PENDING_SHIP'),

  /// 已发货（待收货）。
  shipped('SHIPPED'),

  /// 已完成。
  completed('COMPLETED'),

  /// 已关闭。
  closed('CLOSED');

  const MallOrderStatus(this.apiValue);

  /// 后端状态值。
  final String apiValue;

  /// 解析服务端订单主状态。
  static MallOrderStatus fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'PENDING_SHIP' => MallOrderStatus.pendingShip,
      'SHIPPED' => MallOrderStatus.shipped,
      'COMPLETED' => MallOrderStatus.completed,
      'CLOSED' => MallOrderStatus.closed,
      _ => MallOrderStatus.pendingPay,
    };
  }
}

/// 订单售后摘要状态枚举。
enum MallOrderAfterSaleStatus {
  /// 无售后。
  none('NONE'),

  /// 售后进行中。
  inProgress('IN_PROGRESS'),

  /// 已退款完成。
  refunded('REFUNDED');

  const MallOrderAfterSaleStatus(this.apiValue);

  /// 后端枚举值。
  final String apiValue;

  /// 解析服务端订单售后状态。
  static MallOrderAfterSaleStatus fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'IN_PROGRESS' => MallOrderAfterSaleStatus.inProgress,
      'REFUNDED' => MallOrderAfterSaleStatus.refunded,
      _ => MallOrderAfterSaleStatus.none,
    };
  }
}

/// 购物车单行明细模型。
final class MallCartItem {
  /// 构造购物车明细。
  const MallCartItem({
    required this.id,
    required this.spuId,
    required this.skuId,
    required this.spuName,
    this.specLabel = '',
    this.imageUrl = '',
    required this.price,
    this.marketPrice,
    this.stock = 0,
    required this.qty,
    required this.selected,
    required this.subtotal,
    this.invalid = false,
    this.invalidReason = '',
  });

  /// 从 JSON 映射解析。
  factory MallCartItem.fromJson(Map<String, Object?> json) {
    final rawMarket = json['marketPrice'];
    return MallCartItem(
      id: _asId(json['id']),
      spuId: _asId(json['spuId']),
      skuId: _asId(json['skuId']),
      spuName: _asString(json['spuName']),
      specLabel: _asString(json['specLabel']),
      imageUrl: _asString(json['imageUrl']),
      price: _asAmount(json['price']),
      marketPrice: rawMarket == null ? null : _asAmount(rawMarket),
      stock: _asInt(json['stock']),
      qty: _asInt(json['qty']),
      selected: _asBoolFromFlag(json['selected']),
      subtotal: _asAmount(json['subtotal']),
      invalid: _asBool(json['invalid']),
      invalidReason: _asString(json['invalidReason']),
    );
  }

  /// 购物车行主键 ID。
  final String id;

  /// 商品 SPU ID。
  final String spuId;

  /// 商品 SKU ID。
  final String skuId;

  /// 商品名称。
  final String spuName;

  /// 规格可读标签。
  final String specLabel;

  /// 商品缩略图地址。
  final String imageUrl;

  /// 当前单价（十进制元字符串）。
  final String price;

  /// 可选划线市场价（十进制元字符串）。
  final String? marketPrice;

  /// 实时可售库存。
  final int stock;

  /// 当前加购数量。
  final int qty;

  /// 是否已勾选参与结算（后端 `0|1`）。
  final bool selected;

  /// 当前行小计（十进制元字符串）。
  final String subtotal;

  /// 是否已失效（下架/停用/无库存/删除）。
  final bool invalid;

  /// 失效原因文案。
  final String invalidReason;
}

/// 购物车聚合视图模型。
final class MallCart {
  /// 构造购物车视图。
  const MallCart({
    this.items = const <MallCartItem>[],
    this.selectedAmount = '0.00',
    this.selectedQty = 0,
    this.totalQty = 0,
    this.allSelected = false,
  });

  /// 从服务端 JSON 映射反序列化。
  factory MallCart.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallCart(
      items: <MallCartItem>[
        for (final item in _asList(map['items']))
          if (item is Map) MallCartItem.fromJson(_asMap(item)),
      ],
      selectedAmount: _asAmount(map['selectedAmount']),
      selectedQty: _asInt(map['selectedQty']),
      totalQty: _asInt(map['totalQty']),
      allSelected: _asBool(map['allSelected']),
    );
  }

  /// 全部购物车明细。
  final List<MallCartItem> items;

  /// 已勾选有效商品总额（十进制元字符串）。
  final String selectedAmount;

  /// 已勾选有效商品件数。
  final int selectedQty;

  /// 有效商品总件数（用于底栏购物车角标）。
  final int totalQty;

  /// 是否已全选全部有效商品。
  final bool allSelected;

  /// 有效商品分组。
  List<MallCartItem> get validItems =>
      items.where((item) => !item.invalid).toList(growable: false);

  /// 失效商品分组。
  List<MallCartItem> get invalidItems =>
      items.where((item) => item.invalid).toList(growable: false);

  /// 空购物车兜底常量。
  static const MallCart empty = MallCart();
}

/// 收货地址视图模型（本人维护接口返回明文手机号）。
final class MallAddress {
  /// 构造收货地址。
  const MallAddress({
    required this.id,
    required this.receiverName,
    required this.receiverPhone,
    required this.provinceName,
    this.provinceCode = '',
    required this.cityName,
    this.cityCode = '',
    required this.districtName,
    this.districtCode = '',
    required this.detailAddress,
    this.isDefault = false,
  });

  /// 从 JSON 映射解析。
  factory MallAddress.fromJson(Map<String, Object?> json) {
    return MallAddress(
      id: _asId(json['id']),
      receiverName: _asString(json['receiverName']),
      receiverPhone: _asString(json['receiverPhone']),
      provinceName: _asString(json['provinceName']),
      provinceCode: _asString(json['provinceCode']),
      cityName: _asString(json['cityName']),
      cityCode: _asString(json['cityCode']),
      districtName: _asString(json['districtName']),
      districtCode: _asString(json['districtCode']),
      detailAddress: _asString(json['detailAddress']),
      isDefault: _asBoolFromFlag(json['isDefault']),
    );
  }

  /// 地址主键 ID。
  final String id;

  /// 收货人姓名。
  final String receiverName;

  /// 收货手机号（明文）。
  final String receiverPhone;

  /// 省份名称。
  final String provinceName;

  /// 省份 GB/T 2260 编码。
  final String provinceCode;

  /// 城市名称。
  final String cityName;

  /// 城市 GB/T 2260 编码。
  final String cityCode;

  /// 区县名称。
  final String districtName;

  /// 区县 GB/T 2260 编码。
  final String districtCode;

  /// 详细门牌地址。
  final String detailAddress;

  /// 是否为默认地址（后端 `0|1`）。
  final bool isDefault;

  /// 拼接省市区展示文本（直辖市省市同名时自动去重）。
  String get fullRegionText => formatDeduplicatedRegion(
    province: provinceName,
    city: cityName,
    district: districtName,
  );

  /// 拼接完整省市区 + 详细地址展示文本。
  String get fullAddressText => <String>[
    fullRegionText,
    detailAddress,
  ].where((part) => part.trim().isNotEmpty).join(' ');
}

/// 拼接省市区展示文本并对直辖市省市重复前缀自动去重（如 `北京市 + 北京市 + 朝阳区 -> 北京市 朝阳区`）。
String formatDeduplicatedRegion({
  required String province,
  required String city,
  required String district,
}) {
  final parts = <String>[];
  for (final raw in <String>[province, city, district]) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      continue;
    }
    if (parts.isNotEmpty && parts.last == trimmed) {
      continue;
    }
    parts.add(trimmed);
  }
  return parts.join(' ');
}

/// 规整订单快照中的收货省市区文本，消除直辖市重复前缀（如 `北京市北京市朝阳区 -> 北京市朝阳区`）。
String formatOrderRegionText(String rawRegion) {
  var result = rawRegion.trim();
  if (result.isEmpty) {
    return '';
  }
  const municipalities = <String>['北京市', '上海市', '天津市', '重庆市'];
  for (final name in municipalities) {
    if (result.startsWith('$name$name')) {
      result = result.substring(name.length);
      break;
    }
    if (result.startsWith('$name $name')) {
      result = result.substring(name.length + 1);
      break;
    }
  }
  return result;
}

/// 收货地址新增/编辑请求载荷。
final class MallAddressSaveRequest {
  /// 构造地址保存请求。
  const MallAddressSaveRequest({
    required this.receiverName,
    required this.receiverPhone,
    required this.provinceName,
    this.provinceCode = '',
    required this.cityName,
    this.cityCode = '',
    required this.districtName,
    this.districtCode = '',
    required this.detailAddress,
    this.isDefault = false,
  });

  /// 收货人姓名。
  final String receiverName;

  /// 收货手机号。
  final String receiverPhone;

  /// 省份名称。
  final String provinceName;

  /// 省份编码。
  final String provinceCode;

  /// 城市名称。
  final String cityName;

  /// 城市编码。
  final String cityCode;

  /// 区县名称。
  final String districtName;

  /// 区县编码。
  final String districtCode;

  /// 详细门牌地址。
  final String detailAddress;

  /// 是否设为默认地址。
  final bool isDefault;

  /// 转换为后端 JSON 请求体（`isDefault` 固定序列化为 `0` 或 `1`）。
  Map<String, Object?> toJson() => <String, Object?>{
    'receiverName': receiverName.trim(),
    'receiverPhone': receiverPhone.trim(),
    'provinceName': provinceName.trim(),
    if (provinceCode.trim().isNotEmpty) 'provinceCode': provinceCode.trim(),
    'cityName': cityName.trim(),
    if (cityCode.trim().isNotEmpty) 'cityCode': cityCode.trim(),
    'districtName': districtName.trim(),
    if (districtCode.trim().isNotEmpty) 'districtCode': districtCode.trim(),
    'detailAddress': detailAddress.trim(),
    'isDefault': isDefault ? 1 : 0,
  };
}

/// 订单与结算预览共用商品行快照模型。
final class MallOrderItem {
  /// 构造订单商品快照。
  const MallOrderItem({
    required this.id,
    required this.spuId,
    required this.skuId,
    required this.spuName,
    this.specLabel = '',
    this.imageKey = '',
    this.imageUrl = '',
    required this.unitPrice,
    required this.qty,
    required this.subtotal,
  });

  /// 从 JSON 映射解析。
  factory MallOrderItem.fromJson(Map<String, Object?> json) {
    return MallOrderItem(
      id: _asId(json['id']),
      spuId: _asId(json['spuId']),
      skuId: _asId(json['skuId']),
      spuName: _asString(json['spuName']),
      specLabel: _asString(json['specLabel']),
      imageKey: _asString(json['imageKey']),
      imageUrl: _asString(json['imageUrl']),
      unitPrice: _asAmount(json['unitPrice']),
      qty: _asInt(json['qty']),
      subtotal: _asAmount(json['subtotal']),
    );
  }

  /// 明细主键 ID。
  final String id;

  /// 商品 SPU ID。
  final String spuId;

  /// 商品 SKU ID。
  final String skuId;

  /// 下单时商品名称快照。
  final String spuName;

  /// 规格可读标签快照。
  final String specLabel;

  /// 对象存储键。
  final String imageKey;

  /// 商品图片 URL。
  final String imageUrl;

  /// 成交单价（十进制元字符串）。
  final String unitPrice;

  /// 购买件数。
  final int qty;

  /// 行小计（十进制元字符串）。
  final String subtotal;
}

/// 订单详情内嵌最新售后摘要模型。
final class MallOrderAfterSaleSummary {
  /// 构造售后摘要。
  const MallOrderAfterSaleSummary({
    required this.id,
    required this.afterSaleNo,
    required this.afterSaleType,
    required this.status,
    required this.refundAmount,
    required this.createTime,
  });

  /// 从 JSON 映射解析。
  factory MallOrderAfterSaleSummary.fromJson(Map<String, Object?> json) {
    return MallOrderAfterSaleSummary(
      id: _asId(json['id']),
      afterSaleNo: _asString(json['afterSaleNo']),
      afterSaleType: _asString(json['afterSaleType']),
      status: _asString(json['status']),
      refundAmount: _asAmount(json['refundAmount']),
      createTime: _asString(json['createTime']),
    );
  }

  /// 售后单主键 ID。
  final String id;

  /// 售后单号。
  final String afterSaleNo;

  /// 售后类型（`REFUND_ONLY` / `RETURN_REFUND`）。
  final String afterSaleType;

  /// 售后状态编码。
  final String status;

  /// 申请退款金额（十进制元字符串）。
  final String refundAmount;

  /// 申请时间字符串。
  final String createTime;
}

/// 结算预览视图模型（含动态收银通道与模拟支付开关）。
final class MallOrderPreview {
  /// 构造结算预览结果。
  const MallOrderPreview({
    required this.source,
    this.items = const <MallOrderItem>[],
    required this.goodsAmount,
    required this.freightAmount,
    required this.payAmount,
    this.totalQty = 0,
    this.payAvailable = false,
    this.mockPayEnabled = false,
    this.availablePayChannels = const <String>[],
  });

  /// 从服务端 JSON 映射反序列化。
  factory MallOrderPreview.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallOrderPreview(
      source: MallOrderSource.fromRaw(map['source']),
      items: <MallOrderItem>[
        for (final item in _asList(map['items']))
          if (item is Map) MallOrderItem.fromJson(_asMap(item)),
      ],
      goodsAmount: _asAmount(map['goodsAmount']),
      freightAmount: _asAmount(map['freightAmount']),
      payAmount: _asAmount(map['payAmount']),
      totalQty: _asInt(map['totalQty']),
      payAvailable: _asBool(map['payAvailable']),
      mockPayEnabled: _asBool(map['mockPayEnabled']),
      availablePayChannels: _asStringList(map['availablePayChannels']),
    );
  }

  /// 结算来源。
  final MallOrderSource source;

  /// 预览商品快照列表。
  final List<MallOrderItem> items;

  /// 商品总额（十进制元字符串）。
  final String goodsAmount;

  /// 运费金额（十进制元字符串）。
  final String freightAmount;

  /// 应付总额（十进制元字符串）。
  final String payAmount;

  /// 总购买件数。
  final int totalQty;

  /// 当前门店是否存在可用在线支付能力。
  final bool payAvailable;

  /// 当前环境是否开启受控模拟支付。
  final bool mockPayEnabled;

  /// 服务端动态探测到的可用支付通道顺序列表。
  final List<String> availablePayChannels;
}

/// 提交订单请求载荷（零前端传价，支持防跳价与防重复提交令牌）。
final class MallOrderCreateRequest {
  /// 构造提交订单请求。
  const MallOrderCreateRequest({
    required this.source,
    this.skuId,
    this.qty,
    required this.addressId,
    this.expectedPayAmount,
    this.clientOrderToken,
    this.buyerRemark,
  });

  /// 结算来源（`CART` / `DIRECT_BUY`）。
  final MallOrderSource source;

  /// 直购模式 SKU ID。
  final String? skuId;

  /// 直购模式购买数量。
  final int? qty;

  /// 本人收货地址 ID。
  final String addressId;

  /// 预览期确认的预期应付总额（与服务端实算不符抛 `128023`）。
  final String? expectedPayAmount;

  /// 客户端下单防重令牌（重复提交抛 `128024`）。
  final String? clientOrderToken;

  /// 可选买家留言（上限 255 字符）。
  final String? buyerRemark;

  /// 转换为后端 JSON 请求体。
  Map<String, Object?> toJson() {
    final cleanSkuId = skuId?.trim() ?? '';
    final cleanExpected = expectedPayAmount?.trim() ?? '';
    final cleanToken = clientOrderToken?.trim() ?? '';
    final cleanRemark = buyerRemark?.trim() ?? '';
    return <String, Object?>{
      'source': source.apiValue,
      if (cleanSkuId.isNotEmpty) 'skuId': cleanSkuId,
      if (qty != null) 'qty': qty,
      'addressId': addressId.trim(),
      if (cleanExpected.isNotEmpty) 'expectedPayAmount': cleanExpected,
      if (cleanToken.isNotEmpty) 'clientOrderToken': cleanToken,
      if (cleanRemark.isNotEmpty) 'buyerRemark': cleanRemark,
    };
  }
}

/// C 端本人订单完整视图模型（供成单、收银台、订单列表与详情共用）。
final class MallOrder {
  /// 构造订单视图。
  const MallOrder({
    required this.id,
    required this.orderNo,
    required this.status,
    required this.afterSaleStatus,
    required this.goodsAmount,
    required this.freightAmount,
    required this.payAmount,
    required this.receiverName,
    required this.receiverPhone,
    required this.receiverRegion,
    required this.receiverAddress,
    this.buyerRemark = '',
    this.payOrderNo = '',
    this.payChannel = '',
    this.payTime = '',
    this.expireTime = '',
    this.shipCompany = '',
    this.shipNo = '',
    this.shipTime = '',
    this.receiveTime = '',
    this.closeTime = '',
    this.closeReason = '',
    this.createTime = '',
    this.payAvailable = false,
    this.mockPayEnabled = false,
    this.availablePayChannels = const <String>[],
    this.items = const <MallOrderItem>[],
    this.latestAfterSale,
  });

  /// 从服务端 JSON 映射反序列化。
  factory MallOrder.fromJson(Object? raw) {
    final map = _asMap(raw);
    final rawAfterSale = map['latestAfterSale'];
    return MallOrder(
      id: _asId(map['id']),
      orderNo: _asString(map['orderNo']),
      status: MallOrderStatus.fromRaw(map['status']),
      afterSaleStatus: MallOrderAfterSaleStatus.fromRaw(map['afterSaleStatus']),
      goodsAmount: _asAmount(map['goodsAmount']),
      freightAmount: _asAmount(map['freightAmount']),
      payAmount: _asAmount(map['payAmount']),
      receiverName: _asString(map['receiverName']),
      receiverPhone: _asString(map['receiverPhone']),
      receiverRegion: _asString(map['receiverRegion']),
      receiverAddress: _asString(map['receiverAddress']),
      buyerRemark: _asString(map['buyerRemark']),
      payOrderNo: _asString(map['payOrderNo']),
      payChannel: _asString(map['payChannel']),
      payTime: _asString(map['payTime']),
      expireTime: _asString(map['expireTime']),
      shipCompany: _asString(map['shipCompany']),
      shipNo: _asString(map['shipNo']),
      shipTime: _asString(map['shipTime']),
      receiveTime: _asString(map['receiveTime']),
      closeTime: _asString(map['closeTime']),
      closeReason: _asString(map['closeReason']),
      createTime: _asString(map['createTime']),
      payAvailable: _asBool(map['payAvailable']),
      mockPayEnabled: _asBool(map['mockPayEnabled']),
      availablePayChannels: _asStringList(map['availablePayChannels']),
      items: <MallOrderItem>[
        for (final item in _asList(map['items']))
          if (item is Map) MallOrderItem.fromJson(_asMap(item)),
      ],
      latestAfterSale: rawAfterSale is Map
          ? MallOrderAfterSaleSummary.fromJson(_asMap(rawAfterSale))
          : null,
    );
  }

  /// 订单主键 ID。
  final String id;

  /// 商城业务订单号。
  final String orderNo;

  /// 订单主状态。
  final MallOrderStatus status;

  /// 售后汇总状态。
  final MallOrderAfterSaleStatus afterSaleStatus;

  /// 商品总额（十进制元字符串）。
  final String goodsAmount;

  /// 运费金额（十进制元字符串）。
  final String freightAmount;

  /// 应付/实付总额（十进制元字符串）。
  final String payAmount;

  /// 收货人姓名快照。
  final String receiverName;

  /// 收货手机号快照。
  final String receiverPhone;

  /// 省市区快照。
  final String receiverRegion;

  /// 详细门牌快照。
  final String receiverAddress;

  /// 买家留言。
  final String buyerRemark;

  /// 关联支付单号。
  final String payOrderNo;

  /// 支付渠道标识。
  final String payChannel;

  /// 支付完成时间。
  final String payTime;

  /// 待付款超时截止时间。
  final String expireTime;

  /// 物流公司名称。
  final String shipCompany;

  /// 物流运单号。
  final String shipNo;

  /// 发货时间。
  final String shipTime;

  /// 确认收货时间。
  final String receiveTime;

  /// 关单时间。
  final String closeTime;

  /// 关单原因。
  final String closeReason;

  /// 下单时间。
  final String createTime;

  /// 当前门店是否存在可用在线支付通道。
  final bool payAvailable;

  /// 当前环境是否启用受控模拟支付。
  final bool mockPayEnabled;

  /// 服务端动态返回的可用支付通道列表。
  final List<String> availablePayChannels;

  /// 商品明细快照列表。
  final List<MallOrderItem> items;

  /// 最新售后摘要（无售后时为 `null`）。
  final MallOrderAfterSaleSummary? latestAfterSale;
}

// --- 内部 JSON 防御性解析辅助 ---

Map<String, Object?> _asMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return const <String, Object?>{};
}

List<Object?> _asList(Object? raw) {
  if (raw is List<Object?>) {
    return raw;
  }
  if (raw is List) {
    return raw.cast<Object?>();
  }
  return const <Object?>[];
}

List<String> _asStringList(Object? raw) {
  return <String>[
    for (final item in _asList(raw))
      if (item != null && item.toString().trim().isNotEmpty)
        item.toString().trim(),
  ];
}

String _asString(Object? raw, [String fallback = '']) {
  if (raw == null) {
    return fallback;
  }
  return raw.toString().trim();
}

String _asId(Object? raw, [String fallback = '']) {
  if (raw == null) {
    return fallback;
  }
  final text = raw.toString().trim();
  return text.isEmpty ? fallback : text;
}

String _asAmount(Object? raw, [String fallback = '0.00']) {
  if (raw == null) {
    return fallback;
  }
  final text = raw.toString().trim();
  if (text.isEmpty) {
    return fallback;
  }
  return MoneyFormat.formatYuanString(text);
}

int _asInt(Object? raw, [int fallback = 0]) {
  if (raw == null) {
    return fallback;
  }
  if (raw is int) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt();
  }
  return int.tryParse(raw.toString().trim()) ?? fallback;
}

bool _asBool(Object? raw) {
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  final normalized = raw?.toString().trim().toLowerCase() ?? '';
  return normalized == 'true' || normalized == '1';
}

bool _asBoolFromFlag(Object? raw) {
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt() == 1;
  }
  final normalized = raw?.toString().trim().toLowerCase() ?? '';
  return normalized == '1' || normalized == 'true';
}
