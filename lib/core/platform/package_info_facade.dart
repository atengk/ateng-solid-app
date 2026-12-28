/// 应用版本与构建号门面（封装 `package_info_plus` 以便离线单测替换）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:package_info_plus/package_info_plus.dart';

import '../config/brand_config.dart';

/// 应用安装包版本信息值对象。
final class AppPackageInfo {
  /// 构造版本信息值对象。
  const AppPackageInfo({
    required this.appName,
    required this.packageName,
    required this.version,
    required this.buildNumber,
  });

  /// 应用展示名称。
  final String appName;

  /// 应用包名或 Bundle ID。
  final String packageName;

  /// 语义版本号（如 `1.0.0`）。
  final String version;

  /// 递增构建号字符串（如 `1`）。
  final String buildNumber;

  /// 写入请求头 `X-App-Version` 的标准格式（`<version>+<buildNumber>`）。
  String get headerVersion =>
      buildNumber.trim().isEmpty ? version.trim() : '$version+$buildNumber';

  /// 默认兜底版本信息（读取原生通道失败时使用）。
  static final AppPackageInfo fallback = AppPackageInfo(
    appName: BrandConfig.current.appTitle,
    packageName: BrandConfig.current.defaultPackageName,
    version: '1.0.0',
    buildNumber: '1',
  );
}

/// 安装包版本信息读取门面契约。
abstract interface class PackageInfoFacade {
  /// 读取当前应用版本与构建号。
  Future<AppPackageInfo> load();
}

/// 基于 `package_info_plus` 的默认实现（带内存缓存与异常回落）。
final class PluginPackageInfoFacade implements PackageInfoFacade {
  /// 构造默认版本读取门面。
  PluginPackageInfoFacade();

  AppPackageInfo? _cached;

  @override
  Future<AppPackageInfo> load() async {
    final cached = _cached;
    if (cached != null) {
      return cached;
    }
    try {
      final info = await PackageInfo.fromPlatform();
      final result = AppPackageInfo(
        appName: info.appName,
        packageName: info.packageName,
        version: info.version,
        buildNumber: info.buildNumber,
      );
      _cached = result;
      return result;
    } catch (_) {
      return AppPackageInfo.fallback;
    }
  }
}
