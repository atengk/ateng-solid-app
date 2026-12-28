/// 编译期环境注入配置（经 `--dart-define-from-file=config/dart_defines.local.json` 传入）。
///
/// 严格锁定零密钥 6 键模板，真实域名与开放平台标识严禁硬编码入库。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/foundation.dart';

/// 原生 App 编译期环境配置不可变模型。
final class AppEnv {
  /// 构造显式环境配置实例（便于离线测试直接注入）。
  const AppEnv({
    required this.apiBaseUrl,
    required this.clientAppId,
    required this.clientChannel,
    required this.wechatAppId,
    required this.wechatUniversalLink,
    required this.deepLinkHost,
  });

  /// 后端入口基础地址（留空时仅允许在非 Release 构建回落至本地模拟器回环地址）。
  final String apiBaseUrl;

  /// 独立品牌或平台聚合客户端应用标识（对应请求头 `X-Client-App-Id`）。
  final String clientAppId;

  /// 客户端渠道标识（对应请求头 `X-Client-Channel`，默认 `MOBILE_APP`）。
  final String clientChannel;

  /// 微信开放平台移动应用 AppID（留空时跳过懒注册并优雅降级）。
  final String wechatAppId;

  /// iOS 微信跳转所需的 HTTPS Universal Link（留空时优雅降级）。
  final String wechatUniversalLink;

  /// App Links / Universal Links 信任 HTTPS 域名白名单。
  final String deepLinkHost;

  /// 默认客户端渠道标识常量。
  static const String defaultClientChannel = 'MOBILE_APP';

  /// Android 模拟器访问宿主机回环默认后端入口。
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:28100';

  /// iOS 模拟器访问宿主机回环默认后端入口。
  static const String iosSimulatorBaseUrl = 'http://127.0.0.1:28100';

  /// 从编译期 `--dart-define` 读取当前应用环境配置。
  factory AppEnv.fromEnvironment() {
    const rawChannel = String.fromEnvironment(
      'CLIENT_CHANNEL',
      defaultValue: defaultClientChannel,
    );
    return AppEnv(
      apiBaseUrl: const String.fromEnvironment('API_BASE_URL').trim(),
      clientAppId: const String.fromEnvironment('CLIENT_APP_ID').trim(),
      clientChannel: rawChannel.trim().isEmpty
          ? defaultClientChannel
          : rawChannel.trim(),
      wechatAppId: const String.fromEnvironment('WECHAT_APP_ID').trim(),
      wechatUniversalLink: const String.fromEnvironment('WECHAT_UNIVERSAL_LINK')
          .trim(),
      deepLinkHost: const String.fromEnvironment('DEEP_LINK_HOST').trim(),
    );
  }

  /// 是否已配置微信开放平台移动应用登录/支付所需的基础参数。
  bool get hasWechatConfig => wechatAppId.isNotEmpty;

  /// 解析当前运行平台下生效的后端基础地址（去除末尾斜杠）。
  ///
  /// 非 Release 构建且未显式传入 `API_BASE_URL` 时，自动按平台回落至本地模拟器回环地址；
  /// Release 构建留空则返回空字符串，由上层启动兜底界面给出明确配置提示。
  String resolveEffectiveApiBaseUrl({
    required TargetPlatform platform,
    required bool isReleaseMode,
  }) {
    final normalized = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.isNotEmpty) {
      return normalized;
    }
    if (isReleaseMode) {
      return '';
    }
    return switch (platform) {
      TargetPlatform.android => androidEmulatorBaseUrl,
      _ => iosSimulatorBaseUrl,
    };
  }
}
