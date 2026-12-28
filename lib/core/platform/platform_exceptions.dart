/// 原生平台能力不可用统一异常模型。
///
/// 当设备不支持硬件能力、编译期未注入开放平台配置或当前运行平台不适用时抛出，
/// 供业务层区分“配置缺失”“平台不支持”与“用户主动取消”并执行优雅降级。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 原生平台能力不可用原因分类。
enum PlatformUnavailableReason {
  /// 编译期未配置必要参数（如 `WECHAT_APP_ID`）。
  missingConfig,

  /// 当前操作系统或设备硬件不支持该能力。
  unsupportedPlatform,

  /// 用户尚未同意隐私协议，禁止调用第三方 SDK。
  privacyNotAccepted,

  /// 对应原生客户端未安装（如微信未安装）。
  appNotInstalled,

  /// 用户主动取消授权或选择流程。
  userCancelled,

  /// 设备缺少目标硬件能力（如无生物识别或锁屏验证硬件）。
  hardwareUnavailable,

  /// 设备尚未录入指纹、面容或锁屏密码。
  notEnrolled,

  /// 原生调用发生未知错误或通道异常。
  pluginError,
}

/// 平台能力不可用强类型异常。
final class PlatformUnavailableException implements Exception {
  /// 构造平台能力不可用异常。
  const PlatformUnavailableException({
    required this.feature,
    required this.reason,
    this.detail,
  });

  /// 能力名称标识（如 `wechat_sdk`、`biometric`）。
  final String feature;

  /// 不可用原因分类。
  final PlatformUnavailableReason reason;

  /// 附加诊断描述（不含敏感凭据）。
  final String? detail;

  @override
  String toString() {
    final suffix = detail == null || detail!.isEmpty ? '' : ': $detail';
    return 'PlatformUnavailableException($feature, ${reason.name}$suffix)';
  }
}
