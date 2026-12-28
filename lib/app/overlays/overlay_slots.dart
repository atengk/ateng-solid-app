/// 四级全局覆层宿主附属槽位状态（为下游生物识别锁与版本强更预留无环插槽）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 生物识别应用锁激活状态控制器（下游安全中心切片接入）。
final class BiometricLockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// 锁定应用。
  void lock() => state = true;

  /// 解锁应用。
  void unlock() => state = false;
}

/// 生物识别应用锁激活状态提供者（默认关闭）。
final biometricLockedProvider = NotifierProvider<BiometricLockNotifier, bool>(
  BiometricLockNotifier.new,
);

/// 强制版本更新覆层描述模型（下游版本检测切片接入）。
final class ForceUpdateOverlayState {
  /// 构造强更覆层描述。
  const ForceUpdateOverlayState({
    required this.latestVersion,
    required this.message,
    this.storeUrl,
  });

  /// 最新目标版本号。
  final String latestVersion;

  /// 强制更新说明文案。
  final String message;

  /// 应用商店或下载跳转链接。
  final String? storeUrl;
}

/// 强制版本更新覆层状态控制器。
final class ForceUpdateOverlayNotifier
    extends Notifier<ForceUpdateOverlayState?> {
  @override
  ForceUpdateOverlayState? build() => null;

  /// 显示强制更新覆层。
  void show(ForceUpdateOverlayState overlay) => state = overlay;

  /// 清除强制更新覆层。
  void clear() => state = null;
}

/// 强制版本更新覆层状态提供者（默认无覆层）。
final forceUpdateOverlayStateProvider =
    NotifierProvider<ForceUpdateOverlayNotifier, ForceUpdateOverlayState?>(
      ForceUpdateOverlayNotifier.new,
    );
