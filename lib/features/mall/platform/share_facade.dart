/// 系统原生分享门面（基于 `share_plus` v13，强制校验非空 iPad 锚点矩形）。
///
/// 零第三方分享 SDK 隐私负担；iPad 及 App Store 审核兼容模式要求必须提供
/// 非零尺寸的 `sharePositionOrigin` 矩形，否则调用原生弹窗会直接崩溃。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/brand_config.dart';
import '../../../core/platform/platform_exceptions.dart';

/// 系统原生分享载荷值对象。
final class SharePayload {
  /// 构造分享载荷并强制校验 [sharePositionOrigin] 为正宽高矩形。
  SharePayload({
    required this.text,
    this.subject,
    required this.sharePositionOrigin,
  }) {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', '分享内容不能为空');
    }
    if (sharePositionOrigin.width <= 0 || sharePositionOrigin.height <= 0) {
      throw ArgumentError.value(
        sharePositionOrigin,
        'sharePositionOrigin',
        '必须提供宽高均大于 0 的锚点矩形以兼容 iPad 弹窗',
      );
    }
  }

  /// 分享正文（包含商品标题、价格与入口链接）。
  final String text;

  /// 可选分享标题（用于邮件或部分系统接收端）。
  final String? subject;

  /// 触发按钮在屏幕坐标系下的锚点矩形。
  final Rect sharePositionOrigin;
}

/// 构造商品分享文本与入口链接（未配置 `DEEP_LINK_HOST` 时回落自定义 Scheme，绝不伪造域名）。
String buildProductShareText({
  required String spuId,
  required String spuName,
  required String priceText,
  required String tenantId,
  required String deepLinkHost,
  String? customScheme,
}) {
  final cleanSpuId = spuId.trim();
  final cleanTenant = tenantId.trim();
  final cleanHost = _normalizeHost(deepLinkHost);
  final query = cleanTenant.isEmpty ? null : <String, String>{'t': cleanTenant};

  final Uri linkUri;
  if (cleanHost.isNotEmpty) {
    linkUri = Uri(
      scheme: 'https',
      host: cleanHost,
      path: '/product/$cleanSpuId',
      queryParameters: query,
    );
  } else {
    final trimmedScheme = (customScheme ?? '').trim();
    final resolvedScheme = trimmedScheme.isEmpty
        ? BrandConfig.current.urlScheme
        : trimmedScheme;
    linkUri = Uri(
      scheme: resolvedScheme,
      host: 'product',
      path: '/$cleanSpuId',
      queryParameters: query,
    );
  }

  final namePart = spuName.trim();
  final pricePart = priceText.trim();
  final buffer = StringBuffer();
  if (namePart.isNotEmpty) {
    buffer.write(namePart);
  }
  if (pricePart.isNotEmpty) {
    if (buffer.isNotEmpty) {
      buffer.write(' ');
    }
    buffer.write(pricePart);
  }
  if (buffer.isNotEmpty) {
    buffer.write('\n');
  }
  buffer.write(linkUri.toString());
  return buffer.toString();
}

/// 从触发按钮的 [BuildContext] 计算安全的非零全局锚点矩形（兼容 iPad 弹出层）。
Rect resolveShareOrigin(BuildContext context) {
  final renderObject = context.findRenderObject();
  if (renderObject is RenderBox && renderObject.hasSize) {
    final size = renderObject.size;
    if (size.width > 0 && size.height > 0) {
      return renderObject.localToGlobal(Offset.zero) & size;
    }
  }
  return const Rect.fromLTWH(0, 0, 1, 1);
}

String _normalizeHost(String rawHost) {
  var host = rawHost.trim();
  if (host.isEmpty) {
    return '';
  }
  if (host.startsWith('https://') || host.startsWith('http://')) {
    final uri = Uri.tryParse(host);
    host = uri?.host ?? '';
  }
  final slashIndex = host.indexOf('/');
  if (slashIndex >= 0) {
    host = host.substring(0, slashIndex);
  }
  return host.trim().toLowerCase();
}

/// 系统原生分享门面抽象契约。
abstract interface class ShareFacade {
  /// 调起系统原生分享面板（返回是否完成分享动作）。
  Future<bool> share(SharePayload payload);
}

/// 基于 `share_plus` v13 的默认系统分享门面实现。
final class SharePlusFacade implements ShareFacade {
  /// 构造系统分享门面实现。
  SharePlusFacade({SharePlus? sharePlus})
    : _sharePlus = sharePlus ?? SharePlus.instance;

  final SharePlus _sharePlus;

  @override
  Future<bool> share(SharePayload payload) async {
    try {
      final result = await _sharePlus.share(
        ShareParams(
          text: payload.text,
          subject: payload.subject,
          sharePositionOrigin: payload.sharePositionOrigin,
        ),
      );
      return result.status == ShareResultStatus.success;
    } on PlatformException catch (error) {
      throw PlatformUnavailableException(
        feature: 'system_share',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message ?? error.code,
      );
    }
  }
}
