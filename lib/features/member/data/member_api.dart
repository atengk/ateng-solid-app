/// 会员启动引导与公开门店列表 API 客户端封装。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import 'member_models.dart';

/// 会员启动与公开目录接口封装。
final class MemberApi {
  /// 构造会员接口客户端。
  const MemberApi(this._client);

  final ApiClient _client;

  /// 获取客户端启动引导配置（`GET /app/auth/boot-config`）。
  Future<MemberBootConfig> getBootConfig({
    String? tenantIdOverride,
    String? clientAppIdOverride,
  }) {
    return _client.get<MemberBootConfig>(
      '/app/auth/boot-config',
      tenantIdOverride: tenantIdOverride,
      clientAppIdOverride: clientAppIdOverride,
      parser: MemberBootConfig.fromJson,
    );
  }

  /// 获取公开可切换门店列表（`GET /app/auth/tenants`）。
  ///
  /// 空响应或非列表结构统一兜底为空集合 `const <TenantSummary>[]`。
  Future<List<TenantSummary>> listPublicTenants({String? keyword}) {
    final trimmed = keyword?.trim();
    return _client.get<List<TenantSummary>>(
      '/app/auth/tenants',
      queryParameters: trimmed == null || trimmed.isEmpty
          ? null
          : <String, Object?>{'keyword': trimmed},
      parser: (data) {
        if (data is! List<dynamic>) {
          return const <TenantSummary>[];
        }
        return data
            .map(TenantSummary.fromJson)
            .where((item) => item.tenantId.isNotEmpty)
            .toList(growable: false);
      },
    );
  }
}

/// [MemberApi] 单例提供者。
final memberApiProvider = Provider<MemberApi>(
  (ref) => MemberApi(ref.watch(apiClientProvider)),
);
