/// 整单售后业务不变量、凭证对象键严格清洗与状态操作门控纯函数工具。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../../../core/platform/image_picker_facade.dart';
import '../data/mall_after_sale_models.dart';
import '../data/mall_trade_models.dart';

/// 退货物流常用快递快捷标签列表。
const List<String> commonReturnExpressCompanies = <String>[
  '顺丰速运',
  '中通快递',
  '圆通速递',
  '韵达快递',
  '申通快递',
  '京东物流',
];

/// 依据关联订单主状态锁定整单售后类型（不支持售后的状态返回 `null`）。
///
/// - 待发货（`PENDING_SHIP`）强制锁定仅退款（`REFUND_ONLY`）；
/// - 已发货（`SHIPPED`）或窗口期内已完成（`COMPLETED`）强制锁定退货退款（`RETURN_REFUND`）。
MallAfterSaleType? resolveLockedAfterSaleType(MallOrderStatus orderStatus) {
  return switch (orderStatus) {
    MallOrderStatus.pendingShip => MallAfterSaleType.refundOnly,
    MallOrderStatus.shipped ||
    MallOrderStatus.completed => MallAfterSaleType.returnRefund,
    MallOrderStatus.pendingPay || MallOrderStatus.closed => null,
  };
}

/// 严格清洗待提交的私有凭证对象键列表。
///
/// 拦截并剔除空白、任意绝对 URL / Scheme（如 `http://`、`https://`、`//`、`file://`、
/// `content://`、`data:`）、含查询签名/锚点（`?`/`#`）及 `..` 路径穿越值，
/// 保序去重后截断至 [maxEvidenceCount]（6 张）。
List<String> sanitizeEvidenceKeys(Iterable<String> rawKeys) {
  final result = <String>[];
  final seen = <String>{};

  for (final raw in rawKeys) {
    if (result.length >= maxEvidenceCount) {
      break;
    }
    final value = raw.trim();
    if (value.isEmpty) {
      continue;
    }
    final lower = value.toLowerCase();
    final hasScheme =
        lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('//') ||
        lower.startsWith('file://') ||
        lower.startsWith('content://') ||
        lower.startsWith('data:');
    if (hasScheme ||
        value.contains('?') ||
        value.contains('#') ||
        value.contains('..') ||
        value.contains('://')) {
      continue;
    }
    if (seen.add(value)) {
      result.add(value);
    }
  }

  return result;
}

/// 是否允许回填或更新退货物流（仅 `RETURN_REFUND && APPROVED` 态允许）。
bool canSubmitReturnLogistics(MallAfterSale afterSale) {
  return afterSale.afterSaleType == MallAfterSaleType.returnRefund &&
      afterSale.status == MallAfterSaleStatus.approved;
}

/// 是否允许买家撤销售后申请（`APPLIED` 或 `RETURN_REFUND && APPROVED` 态允许）。
bool canCancelAfterSale(MallAfterSale afterSale) {
  if (afterSale.status == MallAfterSaleStatus.applied) {
    return true;
  }
  return afterSale.afterSaleType == MallAfterSaleType.returnRefund &&
      afterSale.status == MallAfterSaleStatus.approved;
}
