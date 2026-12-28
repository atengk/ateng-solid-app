/// 微信开放平台移动应用门面（严格遵循隐私同意后按需懒注册）。
///
/// 在未获得隐私同意或编译期未注入 `WECHAT_APP_ID` 时，绝不触发 `Fluwx.registerApi`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:fluwx/fluwx.dart';

import '../config/app_env.dart';
import 'platform_exceptions.dart';

/// 微信原生能力门面抽象契约。
abstract interface class WechatAuthFacade {
  /// 是否已完成当前会话内的微信 SDK 注册。
  bool get isRegistered;

  /// 在隐私政策同意后按需注册微信开放平台移动应用。
  ///
  /// 返回 `true` 表示注册成功；配置留空或隐私未同意时抛出 [PlatformUnavailableException]。
  Future<bool> registerIfConfigured({required AppEnv env});
}

/// 基于 `fluwx` v6 的默认微信门面实现。
final class FluwxWechatAuthFacade implements WechatAuthFacade {
  /// 构造微信门面实现。
  FluwxWechatAuthFacade({Fluwx? fluwx}) : _fluwx = fluwx ?? Fluwx();

  final Fluwx _fluwx;
  bool _registered = false;

  @override
  bool get isRegistered => _registered;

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
}
