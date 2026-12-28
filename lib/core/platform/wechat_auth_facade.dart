/// 微信开放平台移动应用门面（严格遵循隐私同意后按需懒注册与授权码获取）。
///
/// 在未获得隐私同意或编译期未注入 `WECHAT_APP_ID` 时，绝不触发 `Fluwx.registerApi`；
/// 未配置、未安装、用户取消与原生异常统一映射为 [PlatformUnavailableException]。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:fluwx/fluwx.dart';

import '../config/app_env.dart';
import '../config/brand_config.dart';
import 'platform_exceptions.dart';

/// 微信原生能力门面抽象契约。
abstract interface class WechatAuthFacade {
  /// 是否已完成当前会话内的微信 SDK 注册。
  bool get isRegistered;

  /// 共享的底层 [Fluwx] 实例（供商城支付门面复用注册态，测试 Fake 返回 `null`）。
  Fluwx? get sharedClient;

  /// 在隐私政策同意后按需注册微信开放平台移动应用。
  ///
  /// 返回 `true` 表示注册成功；配置留空或隐私未同意时抛出 [PlatformUnavailableException]。
  Future<bool> registerIfConfigured({required AppEnv env});

  /// 发起微信 App 授权并等待一次性授权码 `code`。
  Future<String> requestAuthCode({required AppEnv env});
}

/// 基于 `fluwx` v6 的默认微信门面实现。
final class FluwxWechatAuthFacade implements WechatAuthFacade {
  /// 构造微信门面实现。
  FluwxWechatAuthFacade({Fluwx? fluwx}) : _fluwx = fluwx ?? Fluwx();

  final Fluwx _fluwx;
  bool _registered = false;

  static const Duration _authTimeout = Duration(seconds: 90);
  static const int _wxErrCodeUserCancel = -2;

  @override
  bool get isRegistered => _registered;

  @override
  Fluwx get sharedClient => _fluwx;

  @override
  Future<bool> registerIfConfigured({required AppEnv env}) async {
    if (!env.hasWechatConfig) {
      throw const PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: PlatformUnavailableReason.missingConfig,
        detail: 'WECHAT_APP_ID is empty',
      );
    }
    if (_registered) {
      return true;
    }
    final universalLink = env.wechatUniversalLink.trim();
    try {
      final result = await _fluwx.registerApi(
        appId: env.wechatAppId,
        doOnAndroid: true,
        doOnIOS: universalLink.isNotEmpty,
        universalLink: universalLink.isEmpty ? null : universalLink,
      );
      _registered = result;
      return result;
    } catch (error) {
      throw PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.toString(),
      );
    }
  }

  @override
  Future<String> requestAuthCode({required AppEnv env}) async {
    final registered = await registerIfConfigured(env: env);
    if (!registered) {
      throw const PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: PlatformUnavailableReason.pluginError,
        detail: 'WeChat SDK registration returned false',
      );
    }

    final installed = await _fluwx.isWeChatInstalled;
    if (!installed) {
      throw const PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: PlatformUnavailableReason.appNotInstalled,
        detail: 'WeChat app is not installed',
      );
    }

    final completer = Completer<String>();
    final subscription = _fluwx.addSubscriber((response) {
      if (response is! WeChatAuthResponse || completer.isCompleted) {
        return;
      }
      final code = response.code?.trim() ?? '';
      if (response.isSuccessful && code.isNotEmpty) {
        completer.complete(code);
        return;
      }
      if (response.errCode == _wxErrCodeUserCancel) {
        completer.completeError(
          const PlatformUnavailableException(
            feature: 'wechat_sdk',
            reason: PlatformUnavailableReason.userCancelled,
            detail: 'User cancelled WeChat authorization',
          ),
        );
        return;
      }
      completer.completeError(
        PlatformUnavailableException(
          feature: 'wechat_sdk',
          reason: PlatformUnavailableReason.pluginError,
          detail: response.errStr ?? 'errCode=${response.errCode}',
        ),
      );
    });

    try {
      final launched = await _fluwx.authBy(
        which: NormalAuth(
          scope: 'snsapi_userinfo',
          state: BrandConfig.current.storageKey('auth'),
        ),
      );
      if (!launched) {
        throw const PlatformUnavailableException(
          feature: 'wechat_sdk',
          reason: PlatformUnavailableReason.pluginError,
          detail: 'Failed to launch WeChat auth',
        );
      }
      return await completer.future.timeout(
        _authTimeout,
        onTimeout: () => throw const PlatformUnavailableException(
          feature: 'wechat_sdk',
          reason: PlatformUnavailableReason.pluginError,
          detail: 'WeChat authorization timed out',
        ),
      );
    } finally {
      subscription.cancel();
    }
  }
}
