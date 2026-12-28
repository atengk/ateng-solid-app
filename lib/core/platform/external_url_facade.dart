/// 系统外部链接跳转门面（封装 `url_launcher`，严禁应用内私自下载覆盖安装 APK）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:url_launcher/url_launcher.dart';

/// 外部链接打开抽象契约。
abstract interface class ExternalUrlFacade {
  /// 使用系统外部应用或浏览器打开目标链接（仅放行合规 Scheme）。
  Future<bool> openExternalUrl(String rawUrl);
}

/// 基于 `url_launcher` 的默认实现。
final class PluginExternalUrlFacade implements ExternalUrlFacade {
  /// 构造默认外链跳转门面。
  const PluginExternalUrlFacade();

  static const Set<String> _allowedSchemes = <String>{
    'https',
    'http',
    'market',
    'itms-apps',
  };

  @override
  Future<bool> openExternalUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !_allowedSchemes.contains(uri.scheme.toLowerCase())) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
