/// 设置中心页（游客可达：外观三态、语言三态、安全清缓存、手动检查更新与权限说明）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/platform/cache_storage_facade.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/app_version_provider.dart';
import '../providers/preferences_provider.dart';

/// 设置中心页面。
class SettingsPage extends ConsumerStatefulWidget {
  /// 构造设置中心页面。
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  int? _cacheBytes;
  bool _clearingCache = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_refreshCacheSize());
    });
  }

  Future<void> _refreshCacheSize() async {
    final bytes = await ref
        .read(cacheStorageFacadeProvider)
        .calculateCacheBytes();
    if (!mounted) {
      return;
    }
    setState(() => _cacheBytes = bytes);
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleClearCache() async {
    if (_clearingCache) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() => _clearingCache = true);
    try {
      await ref.read(cacheStorageFacadeProvider).clearCache();
      await _refreshCacheSize();
      _showMessage(l10n.settingsCacheClearSuccess);
    } finally {
      if (mounted) {
        setState(() => _clearingCache = false);
      }
    }
  }

  Future<void> _handleCheckUpdate() async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(appVersionProvider.notifier)
        .check(manual: true);
    if (!mounted) {
      return;
    }
    if (result == null) {
      _showMessage(l10n.settingsCheckUpdateFailed);
      return;
    }
    if (!result.isForce && !result.isOptional) {
      _showMessage(l10n.settingsCheckUpdateUpToDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final prefs = ref.watch(preferencesProvider);
    final versionState = ref.watch(appVersionProvider);
    final bytes = _cacheBytes;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _SectionHeader(text: l10n.mineSectionPreferences),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.mineItemTheme,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<AppThemePreference>(
                      key: const ValueKey<String>('settings_theme_segment'),
                      showSelectedIcon: false,
                      segments: <ButtonSegment<AppThemePreference>>[
                        ButtonSegment<AppThemePreference>(
                          value: AppThemePreference.system,
                          label: Text(l10n.themeSystemLabel),
                        ),
                        ButtonSegment<AppThemePreference>(
                          value: AppThemePreference.light,
                          label: Text(l10n.themeLightLabel),
                        ),
                        ButtonSegment<AppThemePreference>(
                          value: AppThemePreference.dark,
                          label: Text(l10n.themeDarkLabel),
                        ),
                      ],
                      selected: <AppThemePreference>{prefs.theme},
                      onSelectionChanged: (selection) => unawaited(
                        ref
                            .read(preferencesProvider.notifier)
                            .setTheme(selection.first),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.mineItemLanguage,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<AppLocalePreference>(
                      key: const ValueKey<String>('settings_locale_segment'),
                      showSelectedIcon: false,
                      segments: <ButtonSegment<AppLocalePreference>>[
                        ButtonSegment<AppLocalePreference>(
                          value: AppLocalePreference.system,
                          label: Text(l10n.themeSystemLabel),
                        ),
                        ButtonSegment<AppLocalePreference>(
                          value: AppLocalePreference.zh,
                          label: Text(l10n.languageZhLabel),
                        ),
                        ButtonSegment<AppLocalePreference>(
                          value: AppLocalePreference.en,
                          label: Text(l10n.languageEnLabel),
                        ),
                      ],
                      selected: <AppLocalePreference>{prefs.locale},
                      onSelectionChanged: (selection) => unawaited(
                        ref
                            .read(preferencesProvider.notifier)
                            .setLocale(selection.first),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(text: l10n.settingsSectionCache),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.settingsCacheSizeLabel,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          bytes == null
                              ? l10n.settingsCacheCalculating
                              : formatCacheBytes(bytes),
                          key: const ValueKey<String>(
                            'settings_cache_size_text',
                          ),
                          style: SolidTheme.tabularFigures(
                            TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.settingsCacheSafeHint,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey<String>(
                        'settings_clear_cache_button',
                      ),
                      onPressed: _clearingCache
                          ? null
                          : () => unawaited(_handleClearCache()),
                      icon: const Icon(Icons.cleaning_services_outlined),
                      label: Text(l10n.settingsCacheClearButton),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(text: l10n.settingsSectionUpdate),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                key: const ValueKey<String>('settings_check_update_tile'),
                leading: Icon(
                  Icons.system_update_alt_rounded,
                  color: tokens.primary,
                ),
                title: Row(
                  children: <Widget>[
                    Text(l10n.settingsCheckUpdateTitle),
                    if (versionState.hasOptionalUpdateBadge) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        key: const ValueKey<String>('settings_update_red_dot'),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: tokens.price,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(
                  versionState.checking
                      ? l10n.settingsCheckUpdateChecking
                      : (versionState.hasOptionalUpdateBadge
                            ? l10n.settingsCheckUpdateHasNew(
                                versionState.result?.latestVersionName ?? '',
                              )
                            : l10n.settingsCheckUpdateUpToDate),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: versionState.checking
                    ? null
                    : () => unawaited(_handleCheckUpdate()),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(text: l10n.settingsSectionPermissions),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    leading: Icon(
                      Icons.camera_alt_outlined,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.settingsPermCameraTitle),
                    subtitle: Text(l10n.settingsPermCameraDesc),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    leading: Icon(
                      Icons.fingerprint_rounded,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.settingsPermBiometricTitle),
                    subtitle: Text(l10n.settingsPermBiometricDesc),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    leading: Icon(
                      Icons.photo_library_outlined,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.settingsPermPhotosTitle),
                    subtitle: Text(l10n.settingsPermPhotosDesc),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(text: l10n.mineSectionCompliance),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    leading: Icon(
                      Icons.description_outlined,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.mineItemTerms),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => unawaited(context.push(AppRoutes.legalTerms)),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    leading: Icon(
                      Icons.privacy_tip_outlined,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.mineItemPrivacy),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        unawaited(context.push(AppRoutes.legalPrivacy)),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    leading: Icon(
                      Icons.widgets_outlined,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.mineItemSdkList),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        unawaited(context.push(AppRoutes.legalSdkList)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: context.solidTokens.textPrimary,
      ),
    );
  }
}
