/// C 端商城公开浏览只读 API 客户端（封装 5 项 `/app/mall/public/**`）。
///
/// 全量游客与会员共用，请求显式设置 `includeAuthToken: false` 避免陈旧令牌干扰匿名浏览。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import 'mall_public_models.dart';

/// 商城公开浏览接口客户端。
final class MallPublicApi {
  /// 构造公开浏览 API 客户端。
  const MallPublicApi(this._client);

  final ApiClient _client;

  /// 获取公开首页聚合数据（`GET /app/mall/public/home`）。
  Future<MallPublicHome> getHome() {
    return _client.get<MallPublicHome>(
      '/app/mall/public/home',
      includeAuthToken: false,
      parser: MallPublicHome.fromJson,
    );
  }

  /// 获取启用态两级商品分类树（`GET /app/mall/public/categories/tree`）。
  Future<List<MallPublicCategory>> getCategoryTree() {
    return _client.get<List<MallPublicCategory>>(
      '/app/mall/public/categories/tree',
      includeAuthToken: false,
      parser: (data) {
        if (data is! List) {
          return const <MallPublicCategory>[];
        }
        return <MallPublicCategory>[
          for (final item in data)
            if (item is Map)
              MallPublicCategory.fromJson(
                item.map((key, value) => MapEntry(key.toString(), value)),
              ),
        ];
      },
    );
  }

  /// 分页查询在售公开商品列表（`GET /app/mall/public/products/page`）。
  Future<MallPageResult<MallPublicProductCard>> pageProducts({
    int current = 1,
    int size = 10,
    String? keyword,
    String? categoryId,
    MallProductSort sort = MallProductSort.defaultSort,
  }) {
    final cleanKeyword = keyword?.trim() ?? '';
    final cleanCategoryId = categoryId?.trim() ?? '';
    return _client.get<MallPageResult<MallPublicProductCard>>(
      '/app/mall/public/products/page',
      includeAuthToken: false,
      queryParameters: <String, Object?>{
        'current': current,
        'size': size,
        if (cleanKeyword.isNotEmpty) 'keyword': cleanKeyword,
        if (cleanCategoryId.isNotEmpty) 'categoryId': cleanCategoryId,
        'sort': sort.apiValue,
      },
      parser: (data) => MallPageResult<MallPublicProductCard>.fromJson(
        data,
        itemParser: MallPublicProductCard.fromJson,
        fallbackCurrent: current,
        fallbackSize: size,
      ),
    );
  }

  /// 获取在售商品详情与结构化图文块（`GET /app/mall/public/products/{id}`）。
  Future<MallPublicProductDetail> getProductDetail(String id) {
    final encoded = Uri.encodeComponent(id.trim());
    return _client.get<MallPublicProductDetail>(
      '/app/mall/public/products/$encoded',
      includeAuthToken: false,
      parser: MallPublicProductDetail.fromJson,
    );
  }

  /// 实时刷新商品启用态 SKU 价格与库存（`GET /app/mall/public/products/{id}/skus`）。
  Future<List<MallPublicSku>> listProductSkus(String id) {
    final encoded = Uri.encodeComponent(id.trim());
    return _client.get<List<MallPublicSku>>(
      '/app/mall/public/products/$encoded/skus',
      includeAuthToken: false,
      parser: (data) {
        if (data is! List) {
          return const <MallPublicSku>[];
        }
        return <MallPublicSku>[
          for (final item in data)
            if (item is Map)
              MallPublicSku.fromJson(
                item.map((key, value) => MapEntry(key.toString(), value)),
              ),
        ];
      },
    );
  }
}

/// 商城公开浏览 API 提供者。
final mallPublicApiProvider = Provider<MallPublicApi>(
  (ref) => MallPublicApi(ref.watch(apiClientProvider)),
);
