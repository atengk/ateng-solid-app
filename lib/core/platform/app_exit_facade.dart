/// 应用温和退出门面（Android 使用 `SystemNavigator.pop`，iOS 严格空操作）。
///
/// iOS 审核规范严禁应用主动调用 `exit(0)` 等强制终止进程 API，
/// 因此仅在 Android 隐私门禁拒绝态提供温和退出入口。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/services.dart';

/// 应用温和退出抽象契约。
abstract interface class AppExitFacade {
  /// 当前平台是否允许展示退出应用入口（仅 Android 为 `true`）。
  bool canExit(TargetPlatform platform);

  /// 请求温和退出应用（非 Android 平台严格空操作）。
  Future<void> exitGracefully(TargetPlatform platform);
}

/// 基于 Flutter `SystemNavigator.pop` 的默认实现。
final class SystemAppExitFacade implements AppExitFacade {
  /// 构造默认退出门面。
  const SystemAppExitFacade();

  @override
  bool canExit(TargetPlatform platform) => platform == TargetPlatform.android;

  @override
  Future<void> exitGracefully(TargetPlatform platform) async {
    if (!canExit(platform)) {
      return;
    }
    await SystemNavigator.pop();
  }
}
