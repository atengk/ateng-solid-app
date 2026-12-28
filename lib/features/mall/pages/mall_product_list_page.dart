/// 商品搜索、分类筛选、4 态排序与触底分页列表页（路由：`/mall/products`）。
///
/// 能力边界：
/// - 支援按门店隔离的最近 10 条本地搜索历史（`mall_search_history_clear`）；
/// - 支援综合 / 销量 / 价格升序 / 价格降序 4 态排序；
/// - 递增请求序号丢弃并发过期响应，避免快切排序或关键词时出现列表闪跳；
/// - 切店时自动清空当前结果并重新拉取第 1 页。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_public_api.dart';
import '../data/mall_public_models.dart';
import '../l10n/mall_l10n.dart';
import '../providers/search_history_provider.dart';
import '../widgets/mall_product_card.dart';

/// 商品搜索与筛选分页列表页。
class MallProductListPage extends ConsumerStatefulWidget {
  /// 构造商品列表页。
  const MallProductListPage({
    super.key,
    this.initialKeyword,
    this.categoryId,
    this.title,
  });

  /// 初始搜索关键词。
  final String? initialKeyword;

  /// 初始分类筛选 ID。
  final String? categoryId;

  /// 可选自定义页面标题（例如所选分类名称）。
  final String? title;

  @override
  ConsumerState<MallProductListPage> createState() =>
      _MallProductListPageState();
}

class _MallProductListPageState extends ConsumerState<MallProductListPage> {
  static const int _pageSize = 10;

  late final TextEditingController _searchController;
  final ScrollController _scrollController = ScrollController();

  MallProductSort _sort = MallProductSort.defaultSort;
  String _activeKeyword = '';
  String? _activeCategoryId;

  final List<MallPublicProductCard> _items = <MallPublicProductCard>[];
  int _currentPage = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasError = false;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _activeKeyword = widget.initialKeyword?.trim() ?? '';
    _activeCategoryId = widget.categoryId?.trim().isEmpty ?? true
        ? null
        : widget.categoryId!.trim();
    _searchController = TextEditingController(text: _activeKeyword);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_activeKeyword.isNotEmpty) {
        unawaited(
          ref.read(searchHistoryProvider.notifier).addKeyword(_activeKeyword),
        );
      }
      unawaited(_fetchPage(page: 1, replace: true));
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loading || _loadingMore || !_hasMore || _hasError) {
      return;
    }
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      unawaited(_fetchPage(page: _currentPage + 1, replace: false));
    }
  }

  Future<void> _fetchPage({required int page, required bool replace}) async {
    final seq = ++_requestSeq;
    setState(() {
      if (replace) {
        _loading = true;
        _hasError = false;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final result = await ref
          .read(mallPublicApiProvider)
          .pageProducts(
            current: page,
            size: _pageSize,
            keyword: _activeKeyword,
            categoryId: _activeCategoryId,
            sort: _sort,
          );
      if (!mounted || seq != _requestSeq) {
        return;
      }
      setState(() {
        if (replace) {
          _items
            ..clear()
            ..addAll(result.records);
        } else {
          _items.addAll(result.records);
        }
        _currentPage = result.current;
        _hasMore = result.hasMore;
        _loading = false;
        _loadingMore = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted || seq != _requestSeq) {
        return;
      }
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (replace) {
          _hasError = true;
        }
      });
    }
  }

  void _submitSearch([String? rawValue]) {
    final nextKeyword = (rawValue ?? _searchController.text).trim();
    _searchController.text = nextKeyword;
    _activeKeyword = nextKeyword;
    if (nextKeyword.isNotEmpty) {
      unawaited(
        ref.read(searchHistoryProvider.notifier).addKeyword(nextKeyword),
      );
    }
    unawaited(_fetchPage(page: 1, replace: true));
  }

  void _selectSort(MallProductSort sort) {
    if (_sort == sort) {
      return;
    }
    setState(() => _sort = sort);
    unawaited(_fetchPage(page: 1, replace: true));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      final prevId = previous?.config?.effectiveTenantId;
      final nextId = next.config?.effectiveTenantId;
      if (prevId != nextId && next.status == BootStatus.ready) {
        unawaited(_fetchPage(page: 1, replace: true));
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final history = ref.watch(searchHistoryProvider);
    final pageTitle = (widget.title?.trim().isNotEmpty ?? false)
        ? widget.title!.trim()
        : l10n.productListTitle;

    return Scaffold(
      appBar: AppBar(title: Text(pageTitle)),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _buildSearchHeader(l10n, tokens),
            _buildSortBar(l10n, tokens),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _fetchPage(page: 1, replace: true),
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
                    if (_activeKeyword.isEmpty && history.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _buildHistorySection(history, l10n, tokens),
                      ),
                    if (_loading)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_hasError)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.cloud_off_outlined,
                                size: 40,
                                color: tokens.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.productListLoadFailed,
                                style: TextStyle(color: tokens.textSecondary),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.tonal(
                                onPressed: () =>
                                    _fetchPage(page: 1, replace: true),
                                child: Text(l10n.retry),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (_items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Text(
                            l10n.productListEmpty,
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                        ),
                      )
                    else ...<Widget>[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                mainAxisExtent: 256,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final product = _items[index];
                            return MallProductCard(
                              key: ValueKey<String>(
                                'mall_list_product_${product.id}',
                              ),
                              product: product,
                              baseUrl: baseUrl,
                              onTap: () => unawaited(
                                context.push(
                                  AppRoutes.mallProductDetailPath(product.id),
                                ),
                              ),
                            );
                          }, childCount: _items.length),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: _loadingMore
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        l10n.loadingMore,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    _hasMore ? '' : l10n.noMoreData,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader(MallL10n l10n, SolidThemeTokens tokens) {
    return Container(
      color: tokens.bgSurface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              key: const ValueKey<String>('mall_search_input'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.searchInputHint,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: l10n.searchHistoryClear,
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _submitSearch('');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: tokens.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: tokens.border),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const ValueKey<String>('mall_search_submit'),
            onPressed: _submitSearch,
            child: Text(l10n.searchAction),
          ),
        ],
      ),
    );
  }

  Widget _buildSortBar(MallL10n l10n, SolidThemeTokens tokens) {
    final options = <(MallProductSort, String)>[
      (MallProductSort.defaultSort, l10n.sortDefault),
      (MallProductSort.salesDesc, l10n.sortSalesDesc),
      (MallProductSort.priceAsc, l10n.sortPriceAsc),
      (MallProductSort.priceDesc, l10n.sortPriceDesc),
    ];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: <Widget>[
            for (final (sort, label) in options)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  key: ValueKey<String>('mall_sort_${sort.apiValue}'),
                  label: Text(label),
                  selected: _sort == sort,
                  onSelected: (_) => _selectSort(sort),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorySection(
    List<String> history,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.searchHistoryTitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                key: const ValueKey<String>('mall_search_history_clear'),
                onPressed: () =>
                    unawaited(ref.read(searchHistoryProvider.notifier).clear()),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: Text(l10n.searchHistoryClear),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final keyword in history)
                ActionChip(
                  key: ValueKey<String>('mall_history_chip_$keyword'),
                  label: Text(keyword),
                  onPressed: () => _submitSearch(keyword),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
