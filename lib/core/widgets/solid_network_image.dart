/// 通用网络图片组件（封装相对媒体拼接、去签名稳定缓存键与内存缩放限制）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../network/api_client.dart';
import '../theme/solid_theme_tokens.dart';

/// 封装后的通用网络图片展示组件。
class SolidNetworkImage extends StatelessWidget {
  /// 构造网络图片组件。
  const SolidNetworkImage({
    super.key,
    required this.url,
    required this.baseUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.memCacheWidth = 720,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  });

  /// 后端返回的相对路径或完整 HTTPS 地址。
  final String url;

  /// 当前生效的后端基础地址（用于拼接相对媒体路径）。
  final String baseUrl;

  /// 目标宽度。
  final double? width;

  /// 目标高度。
  final double? height;

  /// 图片填充方式。
  final BoxFit fit;

  /// 解码内存缩放宽度限制（默认 `720`；大图画廊可传更高值或 `null` 保留高清分辨率）。
  final int? memCacheWidth;

  /// 圆角裁切。
  final BorderRadius? borderRadius;

  /// 加载中占位组件。
  final Widget? placeholder;

  /// 失败或空地址兜底组件。
  final Widget? errorWidget;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiClient.resolveMediaUrl(url, baseUrl: baseUrl);
    final tokens = context.solidTokens;
    final fallback =
        errorWidget ??
        Container(
          width: width,
          height: height,
          color: tokens.bgCanvas,
          alignment: Alignment.center,
          child: Icon(
            Icons.image_not_supported_outlined,
            size: 20,
            color: tokens.textSecondary,
          ),
        );

    if (resolvedUrl.isEmpty) {
      return _clip(fallback);
    }

    final cacheKey = ApiClient.stableMediaCacheKey(resolvedUrl);
    final image = CachedNetworkImage(
      imageUrl: resolvedUrl,
      cacheKey: cacheKey.isEmpty ? null : cacheKey,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: memCacheWidth,
      placeholder: (context, _) =>
          placeholder ??
          Container(width: width, height: height, color: tokens.bgCanvas),
      errorWidget: (context, _, _) => fallback,
    );
    return _clip(image);
  }

  Widget _clip(Widget child) {
    final radius = borderRadius;
    if (radius == null) {
      return child;
    }
    return ClipRRect(borderRadius: radius, child: child);
  }
}
