/// C 端商城整单售后与私有凭证强类型模型（对齐 `/app/mall/after-sales/**` 契约）。
///
/// 契约约束：
/// - 所有雪花主外键 ID 一律以 `String` 接收；
/// - 退款金额经 [MoneyFormat.formatYuanString] 规范化，杜绝浮点误差；
/// - 提交申请前统一通过 [sanitizeEvidenceKeys] 清洗，仅保留相对对象键。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../../../core/utils/money_format.dart';
import '../utils/after_sale_rules.dart';
import 'mall_trade_models.dart';

/// 整单售后类型枚举。
enum MallAfterSaleType {
  /// 仅退款（待发货订单锁定）。
  refundOnly('REFUND_ONLY'),

  /// 退货退款（已发货或窗口期内已完成订单锁定）。
  returnRefund('RETURN_REFUND');

  const MallAfterSaleType(this.apiValue);

  /// 后端枚举字符串。
  final String apiValue;

  /// 解析服务端售后类型。
  static MallAfterSaleType fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return normalized == 'RETURN_REFUND'
        ? MallAfterSaleType.returnRefund
        : MallAfterSaleType.refundOnly;
  }
}

/// 整单售后状态枚举。
enum MallAfterSaleStatus {
  /// 待审核。
  applied('APPLIED'),

  /// 已通过（退货退款时为待退货）。
  approved('APPROVED'),

  /// 已驳回。
  rejected('REJECTED'),

  /// 退款中。
  refunding('REFUNDING'),

  /// 已退款。
  refunded('REFUNDED'),

  /// 已撤销。
  canceled('CANCELED');

  const MallAfterSaleStatus(this.apiValue);

  /// 后端枚举字符串。
  final String apiValue;

  /// 解析服务端售后状态。
  static MallAfterSaleStatus fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'APPROVED' => MallAfterSaleStatus.approved,
      'REJECTED' => MallAfterSaleStatus.rejected,
      'REFUNDING' => MallAfterSaleStatus.refunding,
      'REFUNDED' => MallAfterSaleStatus.refunded,
      'CANCELED' => MallAfterSaleStatus.canceled,
      _ => MallAfterSaleStatus.applied,
    };
  }
}

/// 私有凭证图片上传响应模型。
final class MallMediaUpload {
  /// 构造凭证上传响应。
  const MallMediaUpload({required this.objectKey, required this.url});

  /// 从服务端 JSON 映射反序列化。
  factory MallMediaUpload.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallMediaUpload(
      objectKey: _asString(map['objectKey']),
      url: _asString(map['url']),
    );
  }

  /// 私有对象存储相对键（提交售后申请时唯一允许传递的标识）。
  final String objectKey;

  /// 服务端实时签发的 2 小时 inline 预签名预览地址。
  final String url;
}

/// 提交整单售后申请请求载荷。
final class MallAfterSaleApplyRequest {
  /// 构造整单售后申请请求。
  const MallAfterSaleApplyRequest({
    required this.orderNo,
    required this.afterSaleType,
    required this.reason,
    this.description = '',
    this.evidenceKeys = const <String>[],
  });

  /// 关联商城订单号。
  final String orderNo;

  /// 售后类型（系统按订单主状态锁定）。
  final MallAfterSaleType afterSaleType;

  /// 申请原因。
  final String reason;

  /// 补充说明（最多 500 字）。
  final String description;

  /// 私有凭证相对对象键列表（序列化前强制清洗并截断至 6 张）。
  final List<String> evidenceKeys;

  /// 转换为后端 JSON 请求体（严格剔除任何预签名 URL 与非法路径）。
  Map<String, Object?> toJson() {
    final cleanKeys = sanitizeEvidenceKeys(evidenceKeys);
    final cleanDesc = description.trim();
    return <String, Object?>{
      'orderNo': orderNo.trim(),
      'afterSaleType': afterSaleType.apiValue,
      'reason': reason.trim(),
      if (cleanDesc.isNotEmpty) 'description': cleanDesc,
      if (cleanKeys.isNotEmpty) 'evidenceKeys': cleanKeys,
    };
  }
}

/// 回填或更新退货物流信息请求载荷。
final class MallAfterSaleReturnLogisticsRequest {
  /// 构造退货物流请求。
  const MallAfterSaleReturnLogisticsRequest({
    required this.returnCompany,
    required this.returnNo,
  });

  /// 退货物流公司名称（上限 64 字符）。
  final String returnCompany;

  /// 退货物流运单号（上限 64 字符）。
  final String returnNo;

  /// 转换为后端 JSON 请求体。
  Map<String, Object?> toJson() => <String, Object?>{
    'returnCompany': returnCompany.trim(),
    'returnNo': returnNo.trim(),
  };
}

/// C 端本人整单售后申请单完整视图模型（对齐后端 `MallAfterSaleVO` 22 个字段）。
final class MallAfterSale {
  /// 构造售后单视图模型。
  const MallAfterSale({
    required this.id,
    required this.afterSaleNo,
    required this.orderId,
    required this.orderNo,
    required this.afterSaleType,
    required this.status,
    required this.refundAmount,
    this.reason = '',
    this.description = '',
    this.evidenceKeys = const <String>[],
    this.evidenceUrls = const <String>[],
    this.returnInstructions = '',
    this.returnCompany = '',
    this.returnNo = '',
    this.auditRemark = '',
    this.auditTime = '',
    this.payRefundNo = '',
    this.refundFailReason = '',
    this.refundTime = '',
    this.createTime = '',
    this.updateTime = '',
    this.items = const <MallOrderItem>[],
  });

  /// 从服务端 JSON 映射反序列化。
  factory MallAfterSale.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallAfterSale(
      id: _asId(map['id']),
      afterSaleNo: _asString(map['afterSaleNo']),
      orderId: _asId(map['orderId']),
      orderNo: _asString(map['orderNo']),
      afterSaleType: MallAfterSaleType.fromRaw(map['afterSaleType']),
      status: MallAfterSaleStatus.fromRaw(map['status']),
      refundAmount: _asAmount(map['refundAmount']),
      reason: _asString(map['reason']),
      description: _asString(map['description']),
      evidenceKeys: _asStringList(map['evidenceKeys']),
      evidenceUrls: _asStringList(map['evidenceUrls']),
      returnInstructions: _asString(map['returnInstructions']),
      returnCompany: _asString(map['returnCompany']),
      returnNo: _asString(map['returnNo']),
      auditRemark: _asString(map['auditRemark']),
      auditTime: _asString(map['auditTime']),
      payRefundNo: _asString(map['payRefundNo']),
      refundFailReason: _asString(map['refundFailReason']),
      refundTime: _asString(map['refundTime']),
      createTime: _asString(map['createTime']),
      updateTime: _asString(map['updateTime']),
      items: <MallOrderItem>[
        for (final item in _asList(map['items']))
          if (item is Map) MallOrderItem.fromJson(_asMap(item)),
      ],
    );
  }

  /// 售后主键 ID。
  final String id;

  /// 售后业务单号。
  final String afterSaleNo;

  /// 关联订单主键 ID。
  final String orderId;

  /// 关联订单号。
  final String orderNo;

  /// 售后类型。
  final MallAfterSaleType afterSaleType;

  /// 售后状态。
  final MallAfterSaleStatus status;

  /// 退款金额（十进制元字符串）。
  final String refundAmount;

  /// 申请原因。
  final String reason;

  /// 补充说明。
  final String description;

  /// 私有凭证相对对象键列表。
  final List<String> evidenceKeys;

  /// 服务端签发的 2 小时 inline 预签名预览 URL 列表。
  final List<String> evidenceUrls;

  /// 退货指引说明。
  final String returnInstructions;

  /// 退货物流公司。
  final String returnCompany;

  /// 退货物流单号。
  final String returnNo;

  /// 审核备注。
  final String auditRemark;

  /// 审核时间。
  final String auditTime;

  /// 支付退款单号。
  final String payRefundNo;

  /// 退款失败原因。
  final String refundFailReason;

  /// 退款完成时间。
  final String refundTime;

  /// 申请时间。
  final String createTime;

  /// 最近更新时间。
  final String updateTime;

  /// 关联订单商品明细快照。
  final List<MallOrderItem> items;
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

List<String> _asStringList(Object? raw) => <String>[
  for (final item in _asList(raw))
    if (item != null && item.toString().trim().isNotEmpty)
      item.toString().trim(),
];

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
