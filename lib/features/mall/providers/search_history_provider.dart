/// 商城按门店隔离的本地搜索历史管理器（保留最近 10 条，去重置顶）。
///
/// 通过 `brand.storageKey('mall_search_history_$tenantId')` 实现实例与门店双维度隔离，
/// 监听 [tenantBootProvider] 切店时自动重载，杜绝跨店搜索词串联。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_providers.dart';
import '../../member/providers/tenant_boot_provider.dart';

/// 按门店隔离的搜索历史控制器。
final class SearchHistoryNotifier extends Notifier<List<String>> {
  /// 单门店最多保留的历史搜索词数量。
  static const int maxEntries = 10;

  String _activeTenantId = '0';

  @override
  List<String> build() {
    _activeTenantId = _resolveCurrentTenantId();
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      final nextTenantId = _normalizeTenantId(next.config?.effectiveTenantId);
      if (nextTenantId == _activeTenantId) {
        return;
      }
      _activeTenantId = nextTenantId;
      unawaited(_loadForTenant(nextTenantId));
    });
    unawaited(_loadForTenant(_activeTenantId));
    return const <String>[];
  }

  /// 构造带品牌与门店命名空间的存储键名。
  String storageKeyForTenant(String tenantId) {
    final brand = ref.read(brandConfigProvider);
    return brand.storageKey(
      'mall_search_history_${_normalizeTenantId(tenantId)}',
    );
  }

  /// 显式重新加载当前生效门店的历史记录。
  Future<void> reloadForCurrentTenant() {
    _activeTenantId = _resolveCurrentTenantId();
    return _loadForTenant(_activeTenantId);
  }

  /// 追加搜索词并去重置顶，最多保留 [maxEntries] 条。
  Future<void> addKeyword(String rawKeyword) async {
    final keyword = rawKeyword.trim();
    if (keyword.isEmpty) {
      return;
    }
    final tenantId = _resolveCurrentTenantId();
    if (tenantId != _activeTenantId) {
      _activeTenantId = tenantId;
    }
    final updated = <String>[
      keyword,
      ...state.where((item) => item != keyword),
    ];
    final trimmed = updated.length > maxEntries
        ? updated.sublist(0, maxEntries)
        : updated;
    state = List<String>.unmodifiable(trimmed);
    await _persistForTenant(tenantId, trimmed);
  }

  /// 删除单条历史搜索词。
  Future<void> removeKeyword(String rawKeyword) async {
    final keyword = rawKeyword.trim();
    final tenantId = _resolveCurrentTenantId();
    final updated = state
        .where((item) => item != keyword)
        .toList(growable: false);
    state = List<String>.unmodifiable(updated);
    await _persistForTenant(tenantId, updated);
  }

  /// 清空当前门店全部本地搜索历史。
  Future<void> clear() async {
    final tenantId = _resolveCurrentTenantId();
    state = const <String>[];
    await ref.read(keyValueStoreProvider).remove(storageKeyForTenant(tenantId));
  }

  String _resolveCurrentTenantId() {
    final raw = ref.read(tenantBootProvider).config?.effectiveTenantId;
    return _normalizeTenantId(raw);
  }

  String _normalizeTenantId(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? '0' : trimmed;
  }

  Future<void> _loadForTenant(String tenantId) async {
    final store = ref.read(keyValueStoreProvider);
    final raw = await store.getString(storageKeyForTenant(tenantId));
    // 若异步读取期间门店已再次切换，丢弃过期结果避免污染新门店列表。
    if (tenantId != _activeTenantId) {
      return;
    }
    if (raw == null || raw.trim().isEmpty) {
      state = const <String>[];
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        state = const <String>[];
        return;
      }
      final list = <String>[
        for (final item in decoded)
          if (item != null && item.toString().trim().isNotEmpty)
            item.toString().trim(),
      ];
      state = List<String>.unmodifiable(
        list.length > maxEntries ? list.sublist(0, maxEntries) : list,
      );
    } catch (_) {
      state = const <String>[];
    }
  }

  Future<void> _persistForTenant(String tenantId, List<String> entries) {
    final store = ref.read(keyValueStoreProvider);
    return store.setString(storageKeyForTenant(tenantId), jsonEncode(entries));
  }
}

/// 按门店隔离的商城搜索历史提供者。
final searchHistoryProvider =
    NotifierProvider<SearchHistoryNotifier, List<String>>(
      SearchHistoryNotifier.new,
    );
