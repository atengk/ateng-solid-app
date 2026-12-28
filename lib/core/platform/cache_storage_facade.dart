/// 应用图片与临时缓存统计及安全清理门面。
///
/// 清理范围严格限定为磁盘图片缓存、内存图片缓存与系统临时目录，
/// 严禁触碰 `SharedPreferences` 与 `FlutterSecureStorage`（保留登录态、隐私同意与偏好）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

/// 将字节大小格式化为易读字符串（`B` / `KB` / `MB`）。
String formatCacheBytes(int bytes) {
  final safeBytes = bytes < 0 ? 0 : bytes;
  if (safeBytes < 1024) {
    return '$safeBytes B';
  }
  final kb = safeBytes / 1024.0;
  if (kb < 1024) {
    return '${kb.toStringAsFixed(1)} KB';
  }
  final mb = kb / 1024.0;
  return '${mb.toStringAsFixed(1)} MB';
}

/// 缓存统计与清理抽象契约。
abstract interface class CacheStorageFacade {
  /// 统计当前可安全清理的临时与图片缓存字节总数。
  Future<int> calculateCacheBytes();

  /// 安全清理图片磁盘/内存缓存与系统临时目录。
  Future<void> clearCache();
}

/// 默认基于 `flutter_cache_manager`、`imageCache` 与 `path_provider` 的实现。
final class PluginCacheStorageFacade implements CacheStorageFacade {
  /// 构造缓存门面实例。
  const PluginCacheStorageFacade();

  @override
  Future<int> calculateCacheBytes() async {
    try {
      final tempDir = await getTemporaryDirectory();
      return await _directorySize(tempDir);
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> clearCache() async {
    // 1. 清理磁盘图片缓存。
    try {
      await DefaultCacheManager().emptyCache();
    } catch (_) {
      // 缓存库未初始化或磁盘不可用时忽略，继续清理其余目录。
    }

    // 2. 清理内存图片解码缓存。
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();

    // 3. 清理系统临时目录子文件与子目录（绝不触碰偏好与安全存储）。
    try {
      final tempDir = await getTemporaryDirectory();
      if (!await tempDir.exists()) {
        return;
      }
      await for (final entity in tempDir.list(followLinks: false)) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {
          // 系统锁定的临时文件允许跳过。
        }
      }
    } catch (_) {
      // 读取临时目录失败时保持静默。
    }
  }

  static Future<int> _directorySize(Directory dir) async {
    if (!await dir.exists()) {
      return 0;
    }
    var total = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {
          // 跳过并发删除或不可读文件。
        }
      }
    }
    return total;
  }
}
