/// 动态收银通道解析（双门控）与支付结果 `6 × 1.5s` 轮询编排纯函数工具。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../data/mall_pay_models.dart';
import '../data/mall_trade_models.dart';
import '../platform/mall_platform_providers.dart';

/// 订单支付后轮询收敛结果分类。
enum OrderPollOutcome {
  /// 已进入已支付履约状态（`PENDING_SHIP` / `SHIPPED` / `COMPLETED`）。
  paid,

  /// 订单已关闭（含超时惰性关单）。
  closed,

  /// 满轮询次数仍处于待付款态，提示确认中并保留手动刷新按钮。
  confirming,
}

/// 订单支付轮询执行结果。
final class OrderPollResult {
  /// 构造轮询结果。
  const OrderPollResult({
    required this.outcome,
    required this.order,
    required this.attempts,
  });

  /// 收敛分类。
  final OrderPollOutcome outcome;

  /// 最近一次查询到的服务端订单视图。
  final MallOrder order;

  /// 实际轮询查询次数。
  final int attempts;
}

/// 严格按服务端 `availablePayChannels` 顺序解析实物商品可用支付通道。
///
/// 双门控规则：
/// - 在线通道 `WECHAT_PAY` / `ALIPAY` 需满足 `order.payAvailable == true`；
/// - 模拟沙箱 `MOCK` 需同时满足 `order.mockPayEnabled == true` 且
///   `order.availablePayChannels` 包含 `'MOCK'` 或为空列表。
List<PayChannelType> resolveOrderPayChannels(MallOrder order) {
  if (order.status != MallOrderStatus.pendingPay) {
    return const <PayChannelType>[];
  }

  final channels = <PayChannelType>[];
  final seen = <PayChannelType>{};

  if (order.payAvailable) {
    for (final raw in order.availablePayChannels) {
      final parsed = PayChannelType.fromRaw(raw);
      if (parsed == PayChannelType.wechatPay ||
          parsed == PayChannelType.alipay) {
        if (seen.add(parsed!)) {
          channels.add(parsed);
        }
      }
    }
  }

  final allowMock =
      order.mockPayEnabled &&
      (order.availablePayChannels.contains('MOCK') ||
          order.availablePayChannels.isEmpty);
  if (allowMock && seen.add(PayChannelType.mock)) {
    channels.add(PayChannelType.mock);
  }

  return channels;
}

/// 支付调起返回成功/未知态后轮询订单详情（默认最多 `6 × 1.5s`）。
///
/// 一旦订单状态脱离 `PENDING_PAY` 立即停轮并返回最终结果，严禁仅凭前端 SDK 返码判成功。
Future<OrderPollResult> pollOrderUntilSettled({
  required Future<MallOrder> Function() fetchOrder,
  int maxAttempts = 6,
  Duration interval = const Duration(milliseconds: 1500),
  PayPollDelay? delay,
}) async {
  final wait = delay ?? Future<void>.delayed;
  final totalAttempts = maxAttempts < 1 ? 1 : maxAttempts;
  late MallOrder lastOrder;

  for (var attempt = 1; attempt <= totalAttempts; attempt++) {
    lastOrder = await fetchOrder();
    if (lastOrder.status != MallOrderStatus.pendingPay) {
      final outcome = lastOrder.status == MallOrderStatus.closed
          ? OrderPollOutcome.closed
          : OrderPollOutcome.paid;
      return OrderPollResult(
        outcome: outcome,
        order: lastOrder,
        attempts: attempt,
      );
    }
    if (attempt < totalAttempts) {
      await wait(interval);
    }
  }

  return OrderPollResult(
    outcome: OrderPollOutcome.confirming,
    order: lastOrder,
    attempts: totalAttempts,
  );
}
