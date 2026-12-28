/// 统一运行时权限门面（封装 `permission_handler`，隔离测试与原生通道）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:permission_handler/permission_handler.dart';

/// 规范化后的应用权限状态枚举。
enum AppPermissionStatus {
  /// 已授予（含 iOS 受限或临时授权）。
  granted,

  /// 尚未授予或本次被临时拒绝。
  denied,

  /// 已被用户永久拒绝（需引导跳转系统设置开启，禁止循环弹窗索权）。
  permanentlyDenied,

  /// 受系统家长控制或策略限制。
  restricted,
}

/// 运行时权限抽象服务契约。
abstract interface class PermissionService {
  /// 查询当前相机权限状态（不触发系统弹窗）。
  Future<AppPermissionStatus> checkCameraStatus();

  /// 向系统发起相机权限申请（须在前置业务用途说明后调用）。
  Future<AppPermissionStatus> requestCameraPermission();

  /// 打开当前应用在操作系统中的权限设置页。
  Future<bool> openSystemSettings();
}

/// 基于 `permission_handler` 的默认权限服务实现。
final class PluginPermissionService implements PermissionService {
  /// 构造默认权限服务。
  const PluginPermissionService();

  @override
  Future<AppPermissionStatus> checkCameraStatus() async {
    try {
      final status = await Permission.camera.status;
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionStatus.denied;
    }
  }

  @override
  Future<AppPermissionStatus> requestCameraPermission() async {
    try {
      final status = await Permission.camera.request();
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionStatus.denied;
    }
  }

  @override
  Future<bool> openSystemSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  static AppPermissionStatus _mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return AppPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied) {
      return AppPermissionStatus.permanentlyDenied;
    }
    if (status.isRestricted) {
      return AppPermissionStatus.restricted;
    }
    return AppPermissionStatus.denied;
  }
}
