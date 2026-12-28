/// 三态版本更新检查控制器（冷启动异步无阻断 + 可选更新每日同版节流）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/overlays/overlay_slots.dart';
import '../../../core/platform/platform_providers.dart';
import '../data/app_version_models.dart';
import '../data/member_api.dart';
import 'app_lock_provider.dart';

/// 构造可选更新每日同版提示戳记（格式：`YYYY-MM-DD:<versionCode>`）。
String formatLocalDateStamp(DateTime now, int versionCode) {
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d:$versionCode';
}

/// 版本更新不可变状态快照。
final class AppVersionState {
  /// 构造版本更新状态。
  const AppVersionState({
    this.checking = false,
    this.result,
    this.showOptionalPrompt = false,
    this.lastError,
  });

  /// 是否正在请求版本检查接口。
  final bool checking;

  /// 最近一次成功获取的版本检查结果。
  final AppVersionCheckResult? result;

  /// 当前是否应弹出可选更新弱提示卡片。
  final bool showOptionalPrompt;

  /// 最近一次手动检查失败提示。
  final String? lastError;

  /// 是否处于强制更新阻断态。
  bool get isForceUpdate => result?.isForce ?? false;

  /// 设置页与我的页是否常驻可选更新红点。
  bool get hasOptionalUpdateBadge => result?.isOptional ?? false;

  /// 复制并更新字段。
  AppVersionState copyWith({
    bool? checking,
    AppVersionCheckResult? result,
    bool? showOptionalPrompt,
    String? lastError,
    bool clearError = false,
  }) {
    return AppVersionState(
      checking: checking ?? this.checking,
      result: result ?? this.result,
      showOptionalPrompt: showOptionalPrompt ?? this.showOptionalPrompt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// 三态版本更新状态控制器。
final class AppVersionNotifier extends Notifier<AppVersionState> {
  @override
  AppVersionState build() => const AppVersionState();

  /// 冷启动异步触发版本检查（超时或任何异常绝不阻断正常使用）。
  Future<void> checkOnColdStart() async {
    try {
      await check(manual: false);
    } catch (_) {
      // 冷启动静默兜底，绝不抛出未捕获异常或打扰用户。
    }
  }

  /// 执行一次三态版本检查。
  Future<AppVersionCheckResult?> check({bool manual = false}) async {
    state = state.copyWith(checking: true, clearError: true);
    try {
      final pkg = await ref.read(packageInfoFacadeProvider).load();
      final rawBuild = int.tryParse(pkg.buildNumber.trim());
      final versionCode = (rawBuild != null && rawBuild > 0) ? rawBuild : 1;
      final platformHeader =
          ref.read(targetPlatformProvider) == TargetPlatform.iOS
          ? 'IOS'
          : 'ANDROID';

      final result = await ref
          .read(memberApiProvider)
          .checkAppVersion(platform: platformHeader, versionCode: versionCode);

      if (result.isForce) {
        ref
            .read(forceUpdateOverlayStateProvider.notifier)
            .show(
              ForceUpdateOverlayState(
                latestVersion: result.latestVersionName ?? '',
                message: result.updateLog ?? '',
                storeUrl: result.downloadUrl,
              ),
            );
        state = AppVersionState(
          checking: false,
          result: result,
          showOptionalPrompt: false,
        );
        return result;
      }

      ref.read(forceUpdateOverlayStateProvider.notifier).clear();

      if (result.isOptional) {
        final targetCode = result.latestVersionCode ?? 0;
        final stamp = formatLocalDateStamp(
          ref.read(clockProvider)(),
          targetCode,
        );
        final prefs = ref.read(appPreferencesProvider);
        final savedStamp = await prefs.getOptionalUpdatePromptStamp();
        final shouldPrompt = manual || savedStamp != stamp;
        if (shouldPrompt) {
          await prefs.setOptionalUpdatePromptStamp(stamp);
        }
        state = AppVersionState(
          checking: false,
          result: result,
          showOptionalPrompt: shouldPrompt,
        );
        return result;
      }

      state = AppVersionState(
        checking: false,
        result: result,
        showOptionalPrompt: false,
      );
      return result;
    } catch (error) {
      state = state.copyWith(
        checking: false,
        lastError: error.toString(),
        showOptionalPrompt: false,
      );
      return null;
    }
  }

  /// 关闭可选更新弱提示卡片（保留设置页常驻红点）。
  void dismissOptionalPrompt() {
    if (state.showOptionalPrompt) {
      state = state.copyWith(showOptionalPrompt: false);
    }
  }

  /// 经系统外部链接前往应用商店或官方升级页（严禁应用内下载安装 APK）。
  Future<bool> openUpdateUrl([String? urlOverride]) async {
    final target = (urlOverride ?? state.result?.downloadUrl ?? '').trim();
    if (target.isEmpty) {
      return false;
    }
    return ref
        .read(appLockProvider.notifier)
        .runSuspended(
          () => ref.read(externalUrlFacadeProvider).openExternalUrl(target),
        );
  }
}

/// 三态版本更新状态提供者。
final appVersionProvider =
    NotifierProvider<AppVersionNotifier, AppVersionState>(
      AppVersionNotifier.new,
    );
