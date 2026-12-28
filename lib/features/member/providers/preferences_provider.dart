/// 外观主题与双语显示偏好状态管理（三态持久化 + 请求头语言同步）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../../../core/platform/platform_providers.dart';

/// 三态主题偏好枚举。
enum AppThemePreference {
  /// 跟随系统。
  system('system'),

  /// 强制浅色。
  light('light'),

  /// 强制深色。
  dark('dark');

  const AppThemePreference(this.storageValue);

  /// 本地持久化编码。
  final String storageValue;

  /// 映射为 Flutter [ThemeMode]。
  ThemeMode toThemeMode() => switch (this) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  /// 从持久化字符串还原（非法或空值回落跟随系统）。
  static AppThemePreference fromStorage(String? raw) => switch (raw?.trim()) {
    'light' => AppThemePreference.light,
    'dark' => AppThemePreference.dark,
    _ => AppThemePreference.system,
  };
}

/// 三态语言偏好枚举。
enum AppLocalePreference {
  /// 跟随系统（非中/英语言默认回落简体中文）。
  system('system'),

  /// 简体中文。
  zh('zh'),

  /// 英文。
  en('en');

  const AppLocalePreference(this.storageValue);

  /// 本地持久化编码。
  final String storageValue;

  /// 映射为 [MaterialApp.locale]（跟随系统时返回 `null`）。
  Locale? toLocale() => switch (this) {
    AppLocalePreference.system => null,
    AppLocalePreference.zh => const Locale('zh'),
    AppLocalePreference.en => const Locale('en'),
  };

  /// 计算标准 `Accept-Language` 请求头值（`zh-CN` / `en-US`）。
  String acceptLanguageHeader([Locale? deviceLocale]) {
    final code = switch (this) {
      AppLocalePreference.zh => 'zh',
      AppLocalePreference.en => 'en',
      AppLocalePreference.system => deviceLocale?.languageCode ?? 'zh',
    };
    return code == 'en' ? 'en-US' : 'zh-CN';
  }

  /// 从持久化字符串还原（非法或空值回落跟随系统）。
  static AppLocalePreference fromStorage(String? raw) => switch (raw?.trim()) {
    'zh' => AppLocalePreference.zh,
    'en' => AppLocalePreference.en,
    _ => AppLocalePreference.system,
  };
}

/// 外观与语言偏好不可变状态。
final class PreferencesState {
  /// 构造偏好状态。
  const PreferencesState({
    this.theme = AppThemePreference.system,
    this.locale = AppLocalePreference.system,
  });

  /// 当前主题偏好。
  final AppThemePreference theme;

  /// 当前语言偏好。
  final AppLocalePreference locale;

  /// 复制并更新字段。
  PreferencesState copyWith({
    AppThemePreference? theme,
    AppLocalePreference? locale,
  }) {
    return PreferencesState(
      theme: theme ?? this.theme,
      locale: locale ?? this.locale,
    );
  }
}

/// 解析系统设备语言（仅匹配 `zh` / `en`，其余语言一律默认回落简体中文）。
Locale resolveAppLocale(Locale? deviceLocale) {
  if (deviceLocale != null &&
      deviceLocale.languageCode.toLowerCase().startsWith('en')) {
    return const Locale('en');
  }
  return const Locale('zh');
}

/// 偏好状态控制器。
final class PreferencesNotifier extends Notifier<PreferencesState> {
  @override
  PreferencesState build() => const PreferencesState();

  /// 从本地普通偏好加载已保存的主题与语言设置。
  Future<void> load() async {
    final prefs = ref.read(appPreferencesProvider);
    final savedTheme = AppThemePreference.fromStorage(
      await prefs.getThemeMode(),
    );
    final savedLocale = AppLocalePreference.fromStorage(
      await prefs.getLocaleCode(),
    );
    state = PreferencesState(theme: savedTheme, locale: savedLocale);
    ref.read(apiRequestContextProvider).acceptLanguage = savedLocale
        .acceptLanguageHeader();
  }

  /// 更新并持久化外观主题偏好。
  Future<void> setTheme(AppThemePreference theme) async {
    state = state.copyWith(theme: theme);
    await ref.read(appPreferencesProvider).setThemeMode(theme.storageValue);
  }

  /// 更新并持久化语言偏好，同时同步网络层 `Accept-Language`。
  Future<void> setLocale(AppLocalePreference locale) async {
    state = state.copyWith(locale: locale);
    ref.read(apiRequestContextProvider).acceptLanguage = locale
        .acceptLanguageHeader();
    await ref.read(appPreferencesProvider).setLocaleCode(locale.storageValue);
  }

  /// 同步设备解析后的真实语言至网络层请求头。
  void syncResolvedLocale(Locale resolvedLocale) {
    ref.read(apiRequestContextProvider).acceptLanguage =
        resolvedLocale.languageCode == 'en' ? 'en-US' : 'zh-CN';
  }
}

/// 外观与语言偏好提供者。
final preferencesProvider =
    NotifierProvider<PreferencesNotifier, PreferencesState>(
      PreferencesNotifier.new,
    );
