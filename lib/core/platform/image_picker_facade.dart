/// 通用选图与原生压缩门面（封装 `image_picker`，零宽泛相册读取权限）。
///
/// 通过系统原生 `maxWidth/maxHeight/imageQuality` 完成 iOS `HEIC -> JPEG` 转换与
/// Android 13+ 系统 Photo Picker 缩放压缩；分别服务会员头像（`<= 2MB`）与
/// 售后凭证多图选择（最多 6 张、单张 `<= 5MB`）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'platform_exceptions.dart';

/// 客户端头像上传体积硬上限（2MB）。
const int maxAvatarBytes = 2 * 1024 * 1024;

/// 售后凭证单张图片体积硬上限（5MB）。
const int maxEvidenceBytes = 5 * 1024 * 1024;

/// 售后凭证最大上传张数。
const int maxEvidenceCount = 6;

/// 售后凭证允许的图片扩展名集合（对齐后端魔数校验白名单）。
const Set<String> allowedEvidenceExtensions = <String>{
  'jpg',
  'jpeg',
  'png',
  'webp',
};

/// 售后凭证客户端前置校验错误枚举。
enum EvidenceImageValidationError {
  /// 文件内容为空。
  emptyFile,

  /// 文件格式或扩展名不在允许白名单内。
  unsupportedFormat,

  /// 文件体积超出 `5MB` 上限。
  fileTooLarge,
}

/// 选图完成后的内存图片载荷值对象。
final class PickedImageFile {
  /// 构造已选图片载荷。
  const PickedImageFile({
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

/// 兼容既有头像上传调用方的语义别名。
typedef PickedAvatarImage = PickedImageFile;

/// 校验单张售后凭证图片是否符合空文件、格式白名单与 `<= 5MB` 上限。
///
/// 合法时返回 `null`，不合法时返回具体错误分类。
EvidenceImageValidationError? validateEvidenceImage(PickedImageFile image) {
  if (image.bytes.isEmpty) {
    return EvidenceImageValidationError.emptyFile;
  }
  if (image.bytes.length > maxEvidenceBytes) {
    return EvidenceImageValidationError.fileTooLarge;
  }
  final ext = _extractExtension(image.filename);
  final normalizedMime = image.contentType.trim().toLowerCase();
  final mimeAllowed =
      normalizedMime == 'image/jpeg' ||
      normalizedMime == 'image/jpg' ||
      normalizedMime == 'image/png' ||
      normalizedMime == 'image/webp';
  final extAllowed = allowedEvidenceExtensions.contains(ext);
  if (!extAllowed && !mimeAllowed) {
    return EvidenceImageValidationError.unsupportedFormat;
  }
  if (ext.isNotEmpty && !extAllowed) {
    return EvidenceImageValidationError.unsupportedFormat;
  }
  return null;
}

/// 选图原生门面抽象契约。
abstract interface class ImagePickerFacade {
  /// 从相册或相机选择单张头像（用户取消返回 `null`）。
  Future<PickedAvatarImage?> pickAvatar({required ImageSource source});

  /// 从相册或相机选择售后凭证图片（最多返回 [remainingSlots] 张，取消返回空列表）。
  Future<List<PickedImageFile>> pickEvidenceImages({
    required ImageSource source,
    required int remainingSlots,
  });
}

/// 基于 `image_picker` v1 的默认实现。
final class PluginImagePickerFacade implements ImagePickerFacade {
  /// 构造默认选图门面。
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
      return await _toPickedImage(file, fallbackFilename: 'avatar.jpg');
    } on PlatformException catch (error) {
      throw PlatformUnavailableException(
        feature: 'image_picker',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message ?? error.code,
      );
    }
  }

  @override
  Future<List<PickedImageFile>> pickEvidenceImages({
    required ImageSource source,
    required int remainingSlots,
  }) async {
    if (remainingSlots <= 0) {
      return const <PickedImageFile>[];
    }
    final clampedLimit = remainingSlots > maxEvidenceCount
        ? maxEvidenceCount
        : remainingSlots;
    try {
      if (source == ImageSource.gallery && clampedLimit > 1) {
        final files = await _picker.pickMultiImage(
          limit: clampedLimit,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
          requestFullMetadata: false,
        );
        if (files.isEmpty) {
          return const <PickedImageFile>[];
        }
        final selected = files.take(clampedLimit);
        final results = <PickedImageFile>[];
        var index = 1;
        for (final file in selected) {
          results.add(
            await _toPickedImage(file, fallbackFilename: 'evidence_$index.jpg'),
          );
          index++;
        }
        return results;
      }

      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null) {
        return const <PickedImageFile>[];
      }
      return <PickedImageFile>[
        await _toPickedImage(file, fallbackFilename: 'evidence.jpg'),
      ];
    } on PlatformException catch (error) {
      throw PlatformUnavailableException(
        feature: 'image_picker',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message ?? error.code,
      );
    }
  }

  Future<PickedImageFile> _toPickedImage(
    XFile file, {
    required String fallbackFilename,
  }) async {
    final bytes = await file.readAsBytes();
    final filename = file.name.trim().isEmpty
        ? fallbackFilename
        : file.name.trim();
    final contentType = _inferContentType(filename, file.mimeType);
    final normalizedName = _normalizeHeicFilename(filename, contentType);
    return PickedImageFile(
      bytes: bytes,
      filename: normalizedName,
      contentType: contentType,
    );
  }

  static String _normalizeHeicFilename(String filename, String contentType) {
    final ext = _extractExtension(filename);
    if ((ext == 'heic' || ext == 'heif') && contentType == 'image/jpeg') {
      final dotIndex = filename.lastIndexOf('.');
      return '${filename.substring(0, dotIndex)}.jpg';
    }
    return filename;
  }

  static String _inferContentType(String filename, String? mimeType) {
    final normalizedMime = mimeType?.trim().toLowerCase() ?? '';
    if (normalizedMime == 'image/jpeg' ||
        normalizedMime == 'image/jpg' ||
        normalizedMime == 'image/png' ||
        normalizedMime == 'image/webp') {
      return normalizedMime == 'image/jpg' ? 'image/jpeg' : normalizedMime;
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

String _extractExtension(String filename) {
  final trimmed = filename.trim().toLowerCase();
  final dotIndex = trimmed.lastIndexOf('.');
  if (dotIndex < 0 || dotIndex == trimmed.length - 1) {
    return '';
  }
  return trimmed.substring(dotIndex + 1);
}
