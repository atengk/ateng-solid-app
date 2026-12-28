/// 头像选图与原生压缩门面（封装 `image_picker`，零宽泛相册读取权限）。
///
/// 通过系统原生 `maxWidth/maxHeight/imageQuality` 完成 iOS `HEIC -> JPEG` 转换与
/// Android 缩放压缩，上层叠加 `<= 2MB` 前置校验守卫。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'platform_exceptions.dart';

/// 客户端头像上传体积硬上限（2MB）。
const int maxAvatarBytes = 2 * 1024 * 1024;

/// 选图完成后的内存图片载荷值对象。
final class PickedAvatarImage {
  /// 构造已选头像图片载荷。
  const PickedAvatarImage({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  /// 压缩后的图片二进制字节。
  final Uint8List bytes;

  /// 上传文件名（含扩展名）。
  final String filename;

  /// MIME 内容类型（如 `image/jpeg`）。
  final String contentType;
}

/// 头像选图原生门面抽象契约。
abstract interface class ImagePickerFacade {
  /// 从相册或相机选择单张头像（用户取消返回 `null`）。
  Future<PickedAvatarImage?> pickAvatar({required ImageSource source});
}

/// 基于 `image_picker` v1 的默认实现。
final class PluginImagePickerFacade implements ImagePickerFacade {
  /// 构造默认头像选图门面。
  PluginImagePickerFacade({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedAvatarImage?> pickAvatar({required ImageSource source}) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null) {
        return null;
      }
      final bytes = await file.readAsBytes();
      final filename = file.name.trim().isEmpty
          ? 'avatar.jpg'
          : file.name.trim();
      return PickedAvatarImage(
        bytes: bytes,
        filename: filename,
        contentType: _inferContentType(filename, file.mimeType),
      );
    } on PlatformException catch (error) {
      throw PlatformUnavailableException(
        feature: 'image_picker',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message ?? error.code,
      );
    }
  }

  static String _inferContentType(String filename, String? mimeType) {
    final normalizedMime = mimeType?.trim().toLowerCase() ?? '';
    if (normalizedMime.startsWith('image/')) {
      return normalizedMime;
    }
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}
