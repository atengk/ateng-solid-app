/// C 端商城整单售后与私有凭证受保护 API 客户端（6 项 `/app/mall/after-sales/**`）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/platform/image_picker_facade.dart';
import 'mall_after_sale_models.dart';
import 'mall_public_models.dart';

/// 整单售后与私有凭证上传 API 客户端。
final class MallAfterSaleApi {
  /// 构造售后 API 客户端。
  const MallAfterSaleApi(this._client);

  final ApiClient _client;

  /// 上传私有售后凭证图片（`POST /app/mall/after-sales/evidence/upload`，字段名 `file`）。
  Future<MallMediaUpload> uploadEvidence(
    PickedImageFile image, {
    ProgressCallback? onSendProgress,
  }) {
    return _client.postMultipart<MallMediaUpload>(
      '/app/mall/after-sales/evidence/upload',
      fieldName: 'file',
      bytes: image.bytes,
      filename: image.filename,
      contentType: image.contentType,
      onSendProgress: onSendProgress,
      parser: MallMediaUpload.fromJson,
    );
  }

  /// 提交整单售后申请（`POST /app/mall/after-sales`）。
  Future<MallAfterSale> applyAfterSale(MallAfterSaleApplyRequest request) {
    return _client.post<MallAfterSale>(
      '/app/mall/after-sales',
      data: request.toJson(),
      parser: MallAfterSale.fromJson,
    );
  }

  /// 分页查询本人售后单列表（`GET /app/mall/after-sales/page`）。
  Future<MallPageResult<MallAfterSale>> pageAfterSales({
    int current = 1,
    int size = 10,
    MallAfterSaleStatus? status,
    MallAfterSaleType? afterSaleType,
  }) {
    return _client.get<MallPageResult<MallAfterSale>>(
      '/app/mall/after-sales/page',
      queryParameters: <String, Object?>{
        'current': current,
        'size': size,
        if (status != null) 'status': status.apiValue,
        if (afterSaleType != null) 'afterSaleType': afterSaleType.apiValue,
      },
      parser: (data) => MallPageResult<MallAfterSale>.fromJson(
        data,
        itemParser: MallAfterSale.fromJson,
        fallbackCurrent: current,
        fallbackSize: size,
      ),
    );
  }

  /// 查询本人售后单详情（`GET /app/mall/after-sales/{afterSaleNo}`）。
  Future<MallAfterSale> getAfterSaleDetail(String afterSaleNo) {
    final encoded = Uri.encodeComponent(afterSaleNo.trim());
    return _client.get<MallAfterSale>(
      '/app/mall/after-sales/$encoded',
      parser: MallAfterSale.fromJson,
    );
  }

  /// 回填或更新退货物流（`POST /app/mall/after-sales/{afterSaleNo}/return-logistics`）。
  Future<MallAfterSale> submitReturnLogistics(
    String afterSaleNo,
    MallAfterSaleReturnLogisticsRequest request,
  ) {
    final encoded = Uri.encodeComponent(afterSaleNo.trim());
    return _client.post<MallAfterSale>(
      '/app/mall/after-sales/$encoded/return-logistics',
      data: request.toJson(),
      parser: MallAfterSale.fromJson,
    );
  }

  /// 撤销整单售后申请（`POST /app/mall/after-sales/{afterSaleNo}/cancel`）。
  Future<MallAfterSale> cancelAfterSale(String afterSaleNo) {
    final encoded = Uri.encodeComponent(afterSaleNo.trim());
    return _client.post<MallAfterSale>(
      '/app/mall/after-sales/$encoded/cancel',
      parser: MallAfterSale.fromJson,
    );
  }
}

/// 整单售后 API 提供者。
final mallAfterSaleApiProvider = Provider<MallAfterSaleApi>(
  (ref) => MallAfterSaleApi(ref.watch(apiClientProvider)),
);
