/// 应用非敏感本地偏好持久化封装（统一附加实例品牌存储前缀）。
///
/// 通过 [KeyValueStore] 抽象端口隔离 `shared_preferences` 插件实现，
/// 确保离线测试无需模拟原生 MethodChannel 即可验证读写与冷启动门禁时序。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../config/brand_config.dart';

/// 轻量异步键值存储端口。
abstract interface class KeyValueStore {
  /// 读取布尔值，未写入时返回 `null`。
  Future<bool?> getBool(String key);

  /// 写入布尔值。
  Future<void> setBool(String key, bool value);

  /// 读取字符串值，未写入时返回 `null`。
  Future<String?> getString(String key);

  /// 写入字符串值。
  Future<void> setString(String key, String value);

  /// 删除指定键。
  Future<void> remove(String key);
}

/// 基于 `SharedPreferencesAsync` 的默认存储实现。
final class SharedPreferencesStore implements KeyValueStore {
  /// 构造异步偏好存储实现。
  SharedPreferencesStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool?> getBool(String key) => _preferences.getBool(key);

  @override
  Future<void> setBool(String key, bool value) =>
      _preferences.setBool(key, value);

  @override
  Future<String?> getString(String key) => _preferences.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);

  @override
  Future<void> remove(String key) => _preferences.remove(key);
}

/// 带品牌命名空间前缀的应用偏好仓储。
final class AppPreferences {
  /// 构造偏好仓储实例。
  AppPreferences({required this._store, this._brand = BrandConfig.current});

  final KeyValueStore _store;
  final BrandConfig _brand;

  String get _privacyConsentKey =>
      _brand.storageKey('privacy_consent_accepted');
  String get _firstLaunchKey => _brand.storageKey('first_launch_completed');
  String get _effectiveTenantIdKey => _brand.storageKey('effective_tenant_id');
  String get _tenantNameKey => _brand.storageKey('tenant_name');
  String get _themeModeKey => _brand.storageKey('theme_mode');
  String get _localeCodeKey => _brand.storageKey('locale_code');
  String get _appLockEnabledKey => _brand.storageKey('app_lock_enabled');
  String get _optionalUpdateStampKey =>
      _brand.storageKey('optional_update_prompt_stamp');

  /// 是否已同意隐私保护政策（冷启动第一阶段唯一允许读取的本地状态）。
  Future<bool> isPrivacyAccepted() async =>
      await _store.getBool(_privacyConsentKey) ?? false;

  /// 记录用户对隐私保护政策的同意状态。
  Future<void> setPrivacyAccepted(bool accepted) =>
      _store.setBool(_privacyConsentKey, accepted);

  /// 当前安装周期是否已完成首次运行初始化（用于识别 iOS 卸载重装后残留钥匙串）。
  Future<bool> isFirstLaunchCompleted() async =>
      await _store.getBool(_firstLaunchKey) ?? false;

  /// 标记当前安装周期已完成首次运行初始化。
  Future<void> setFirstLaunchCompleted(bool completed) =>
      _store.setBool(_firstLaunchKey, completed);

  /// 读取当前生效门店租户 ID（雪花 ID 字符串，缺省返回 `null`）。
  Future<String?> getEffectiveTenantId() async {
    final value = (await _store.getString(_effectiveTenantIdKey))?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  /// 保存当前生效门店租户 ID。
  Future<void> setEffectiveTenantId(String tenantId) {
    final normalized = tenantId.trim();
    if (normalized.isEmpty) {
      return _store.remove(_effectiveTenantIdKey);
    }
    return _store.setString(_effectiveTenantIdKey, normalized);
  }

  /// 读取最近缓存的门店展示名称。
  Future<String?> getTenantName() async {
    final value = (await _store.getString(_tenantNameKey))?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  /// 保存当前门店展示名称。
  Future<void> setTenantName(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      return _store.remove(_tenantNameKey);
    }
    return _store.setString(_tenantNameKey, normalized);
  }

  /// 读取主题偏好编码（`system` / `light` / `dark`）。
  Future<String?> getThemeMode() => _store.getString(_themeModeKey);

  /// 写入主题偏好编码。
  Future<void> setThemeMode(String mode) =>
      _store.setString(_themeModeKey, mode);

  /// 读取语言偏好编码（`system` / `zh` / `en`）。
  Future<String?> getLocaleCode() => _store.getString(_localeCodeKey);

  /// 写入语言偏好编码。
  Future<void> setLocaleCode(String code) =>
      _store.setString(_localeCodeKey, code);

  /// 读取生物识别应用锁开关状态。
  Future<bool> isAppLockEnabled() async =>
      await _store.getBool(_appLockEnabledKey) ?? false;

  /// 写入生物识别应用锁开关状态。
  Future<void> setAppLockEnabled(bool enabled) =>
      _store.setBool(_appLockEnabledKey, enabled);

  /// 读取可选更新每日同版提示戳记（格式：`yyyy-MM-dd:<latestVersionCode>`）。
  Future<String?> getOptionalUpdatePromptStamp() =>
      _store.getString(_optionalUpdateStampKey);

  /// 保存可选更新每日同版提示戳记。
  Future<void> setOptionalUpdatePromptStamp(String stamp) =>
      _store.setString(_optionalUpdateStampKey, stamp);
}
