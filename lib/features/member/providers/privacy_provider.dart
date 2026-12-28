/// 两阶段隐私冷启动门禁状态机（严格零抢跑）。
///
/// 第一阶段冷启动仅读取普通偏好中的 `privacy_consent_accepted` 布尔标记：
/// - 未同意时停留在 `/privacy-gate`，零安全存储读取、零微信 SDK 注册、零网络请求；
/// - 点击暂不同意进入离线说明态，绝不强制闪退；
/// - 仅在明确同意后触发延迟初始化（安全存储自愈初始化 -> 微信按需懒注册 -> 偏好加载 -> 启动引导）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/platform_providers.dart';
import 'app_version_provider.dart';
import 'auth_session_provider.dart';
import 'preferences_provider.dart';
import 'tenant_boot_provider.dart';

/// 隐私冷启动门禁状态枚举。
enum PrivacyStatus {
  /// 正在读取普通偏好中的同意标记。
  loading,

  /// 待用户首次阅读并确认。
  pending,

  /// 用户已点击暂不同意（停留在离线受控说明页，零网络零 SDK）。
  refused,

  /// 用户已明确同意，允许运行延迟初始化与业务引导。
  accepted,
}

/// 隐私冷启动门禁控制器。
final class PrivacyNotifier extends Notifier<PrivacyStatus> {
  bool _initialLoaded = false;
  bool _deferredInitStarted = false;

  @override
  PrivacyStatus build() => PrivacyStatus.loading;

  /// 执行冷启动第一阶段检查（仅允许读取普通偏好隐私同意标记）。
  Future<void> loadInitial() async {
    if (_initialLoaded) {
      return;
    }
    _initialLoaded = true;
    final accepted = await ref.read(appPreferencesProvider).isPrivacyAccepted();
    if (!accepted) {
      state = PrivacyStatus.pending;
      return;
    }
    state = PrivacyStatus.accepted;
    await _runDeferredInitialization();
  }

  /// 用户点击“同意并继续”或“重新阅读并同意”。
  Future<void> accept() async {
    await ref.read(appPreferencesProvider).setPrivacyAccepted(true);
    state = PrivacyStatus.accepted;
    await _runDeferredInitialization();
  }

  /// 用户点击“暂不同意”（绝不退出进程，保持零网络零 SDK 离线说明态）。
  void refuse() {
    state = PrivacyStatus.refused;
  }

  /// 隐私同意后按序执行延迟初始化（幂等保护，避免重复初始化）。
  Future<void> _runDeferredInitialization() async {
    if (_deferredInitStarted) {
      return;
    }
    _deferredInitStarted = true;

    // 1. 初始化双端自愈安全存储（含 iOS 卸载重装首次启动残留 Keychain 令牌清理）。
    await ref.read(secureTokenStorageProvider).initializeAfterPrivacyConsent();

    // 2. 仅当编译期配置了微信开放平台 AppID 时执行按需懒注册。
    final env = ref.read(appEnvProvider);
    if (env.hasWechatConfig) {
      try {
        await ref.read(wechatAuthFacadeProvider).registerIfConfigured(env: env);
      } on PlatformUnavailableException {
        // 开放平台参数缺失或原生通道异常时优雅降级，不阻断主启动流程。
      }
    }

    // 3. 加载非敏感外观与语言偏好并同步至请求头上下文。
    await ref.read(preferencesProvider.notifier).load();

    // 4. 发起门店启动引导配置拉取。
    await ref.read(tenantBootProvider.notifier).bootstrap();

    // 5. 引导就绪后按需恢复既有安全存储会话令牌（隐私同意前绝不执行）。
    if (ref.read(tenantBootProvider).status == BootStatus.ready) {
      await ref.read(authSessionProvider.notifier).restoreSessionIfPresent();
    }

    // 6. 异步触发三态版本检查（不阻塞启动，失败零阻断）。
    unawaited(ref.read(appVersionProvider.notifier).checkOnColdStart());
  }
}

/// 隐私门禁状态提供者。
final privacyProvider = NotifierProvider<PrivacyNotifier, PrivacyStatus>(
  PrivacyNotifier.new,
);
