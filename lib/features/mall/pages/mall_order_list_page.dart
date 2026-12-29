/// 订单列表页（路由：`/mall/orders`，5 状态 Tab 分页 + 等宽倒计时）。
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
import '../data/mall_order_api.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../widgets/order_countdown_text.dart';

/// 订单列表 5 状态 Tab 分页页面。
class MallOrderListPage extends ConsumerStatefulWidget {
  /// 构造订单列表页。
  const MallOrderListPage({super.key, this.initialStatus});

  /// 可选初始筛选状态字符串（如 `PENDING_PAY`）。
  final String? initialStatus;

  @override
  ConsumerState<MallOrderListPage> createState() => _MallOrderListPageState();
}

class _MallOrderListPageState extends ConsumerState<MallOrderListPage>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 10;
  static const List<MallOrderStatus?> _tabs = <MallOrderStatus?>[
    null,
    MallOrderStatus.pendingPay,
    MallOrderStatus.pendingShip,
    MallOrderStatus.shipped,
    MallOrderStatus.completed,
  ];

  late final TabController _tabController;
  final ScrollController _scrollController = ScrollController();

  final List<MallOrder> _orders = <MallOrder>[];
  MallOrderStatus? _activeStatus;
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
      'PENDING_PAY' => 1,
      'PENDING_SHIP' => 2,
      'SHIPPED' => 3,
      'COMPLETED' => 4,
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
          .read(mallOrderApiProvider)
          .pageOrders(current: page, size: _pageSize, status: _activeStatus);
      if (!mounted || seq != _requestSeq) {
        return;
      }
      setState(() {
        if (replace) {
          _orders
            ..clear()
            ..addAll(result.records);
        } else {
          _orders.addAll(result.records);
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

  String _statusLabel(MallOrderStatus status, MallL10n l10n) =>
      switch (status) {
        MallOrderStatus.pendingPay => l10n.orderStatusPendingPay,
        MallOrderStatus.pendingShip => l10n.orderStatusPendingShip,
        MallOrderStatus.shipped => l10n.orderStatusShipped,
        MallOrderStatus.completed => l10n.orderStatusCompleted,
        MallOrderStatus.closed => l10n.orderStatusClosed,
      };

  Future<void> _openDetail(MallOrder order) async {
    await context.push(AppRoutes.mallOrderDetailPath(order.orderNo));
    if (!mounted) {
      return;
    }
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> _openCashier(MallOrder order) async {
    await context.push(AppRoutes.mallCashierPath(order.orderNo));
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
        title: Text(l10n.orderListTitle),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: <Widget>[
            Tab(
              key: const ValueKey<String>('order_tab_ALL'),
              text: l10n.orderTabAll,
            ),
            Tab(
              key: const ValueKey<String>('order_tab_PENDING_PAY'),
              text: l10n.orderStatusPendingPay,
            ),
            Tab(
              key: const ValueKey<String>('order_tab_PENDING_SHIP'),
              text: l10n.orderStatusPendingShip,
            ),
            Tab(
              key: const ValueKey<String>('order_tab_SHIPPED'),
              text: l10n.orderStatusShipped,
            ),
            Tab(
              key: const ValueKey<String>('order_tab_COMPLETED'),
              text: l10n.orderStatusCompleted,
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
                            l10n.orderListLoadFailed,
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
              : _orders.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: <Widget>[
                    SizedBox(
                      height: 360,
                      child: Center(
                        child: Text(
                          l10n.orderListEmpty,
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
                  itemCount: _orders.length + (_loadingMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index >= _orders.length) {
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
                    return _buildOrderCard(
                      _orders[index],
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

  Widget _buildOrderCard(
    MallOrder order,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final totalQty = order.items.fold<int>(0, (sum, item) => sum + item.qty);
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final statusColor = switch (order.status) {
      MallOrderStatus.pendingPay => tokens.warning,
      MallOrderStatus.closed => tokens.textSecondary,
      MallOrderStatus.completed => tokens.success,
      _ => tokens.primary,
    };

    return Card(
      key: ValueKey<String>('order_list_card_${order.orderNo}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => unawaited(_openDetail(order)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      order.orderNo,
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
                    _statusLabel(order.status, l10n),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              if (order.status == MallOrderStatus.pendingPay &&
                  order.expireTime.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                OrderCountdownText(
                  key: ValueKey<String>(
                    'order_list_countdown_${order.orderNo}',
                  ),
                  expireTime: order.expireTime,
                  style: TextStyle(fontSize: 12, color: tokens.warning),
                  onExpired: () =>
                      unawaited(_fetchPage(page: 1, replace: true)),
                ),
              ],
              if (firstItem != null) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    SolidNetworkImage(
                      url: firstItem.imageUrl,
                      baseUrl: baseUrl,
                      width: 60,
                      height: 60,
                      memCacheWidth: 180,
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
                          if (firstItem.specLabel.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              firstItem.specLabel,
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
                    l10n.orderCountSuffix(totalQty),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      MoneyFormat.formatYuanString(
                        order.payAmount,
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
                  ),
                  if (order.status == MallOrderStatus.pendingPay)
                    FilledButton.tonal(
                      key: ValueKey<String>('order_list_pay_${order.orderNo}'),
                      onPressed: () => unawaited(_openCashier(order)),
                      child: Text(l10n.orderPayAction),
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
