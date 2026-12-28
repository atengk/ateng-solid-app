/// 双端自愈安全令牌存储封装（仅在隐私门禁同意后允许初始化与读取）。
///
/// 针对两类常见原生安全存储故障提供确定性自愈：
/// 1. Android KeyStore 密钥失效或用户清除锁屏导致的解密异常：删除损坏键并降级未登录态；
/// 2. iOS 卸载重装后 Keychain 残留旧令牌：首次安装运行标记未置位时主动清理历史令牌。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/brand_config.dart';
import 'app_preferences.dart';

/// 底层加密键值存储抽象端口（便于离线单测注入故障与验证零抢跑）。
abstract interface class SecureKeyValuePort {
  /// 读取指定安全键的值。
  Future<String?> read(String key);

  /// 写入指定安全键的值。
  Future<void> write(String key, String value);

  /// 删除指定安全键。
  Future<void> delete(String key);
}

/// 基于 `flutter_secure_storage` v11 的默认安全存储端口实现。
final class FlutterSecureStoragePort implements SecureKeyValuePort {
  /// 构造默认安全存储端口（v11 原生采用 `RSA_OAEP` + `AES_GCM`，无需旧兼容开关）。
  const FlutterSecureStoragePort({
    this._storage = const FlutterSecureStorage(),
  });

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// 具备双端自愈能力的会员会话令牌存储管理器。
final class SecureTokenStorage {
  /// 构造令牌存储管理器。
  SecureTokenStorage({
    required this._secureStore,
    required this._preferences,
    this._brand = BrandConfig.current,
  });

  final SecureKeyValuePort _secureStore;
  final AppPreferences _preferences;
  final BrandConfig _brand;

  bool _initialized = false;
  bool _recoveredFromCorruption = false;

  /// 带品牌命名空间前缀的 `satoken-app` 存储键名。
  String get tokenKey => _brand.storageKey('auth_token');

  /// 是否已完成隐私同意后的初始化。
  bool get isInitialized => _initialized;

  /// 最近读取或写入过程中是否发生过解密损坏并已自动清理降级。
  bool get recoveredFromCorruption => _recoveredFromCorruption;

  /// 重置损坏自愈标记（用于测试或状态消费后归位）。
  void resetRecoveryFlag() {
    _recoveredFromCorruption = false;
  }

  /// 在用户明确同意隐私政策后执行延迟初始化。
  ///
  /// 若当前安装周期首次运行标记尚未置位（含 iOS 卸载重装场景），
  /// 主动清除可能残留在 Keychain 的旧会话令牌后再写入首次运行标记。
  Future<void> initializeAfterPrivacyConsent() async {
    final launchedBefore = await _preferences.isFirstLaunchCompleted();
    if (!launchedBefore) {
      await deleteToken();
      await _preferences.setFirstLaunchCompleted(true);
    }
    _initialized = true;
  }

  /// 安全读取裸 `satoken-app` 令牌（损坏或解密异常时自动删键并降级为 `null`）。
  Future<String?> readToken() async {
    try {
      final raw = await _secureStore.read(tokenKey);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      return raw.trim();
    } catch (_) {
      _recoveredFromCorruption = true;
      await _safeDelete();
      return null;
    }
  }

  /// 写入裸 `satoken-app` 令牌（空值等价删除；遇 KeyStore 损坏时清键后重试一次）。
  Future<void> writeToken(String token) async {
    final normalized = token.trim();
    if (normalized.isEmpty) {
      await deleteToken();
      return;
    }
    try {
      await _secureStore.write(tokenKey, normalized);
    } catch (_) {
      _recoveredFromCorruption = true;
      await _safeDelete();
      await _secureStore.write(tokenKey, normalized);
    }
  }

  /// 删除本地保存的会话令牌（忽略底层清理异常，避免登出链路中断）。
  Future<void> deleteToken() => _safeDelete();

  Future<void> _safeDelete() async {
    try {
      await _secureStore.delete(tokenKey);
    } catch (_) {
      // 底层密钥容器不可用时忽略删除异常，上层状态机仍按未登录态推进。
    }
  }
}
