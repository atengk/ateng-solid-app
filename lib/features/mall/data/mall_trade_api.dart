/// C 端商城购物车、收货地址与订单预览/下单 API 客户端（11 项受保护接口）。
///
/// 所有请求默认携带裸 `satoken-app` 请求头；删除购物车严格按后端契约以
/// JSON Body 传递 `skuIds`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import 'mall_trade_models.dart';

/// 商城交易链路（购物车/地址/结算）API 客户端。
final class MallTradeApi {
  /// 构造交易 API 客户端。
  const MallTradeApi(this._client);

  final ApiClient _client;

  // --- 购物车（4 项） ---

  /// 获取当前会员购物车明细与有效勾选汇总（`GET /app/mall/cart`）。
  Future<MallCart> getCart() {
    return _client.get<MallCart>('/app/mall/cart', parser: MallCart.fromJson);
  }

  /// 添加或累加指定 SKU 数量（`POST /app/mall/cart/items`）。
  Future<MallCart> addCartItem({required String skuId, required int qty}) {
    return _client.post<MallCart>(
      '/app/mall/cart/items',
      data: <String, Object?>{'skuId': skuId.trim(), 'qty': qty},
      parser: MallCart.fromJson,
    );
  }

  /// 更新单条购物车数量/勾选状态，或批量全选/取消全选（`PUT /app/mall/cart/items`）。
  Future<MallCart> updateCartItems({
    String? skuId,
    int? qty,
    int? selected,
    bool? selectAll,
  }) {
    final cleanSkuId = skuId?.trim() ?? '';
    return _client.put<MallCart>(
      '/app/mall/cart/items',
      data: <String, Object?>{
        if (cleanSkuId.isNotEmpty) 'skuId': cleanSkuId,
        'qty': ?qty,
        'selected': ?selected,
        'selectAll': ?selectAll,
      },
      parser: MallCart.fromJson,
    );
  }

  /// 物理移除指定 SKU 列表（`DELETE /app/mall/cart/items`，JSON Body 传 `skuIds`）。
  Future<MallCart> deleteCartItems(List<String> skuIds) {
    final cleanIds = skuIds
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    return _client.delete<MallCart>(
      '/app/mall/cart/items',
      data: <String, Object?>{'skuIds': cleanIds},
      parser: MallCart.fromJson,
    );
  }

  // --- 收货地址（5 项） ---

  /// 获取当前会员本人收货地址列表（`GET /app/mall/addresses`）。
  Future<List<MallAddress>> listAddresses() {
    return _client.get<List<MallAddress>>(
      '/app/mall/addresses',
      parser: (data) {
        if (data is! List) {
          return const <MallAddress>[];
        }
        return <MallAddress>[
          for (final item in data)
            if (item is Map)
              MallAddress.fromJson(
                item.map((key, value) => MapEntry(key.toString(), value)),
              ),
        ];
      },
    );
  }

  /// 新增收货地址（`POST /app/mall/addresses`，上限 20 条）。
  Future<MallAddress> createAddress(MallAddressSaveRequest request) {
    return _client.post<MallAddress>(
      '/app/mall/addresses',
      data: request.toJson(),
      parser: (data) => MallAddress.fromJson(_toMap(data)),
    );
  }

  /// 编辑收货地址（`PUT /app/mall/addresses/{id}`）。
  Future<MallAddress> updateAddress(String id, MallAddressSaveRequest request) {
    final encoded = Uri.encodeComponent(id.trim());
    return _client.put<MallAddress>(
      '/app/mall/addresses/$encoded',
      data: request.toJson(),
      parser: (data) => MallAddress.fromJson(_toMap(data)),
    );
  }

  /// 设为默认收货地址（`PUT /app/mall/addresses/{id}/default`）。
  Future<MallAddress> setDefaultAddress(String id) {
    final encoded = Uri.encodeComponent(id.trim());
    return _client.put<MallAddress>(
      '/app/mall/addresses/$encoded/default',
      parser: (data) => MallAddress.fromJson(_toMap(data)),
    );
  }

  /// 删除收货地址（`DELETE /app/mall/addresses/{id}`）。
  Future<void> deleteAddress(String id) {
    final encoded = Uri.encodeComponent(id.trim());
    return _client.delete<void>('/app/mall/addresses/$encoded', parser: (_) {});
  }

  // --- 订单预览与创建（2 项） ---

  /// 结算预览（`POST /app/mall/orders/preview`）。
  Future<MallOrderPreview> previewOrder({
    required MallOrderSource source,
    String? skuId,
    int? qty,
  }) {
    final cleanSkuId = skuId?.trim() ?? '';
    return _client.post<MallOrderPreview>(
      '/app/mall/orders/preview',
      data: <String, Object?>{
        'source': source.apiValue,
        if (cleanSkuId.isNotEmpty) 'skuId': cleanSkuId,
        'qty': ?qty,
      },
      parser: MallOrderPreview.fromJson,
    );
  }

  /// 提交订单（`POST /app/mall/orders`，防重与防跳价）。
  Future<MallOrder> createOrder(MallOrderCreateRequest request) {
    return _client.post<MallOrder>(
      '/app/mall/orders',
      data: request.toJson(),
      parser: MallOrder.fromJson,
    );
  }
}

Map<String, Object?> _toMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return const <String, Object?>{};
}

/// 商城交易 API 提供者。
final mallTradeApiProvider = Provider<MallTradeApi>(
  (ref) => MallTradeApi(ref.watch(apiClientProvider)),
);
