/// 本地生物识别与系统锁屏密码认证门面（适配 `local_auth` v3 签名）。
///
/// 统一将无硬件、未录入、用户取消及通道异常映射为结构化 [PlatformUnavailableException]，
/// 默认开启 `biometricOnly: false` 以允许回退系统 PIN / 图案 / 锁屏密码。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:local_auth/local_auth.dart';

import 'platform_exceptions.dart';

/// 本地生物识别认证抽象契约。
abstract interface class BiometricAuthFacade {
  /// 检测当前设备是否支持生物识别或系统锁屏凭据校验。
  Future<bool> isSupported();

  /// 发起本地身份核验（返回 `true` 表示核验通过，`false` 表示校验未通过）。
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
  });
}

/// 基于 `local_auth` v3 的默认实现。
final class PluginBiometricAuthFacade implements BiometricAuthFacade {
  /// 构造生物识别门面实例。
  PluginBiometricAuthFacade({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException catch (error) {
      throw _mapLocalAuthException(error);
    } on PlatformUnavailableException {
      rethrow;
    } catch (error) {
      throw PlatformUnavailableException(
        feature: 'biometric',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.toString(),
      );
    }
  }

  static PlatformUnavailableException _mapLocalAuthException(
    LocalAuthException error,
  ) {
    final reason = switch (error.code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled =>
        PlatformUnavailableReason.userCancelled,
      LocalAuthExceptionCode.noCredentialsSet ||
      LocalAuthExceptionCode.noBiometricsEnrolled =>
        PlatformUnavailableReason.notEnrolled,
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
        PlatformUnavailableReason.hardwareUnavailable,
      _ => PlatformUnavailableReason.pluginError,
    };
    return PlatformUnavailableException(
      feature: 'biometric',
      reason: reason,
      detail: error.description ?? error.code.name,
    );
  }
}
