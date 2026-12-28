/// 整单售后列表页（路由：`/mall/after-sales`，7 状态 Tab 分页 + 下拉刷新）。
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
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_after_sale_api.dart';
import '../data/mall_after_sale_models.dart';
import '../l10n/mall_l10n.dart';

/// 整单售后 7 状态 Tab 分页列表页。
class MallAfterSaleListPage extends ConsumerStatefulWidget {
  /// 构造售后列表页。
  const MallAfterSaleListPage({super.key, this.initialStatus});

  /// 可选初始筛选状态字符串。
  final String? initialStatus;

  @override
  ConsumerState<MallAfterSaleListPage> createState() =>
      _MallAfterSaleListPageState();
}

class _MallAfterSaleListPageState extends ConsumerState<MallAfterSaleListPage>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 10;
  static const List<MallAfterSaleStatus?> _tabs = <MallAfterSaleStatus?>[
    null,
    MallAfterSaleStatus.applied,
    MallAfterSaleStatus.approved,
    MallAfterSaleStatus.refunding,
    MallAfterSaleStatus.refunded,
    MallAfterSaleStatus.rejected,
    MallAfterSaleStatus.canceled,
  ];

  late final TabController _tabController;
  final ScrollController _scrollController = ScrollController();

  final List<MallAfterSale> _items = <MallAfterSale>[];
  MallAfterSaleStatus? _activeStatus;
  int _currentPage = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasError = false;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    final initialIndex = _resolveInitialTabIndex(widget.initialStatus);
    _activeStatus = _tabs[initialIndex];
    _tabController = TabController(
      length: _tabs.length,
      initialIndex: initialIndex,
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_fetchPage(page: 1, replace: true));
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  int _resolveInitialTabIndex(String? rawStatus) {
    final normalized = rawStatus?.trim().toUpperCase() ?? '';
    return switch (normalized) {
      'APPLIED' => 1,
      'APPROVED' => 2,
      'REFUNDING' => 3,
      'REFUNDED' => 4,
      'REJECTED' => 5,
      'CANCELED' => 6,
      _ => 0,
    };
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) {
      return;
    }
    final nextStatus = _tabs[_tabController.index];
    if (nextStatus == _activeStatus) {
      return;
    }
    _activeStatus = nextStatus;
    unawaited(_fetchPage(page: 1, replace: true));
  }

  void _onScroll() {
    if (_loading || _loadingMore || !_hasMore || _hasError) {
      return;
    }
    if (!_scrollController.hasClients) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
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
          .read(mallAfterSaleApiProvider)
          .pageAfterSales(
            current: page,
            size: _pageSize,
            status: _activeStatus,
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

  String _statusLabel(MallAfterSaleStatus status, MallL10n l10n) =>
      switch (status) {
        MallAfterSaleStatus.applied => l10n.afterSaleStatusApplied,
        MallAfterSaleStatus.approved => l10n.afterSaleStatusApproved,
        MallAfterSaleStatus.refunding => l10n.afterSaleStatusRefunding,
        MallAfterSaleStatus.refunded => l10n.afterSaleStatusRefunded,
        MallAfterSaleStatus.rejected => l10n.afterSaleStatusRejected,
        MallAfterSaleStatus.canceled => l10n.afterSaleStatusCanceled,
      };

  String _typeLabel(MallAfterSaleType type, MallL10n l10n) =>
      type == MallAfterSaleType.returnRefund
      ? l10n.afterSaleTypeReturnRefund
      : l10n.afterSaleTypeRefundOnly;

  Future<void> _openDetail(MallAfterSale item) async {
    await context.push(AppRoutes.mallAfterSaleDetailPath(item.afterSaleNo));
    if (!mounted) {
      return;
    }
    await _fetchPage(page: 1, replace: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      if (previous?.config?.effectiveTenantId !=
              next.config?.effectiveTenantId &&
          next.status == BootStatus.ready) {
        unawaited(_fetchPage(page: 1, replace: true));
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.afterSaleListTitle),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: <Widget>[
            Tab(
              key: const ValueKey<String>('after_sale_tab_ALL'),
              text: l10n.orderTabAll,
            ),
            Tab(
              key: const ValueKey<String>('after_sale_tab_APPLIED'),
              text: l10n.afterSaleStatusApplied,
            ),
            Tab(
              key: const ValueKey<String>('after_sale_tab_APPROVED'),
              text: l10n.afterSaleStatusApproved,
            ),
            Tab(
              key: const ValueKey<String>('after_sale_tab_REFUNDING'),
              text: l10n.afterSaleStatusRefunding,
            ),
            Tab(
              key: const ValueKey<String>('after_sale_tab_REFUNDED'),
              text: l10n.afterSaleStatusRefunded,
            ),
            Tab(
              key: const ValueKey<String>('after_sale_tab_REJECTED'),
              text: l10n.afterSaleStatusRejected,
            ),
            Tab(
              key: const ValueKey<String>('after_sale_tab_CANCELED'),
              text: l10n.afterSaleStatusCanceled,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _fetchPage(page: 1, replace: true),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _hasError
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: <Widget>[
                    SizedBox(
                      height: 360,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            l10n.afterSaleListLoadFailed,
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: () => _fetchPage(page: 1, replace: true),
                            child: Text(l10n.retry),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : _items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: <Widget>[
                    SizedBox(
                      height: 360,
                      child: Center(
                        child: Text(
                          l10n.afterSaleListEmpty,
                          style: TextStyle(color: tokens.textSecondary),
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  itemCount: _items.length + (_loadingMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index >= _items.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    return _buildAfterSaleCard(
                      _items[index],
                      baseUrl,
                      l10n,
                      tokens,
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildAfterSaleCard(
    MallAfterSale item,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final firstItem = item.items.isNotEmpty ? item.items.first : null;
    final statusColor = switch (item.status) {
      MallAfterSaleStatus.refunded => tokens.success,
      MallAfterSaleStatus.rejected => tokens.price,
      MallAfterSaleStatus.canceled => tokens.textSecondary,
      _ => tokens.warning,
    };

    return Card(
      key: ValueKey<String>('after_sale_card_${item.afterSaleNo}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => unawaited(_openDetail(item)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      item.afterSaleNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SolidTheme.tabularFigures(
                        TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    _statusLabel(item.status, l10n),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _typeLabel(item.afterSaleType, l10n),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.primary,
                  ),
                ),
              ),
              if (firstItem != null) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    SolidNetworkImage(
                      url: firstItem.imageUrl,
                      baseUrl: baseUrl,
                      width: 56,
                      height: 56,
                      memCacheWidth: 160,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            firstItem.spuName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                          if (item.reason.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              item.reason,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Divider(height: 1, color: tokens.border),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Text(
                    l10n.afterSaleRefundAmountLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    MoneyFormat.formatYuanString(
                      item.refundAmount,
                      withSymbol: true,
                    ),
                    style: SolidTheme.tabularFigures(
                      TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: tokens.price,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
