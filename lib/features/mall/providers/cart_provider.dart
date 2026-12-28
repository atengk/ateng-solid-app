/// 商城购物车状态机与全生命周期同步控制器（服务端为唯一真源）。
///
/// 同步时机：
/// 1. 冷启动引导就绪且已登录且门店开通商城；
/// 2. 会员登录成功；
/// 3. 切入底部「购物车」Tab（经无环 `CartLifecycleHooks.refreshIfAuthenticated`）；
/// 4. 购物车结算（`CART`）成单后尽力刷新。
///
/// 清零时机：登出、注销、切店、收到 `401` / `101005` / `128001` 时立即清空并归零底栏角标。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/hooks/session_hooks.dart';
import '../../../core/platform/platform_providers.dart';
import '../../member/providers/auth_session_provider.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_trade_api.dart';
import '../data/mall_trade_models.dart';
import '../utils/mall_sku_matrix.dart';

/// 购物车不可变状态快照。
final class CartState {
  /// 构造购物车状态。
  const CartState({
    this.cart = MallCart.empty,
    this.loading = false,
    this.mutating = false,
    this.hasError = false,
  });

  /// 服务端返回的购物车聚合视图。
  final MallCart cart;

  /// 是否正在全量拉取。
  final bool loading;

  /// 是否正在提交加购/更新/删除变更。
  final bool mutating;

  /// 最近一次全量拉取是否失败。
  final bool hasError;

  /// 全部明细。
  List<MallCartItem> get items => cart.items;

  /// 有效商品列表。
  List<MallCartItem> get validItems => cart.validItems;

  /// 失效商品列表。
  List<MallCartItem> get invalidItems => cart.invalidItems;

  /// 有效商品总件数（用于底栏角标）。
  int get totalQty => cart.totalQty;

  /// 已勾选有效商品件数。
  int get selectedQty => cart.selectedQty;

  /// 已勾选有效商品总额。
  String get selectedAmount => cart.selectedAmount;

  /// 是否已全选全部有效商品。
  bool get allSelected => cart.allSelected;

  /// 复制并更新部分字段。
  CartState copyWith({
    MallCart? cart,
    bool? loading,
    bool? mutating,
    bool? hasError,
  }) {
    return CartState(
      cart: cart ?? this.cart,
      loading: loading ?? this.loading,
      mutating: mutating ?? this.mutating,
      hasError: hasError ?? this.hasError,
    );
  }
}

/// 购物车状态控制器。
final class CartNotifier extends Notifier<CartState> {
  final ValueNotifier<int> _badgeNotifier = ValueNotifier<int>(0);
  bool _disposed = false;
  bool _lastCanSync = false;
  String _lastTenantId = '';

  /// 当前是否满足向服务端同步购物车的双门控条件。
  bool get canSyncCart {
    final boot = ref.read(tenantBootProvider);
    final auth = ref.read(authSessionProvider);
    return auth.isLoggedIn &&
        boot.status == BootStatus.ready &&
        (boot.config?.mallEnabled ?? false);
  }

  /// 底栏角标实时监听源。
  ValueListenable<int> get badgeListenable => _badgeNotifier;

  @override
  CartState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _badgeNotifier.dispose();
    });

    final hooks = ref.read(sessionHooksProvider);
    if (hooks.cart is NoopCartLifecycleHooks) {
      hooks.registerCartHooks(_CartLifecycleHooksAdapter(this));
    }

    // 监听引导状态与认证会话变化，驱动 1/2 号刷新时机与清零时机。
    ref.listen<TenantBootState>(tenantBootProvider, (_, _) {
      _handleLifecycleChanged();
    });
    ref.listen<AuthSessionState>(authSessionProvider, (_, _) {
      _handleLifecycleChanged();
    });

    final initialCanSync = canSyncCart;
    final initialTenant =
        ref.read(tenantBootProvider).config?.effectiveTenantId ?? '';
    _lastCanSync = initialCanSync;
    _lastTenantId = initialTenant;

    if (initialCanSync) {
      // 延后至微任务发起拉取，避免 build 执行期同步修改 Provider 状态。
      Future<void>.microtask(() {
        if (!_disposed && canSyncCart) {
          unawaited(fetchCart(silentError: true));
        }
      });
    }

    return const CartState();
  }

  void _handleLifecycleChanged() {
    if (_disposed) {
      return;
    }
    final nextCanSync = canSyncCart;
    final nextTenant =
        ref.read(tenantBootProvider).config?.effectiveTenantId ?? '';

    if (!nextCanSync) {
      _lastCanSync = false;
      _lastTenantId = nextTenant;
      clearLocal();
      return;
    }

    final shouldFetch = !_lastCanSync || nextTenant != _lastTenantId;
    _lastCanSync = true;
    _lastTenantId = nextTenant;
    if (shouldFetch) {
      unawaited(fetchCart(silentError: true));
    }
  }

  /// 从服务端拉取最新购物车真源。
  Future<void> fetchCart({bool silentError = false}) async {
    if (_disposed) {
      return;
    }
    if (!canSyncCart) {
      clearLocal();
      return;
    }
    state = state.copyWith(loading: true, hasError: false);
    try {
      final cart = await ref.read(mallTradeApiProvider).getCart();
      if (_disposed) {
        return;
      }
      _applyCart(cart);
    } catch (_) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(loading: false, hasError: !silentError);
      if (!silentError) {
        rethrow;
      }
    }
  }

  /// 添加或累加指定 SKU 到购物车。
  Future<MallCart?> addItem({required String skuId, required int qty}) async {
    if (!canSyncCart) {
      return null;
    }
    final safeQty = qty.clamp(1, maxPurchaseQty);
    state = state.copyWith(mutating: true);
    try {
      final cart = await ref
          .read(mallTradeApiProvider)
          .addCartItem(skuId: skuId, qty: safeQty);
      if (!_disposed) {
        _applyCart(cart);
      }
      return cart;
    } finally {
      if (!_disposed) {
        state = state.copyWith(mutating: false);
      }
    }
  }

  /// 更新单条有效购物车商品数量（钳制于 `1..99`）。
  Future<MallCart?> updateItemQty({
    required String skuId,
    required int qty,
  }) async {
    if (!canSyncCart) {
      return null;
    }
    final safeQty = qty.clamp(1, maxPurchaseQty);
    state = state.copyWith(mutating: true);
    try {
      final cart = await ref
          .read(mallTradeApiProvider)
          .updateCartItems(skuId: skuId, qty: safeQty);
      if (!_disposed) {
        _applyCart(cart);
      }
      return cart;
    } finally {
      if (!_disposed) {
        state = state.copyWith(mutating: false);
      }
    }
  }

  /// 切换单条有效购物车商品勾选状态。
  Future<MallCart?> toggleItemSelected({
    required String skuId,
    required bool selected,
  }) async {
    if (!canSyncCart) {
      return null;
    }
    state = state.copyWith(mutating: true);
    try {
      final cart = await ref
          .read(mallTradeApiProvider)
          .updateCartItems(skuId: skuId, selected: selected ? 1 : 0);
      if (!_disposed) {
        _applyCart(cart);
      }
      return cart;
    } finally {
      if (!_disposed) {
        state = state.copyWith(mutating: false);
      }
    }
  }

  /// 全选或取消全选（后端自动跳过失效 SKU）。
  Future<MallCart?> toggleSelectAll(bool selectAll) async {
    if (!canSyncCart) {
      return null;
    }
    state = state.copyWith(mutating: true);
    try {
      final cart = await ref
          .read(mallTradeApiProvider)
          .updateCartItems(selectAll: selectAll);
      if (!_disposed) {
        _applyCart(cart);
      }
      return cart;
    } finally {
      if (!_disposed) {
        state = state.copyWith(mutating: false);
      }
    }
  }

  /// 删除指定 SKU 列表。
  Future<MallCart?> deleteItems(List<String> skuIds) async {
    if (!canSyncCart || skuIds.isEmpty) {
      return null;
    }
    state = state.copyWith(mutating: true);
    try {
      final cart = await ref.read(mallTradeApiProvider).deleteCartItems(skuIds);
      if (!_disposed) {
        _applyCart(cart);
      }
      return cart;
    } finally {
      if (!_disposed) {
        state = state.copyWith(mutating: false);
      }
    }
  }

  /// 一键清理全部失效商品。
  Future<MallCart?> clearInvalidItems() async {
    final invalidSkuIds = state.invalidItems
        .map((item) => item.skuId.trim())
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (invalidSkuIds.isEmpty) {
      return null;
    }
    return deleteItems(invalidSkuIds);
  }

  /// 立即清空本地购物车视图状态并归零底栏角标。
  void clearLocal() {
    if (_disposed) {
      return;
    }
    _badgeNotifier.value = 0;
    state = const CartState();
  }

  void _applyCart(MallCart cart) {
    _badgeNotifier.value = canSyncCart ? cart.totalQty : 0;
    state = CartState(
      cart: cart,
      loading: false,
      mutating: false,
      hasError: false,
    );
  }
}

final class _CartLifecycleHooksAdapter implements CartLifecycleHooks {
  const _CartLifecycleHooksAdapter(this._notifier);

  final CartNotifier _notifier;

  @override
  ValueListenable<int> get badgeCount => _notifier.badgeListenable;

  @override
  Future<void> clearLocalCart() async {
    _notifier.clearLocal();
  }

  @override
  Future<void> refreshIfAuthenticated() =>
      _notifier.fetchCart(silentError: true);
}

/// 购物车状态提供者。
final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);
