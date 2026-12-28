/// C 端商城订单履约与支付受保护 API 客户端（6 项 `/app/mall/orders/**` 接口）。
///
/// 全部原生支付发起请求显式传递 `tradeScene = "APP"`，
/// 默认携带裸 `satoken-app` 请求头。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import 'mall_pay_models.dart';
import 'mall_public_models.dart';
import 'mall_trade_models.dart';

/// 订单分页、详情轮询、履约与支付 API 客户端。
final class MallOrderApi {
  /// 构造订单 API 客户端。
  const MallOrderApi(this._client);

  final ApiClient _client;

  /// 分页查询本人订单列表（`GET /app/mall/orders/page`）。
  Future<MallPageResult<MallOrder>> pageOrders({
    int current = 1,
    int size = 10,
    MallOrderStatus? status,
  }) {
    return _client.get<MallPageResult<MallOrder>>(
      '/app/mall/orders/page',
      queryParameters: <String, Object?>{
        'current': current,
        'size': size,
        if (status != null) 'status': status.apiValue,
      },
      parser: (data) => MallPageResult<MallOrder>.fromJson(
        data,
        itemParser: MallOrder.fromJson,
        fallbackCurrent: current,
        fallbackSize: size,
      ),
    );
  }

  /// 查询本人订单详情并作为支付轮询唯一真源端点（`GET /app/mall/orders/{orderNo}`）。
  Future<MallOrder> getOrderDetail(String orderNo) {
    final encoded = Uri.encodeComponent(orderNo.trim());
    return _client.get<MallOrder>(
      '/app/mall/orders/$encoded',
      parser: MallOrder.fromJson,
    );
  }

  /// 取消未支付订单（`POST /app/mall/orders/{orderNo}/cancel`）。
  Future<MallOrder> cancelOrder(String orderNo) {
    final encoded = Uri.encodeComponent(orderNo.trim());
    return _client.post<MallOrder>(
      '/app/mall/orders/$encoded/cancel',
      parser: MallOrder.fromJson,
    );
  }

  /// 买家确认收货（`POST /app/mall/orders/{orderNo}/confirm-receive`）。
  Future<MallOrder> confirmReceive(String orderNo) {
    final encoded = Uri.encodeComponent(orderNo.trim());
    return _client.post<MallOrder>(
      '/app/mall/orders/$encoded/confirm-receive',
      parser: MallOrder.fromJson,
    );
  }

  /// 发起或重拉订单支付（`POST /app/mall/orders/{orderNo}/pay`，默认显式传 `tradeScene: "APP"`）。
  Future<PayUnifiedOrderResult> initiatePay(
    String orderNo, {
    required PayChannelType channel,
    String tradeScene = PayTradeScene.app,
    String? appId,
    String? returnUrl,
  }) {
    final encoded = Uri.encodeComponent(orderNo.trim());
    final cleanAppId = appId?.trim() ?? '';
    final cleanReturnUrl = returnUrl?.trim() ?? '';
    return _client.post<PayUnifiedOrderResult>(
      '/app/mall/orders/$encoded/pay',
      data: <String, Object?>{
        'channel': channel.apiValue,
        'tradeScene': tradeScene,
        if (cleanAppId.isNotEmpty) 'appId': cleanAppId,
        if (cleanReturnUrl.isNotEmpty) 'returnUrl': cleanReturnUrl,
      },
      parser: PayUnifiedOrderResult.fromJson,
    );
  }

  /// 非生产环境受控模拟确认支付（`POST /app/mall/orders/{orderNo}/mock-pay`）。
  Future<MallMockPayResult> confirmMockPay(String orderNo, {String? reason}) {
    final encoded = Uri.encodeComponent(orderNo.trim());
    final cleanReason = reason?.trim() ?? '';
    return _client.post<MallMockPayResult>(
      '/app/mall/orders/$encoded/mock-pay',
      data: cleanReason.isEmpty
          ? null
          : <String, Object?>{'reason': cleanReason},
      parser: MallMockPayResult.fromJson,
    );
  }
}

/// 订单与支付 API 提供者。
final mallOrderApiProvider = Provider<MallOrderApi>(
  (ref) => MallOrderApi(ref.watch(apiClientProvider)),
);
