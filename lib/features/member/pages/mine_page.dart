/// “我的”页（游客卡片、门店切换条件入口、合规文档与外观/语言实时切换）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/preferences_provider.dart';
import '../providers/tenant_boot_provider.dart';

/// 会员中心“我的”页面。
class MinePage extends ConsumerWidget {
  /// 构造“我的”页面。
  const MinePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final bootState = ref.watch(tenantBootProvider);
    final prefs = ref.watch(preferencesProvider);
    final storeName = bootState.displayStoreName(brand);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.mineTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: tokens.primarySoft,
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 28,
                        color: tokens.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                l10n.mineGuestName,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.primarySoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l10n.mineLoginLaterBadge,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.mineGuestHint,
                            style: TextStyle(
                              fontSize: 13,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.mineCurrentStorePrefix(storeName),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (bootState.canSwitchStore) ...<Widget>[
              const SizedBox(height: 16),
              _SectionTitle(text: l10n.mineSectionServices),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  key: const ValueKey<String>('mine_switch_store_tile'),
                  leading: Icon(
                    Icons.storefront_outlined,
                    color: tokens.primary,
                  ),
                  title: Text(l10n.mineItemStoreSwitch),
                  subtitle: Text(l10n.mineItemStoreSwitchDesc),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => unawaited(context.push(AppRoutes.stores)),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _SectionTitle(text: l10n.mineSectionCompliance),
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
            const SizedBox(height: 16),
            _SectionTitle(text: l10n.mineSectionPreferences),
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
            const SizedBox(height: 20),
            Text(
              l10n.mineEntityFooter(brand.legalEntityName, brand.supportEmail),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: tokens.textPrimary,
      ),
    );
  }
}
