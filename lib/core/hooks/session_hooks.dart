/// 跨特征无环解耦钩子注册表（`member` 严禁直接导入 `mall` / `appLock` 等下游模块）。
///
/// 通过默认空实现与运行时注册机制承载三类跨特征协作：
/// 1. 购物车本地缓存清理与角标响应式监听（供未来 `ext:mall` 接入）；
/// 2. 认证会话状态与注销桥接（供认证切片接入）；
/// 3. 生物识别应用锁重置桥接（供安全中心切片接入）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/foundation.dart';

/// 购物车生命周期协作钩子契约。
abstract interface class CartLifecycleHooks {
  /// 购物车底部导航角标实时数量（纯会员态恒为 `0`）。
  ValueListenable<int> get badgeCount;

  /// 清空本地购物车缓存并归零角标（登出、切店、收到 `128001` 时触发）。
  Future<void> clearLocalCart();

  /// 若当前处于已登录且门店开通商城态，则从服务端真源静默刷新购物车。
  Future<void> refreshIfAuthenticated();
}

/// 认证会话跨模块协作桥接契约。
abstract interface class AuthSessionBridge {
  /// 当前是否存在有效已登录会话。
  bool get isLoggedIn;

  /// 主动注销旧会话并清理本地登录态（用于聚合切店二次确认后）。
  Future<void> logoutAndClearLocal();

  /// 收到 `401` 或 `127002` 时执行单飞清态与跳转处置。
  Future<void> handleUnauthorizedOrDisabled({int? code});
}

/// 生物识别应用锁重置桥接契约。
abstract interface class AppLockBridge {
  /// 登出、切店或账号注销时清除运行态锁屏状态并重置开关。
  Future<void> resetOnLogoutOrStoreSwitch();
}

/// 默认空购物车钩子（纯会员骨架零依赖实现）。
final class NoopCartLifecycleHooks implements CartLifecycleHooks {
  /// 构造空购物车钩子。
  NoopCartLifecycleHooks() : _badgeCount = ValueNotifier<int>(0);

  final ValueNotifier<int> _badgeCount;

  @override
  ValueListenable<int> get badgeCount => _badgeCount;

  @override
  Future<void> clearLocalCart() async {
    _badgeCount.value = 0;
  }

  @override
  Future<void> refreshIfAuthenticated() async {}
}

/// 默认空认证桥接（在认证模块挂载前维持游客态）。
final class NoopAuthSessionBridge implements AuthSessionBridge {
  /// 构造空认证桥接。
  const NoopAuthSessionBridge();

  @override
  bool get isLoggedIn => false;

  @override
  Future<void> logoutAndClearLocal() async {}

  @override
  Future<void> handleUnauthorizedOrDisabled({int? code}) async {}
}

/// 默认空应用锁桥接。
final class NoopAppLockBridge implements AppLockBridge {
  /// 构造空应用锁桥接。
  const NoopAppLockBridge();

  @override
  Future<void> resetOnLogoutOrStoreSwitch() async {}
}

/// 全应用唯一跨特征无环钩子注册表。
final class SessionHooksRegistry {
  /// 构造注册表（未注入处自动使用空实现）。
  SessionHooksRegistry({
    CartLifecycleHooks? cartHooks,
    AuthSessionBridge? authBridge,
    AppLockBridge? appLockBridge,
  }) : _cartHooks = cartHooks ?? NoopCartLifecycleHooks(),
       _authBridge = authBridge ?? const NoopAuthSessionBridge(),
       _appLockBridge = appLockBridge ?? const NoopAppLockBridge(),
       _badgeProxy = ValueNotifier<int>(0) {
    _attachCartBadgeListener(_cartHooks);
  }

  CartLifecycleHooks _cartHooks;
  AuthSessionBridge _authBridge;
  AppLockBridge _appLockBridge;
  final ValueNotifier<int> _badgeProxy;
  ValueListenable<int>? _activeBadgeSource;

  /// 当前购物车协作钩子。
  CartLifecycleHooks get cart => _cartHooks;

  /// 稳定的购物车角标响应代理（动态替换 [CartLifecycleHooks] 时仍持续向底栏转发）。
  ValueListenable<int> get cartBadgeListenable => _badgeProxy;

  /// 当前认证会话桥接。
  AuthSessionBridge get auth => _authBridge;

  /// 当前应用锁桥接。
  AppLockBridge get appLock => _appLockBridge;

  /// 注册商城购物车钩子实现并立即切换角标监听源。
  void registerCartHooks(CartLifecycleHooks hooks) {
    if (identical(_cartHooks, hooks)) {
      return;
    }
    _detachCartBadgeListener();
    _cartHooks = hooks;
    _attachCartBadgeListener(hooks);
  }

  /// 注册认证会话桥接实现。
  void registerAuthBridge(AuthSessionBridge bridge) {
    _authBridge = bridge;
  }

  /// 注册应用锁桥接实现。
  void registerAppLockBridge(AppLockBridge bridge) {
    _appLockBridge = bridge;
  }

  /// 统一下发登出/切店/注销时的跨模块本地清理序列。
  Future<void> clearAllLocalSessionArtifacts() async {
    await _cartHooks.clearLocalCart();
    await _appLockBridge.resetOnLogoutOrStoreSwitch();
  }

  /// 释放角标代理监听（供容器销毁时可选调用）。
  void dispose() {
    _detachCartBadgeListener();
    _badgeProxy.dispose();
  }

  void _attachCartBadgeListener(CartLifecycleHooks hooks) {
    final source = hooks.badgeCount;
    _activeBadgeSource = source;
    _badgeProxy.value = source.value;
    source.addListener(_syncBadgeValue);
  }

  void _detachCartBadgeListener() {
    _activeBadgeSource?.removeListener(_syncBadgeValue);
    _activeBadgeSource = null;
  }

  void _syncBadgeValue() {
    final source = _activeBadgeSource;
    if (source != null) {
      _badgeProxy.value = source.value;
    }
  }
}
