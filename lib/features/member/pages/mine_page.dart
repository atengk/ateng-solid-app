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
import '../../../core/hooks/mall_slots.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/app_version_provider.dart';
import '../providers/auth_session_provider.dart';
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
    final authState = ref.watch(authSessionProvider);
    final versionState = ref.watch(appVersionProvider);
    final mallUiSlots = ref.watch(mallUiSlotsProvider);
    final showMallMine =
        (bootState.config?.mallEnabled ?? false) && mallUiSlots.hasMineSection;
    final profile = authState.profile;
    final prefs = ref.watch(preferencesProvider);
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final storeName = bootState.displayStoreName(brand);
    final avatarUrl = profile?.avatarUrl?.trim() ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.mineTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: InkWell(
                key: const ValueKey<String>('mine_login_entry_card'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  if (profile != null) {
                    unawaited(context.push(AppRoutes.memberProfile));
                  } else {
                    unawaited(
                      context.push(
                        AppRoutes.buildLoginLocation(redirect: AppRoutes.mine),
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: avatarUrl.isEmpty
                            ? CircleAvatar(
                                radius: 26,
                                backgroundColor: tokens.primarySoft,
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  size: 28,
                                  color: tokens.primary,
                                ),
                              )
                            : SolidNetworkImage(
                                url: avatarUrl,
                                baseUrl: baseUrl,
                                width: 52,
                                height: 52,
                                memCacheWidth: 160,
                                borderRadius: BorderRadius.circular(26),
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
                                  profile?.nickname ?? l10n.mineGuestName,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                if (profile == null)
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
                                      l10n.mineTapToLogin,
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
                              profile != null
                                  ? (profile.phoneBound &&
                                            (profile.phoneMasked?.isNotEmpty ??
                                                false)
                                        ? '${profile.phoneMasked!} · ${l10n.mineMemberNoPrefix(profile.memberNo)}'
                                        : l10n.mineMemberNoPrefix(
                                            profile.memberNo,
                                          ))
                                  : l10n.mineGuestHint,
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
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
            if (showMallMine) ...<Widget>[
              const SizedBox(height: 16),
              mallUiSlots.mineSectionBuilder!(context),
            ],
            if (profile != null || bootState.canSwitchStore) ...<Widget>[
              const SizedBox(height: 16),
              _SectionTitle(text: l10n.mineSectionServices),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: <Widget>[
                    if (profile != null) ...<Widget>[
                      ListTile(
                        key: const ValueKey<String>('mine_profile_tile'),
                        leading: Icon(
                          Icons.badge_outlined,
                          color: tokens.primary,
                        ),
                        title: Text(l10n.mineItemProfile),
                        subtitle: Text(l10n.mineItemProfileDesc),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            unawaited(context.push(AppRoutes.memberProfile)),
                      ),
                      Divider(height: 1, color: tokens.border),
                      ListTile(
                        key: const ValueKey<String>('mine_security_tile'),
                        leading: Icon(
                          Icons.security_rounded,
                          color: tokens.primary,
                        ),
                        title: Text(l10n.mineItemSecurity),
                        subtitle: Text(l10n.mineItemSecurityDesc),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            unawaited(context.push(AppRoutes.memberSecurity)),
                      ),
                    ],
                    if (profile != null && bootState.canSwitchStore)
                      Divider(height: 1, color: tokens.border),
                    if (bootState.canSwitchStore)
                      ListTile(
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
                  ],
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
                    key: const ValueKey<String>('mine_scanner_tile'),
                    leading: Icon(
                      Icons.qr_code_scanner_rounded,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.mineItemScanner),
                    subtitle: Text(l10n.mineItemScannerDesc),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => unawaited(context.push(AppRoutes.scanner)),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    key: const ValueKey<String>('mine_settings_tile'),
                    leading: Icon(
                      Icons.settings_outlined,
                      color: tokens.primary,
                    ),
                    title: Row(
                      children: <Widget>[
                        Text(l10n.mineItemSettings),
                        if (versionState.hasOptionalUpdateBadge) ...<Widget>[
                          const SizedBox(width: 8),
                          Container(
                            key: const ValueKey<String>(
                              'mine_settings_update_badge',
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.price,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              l10n.mineUpdateBadgeLabel,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(l10n.mineItemSettingsDesc),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => unawaited(context.push(AppRoutes.settings)),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    key: const ValueKey<String>('mine_about_tile'),
                    leading: Icon(Icons.info_outline, color: tokens.primary),
                    title: Text(l10n.mineItemAbout),
                    subtitle: Text(l10n.mineItemAboutDesc),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => unawaited(context.push(AppRoutes.about)),
                  ),
                  Divider(height: 1, color: tokens.border),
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
            if (profile != null) ...<Widget>[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const ValueKey<String>('mine_logout_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.price,
                  side: BorderSide(color: tokens.price.withValues(alpha: 0.45)),
                ),
                onPressed: () => unawaited(_confirmLogout(context, ref, l10n)),
                icon: const Icon(Icons.logout_rounded),
                label: Text(l10n.mineLogoutButton),
              ),
            ],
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

  Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.mineLogoutConfirmTitle),
        content: Text(l10n.mineLogoutConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('mine_logout_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await ref.read(authSessionProvider.notifier).logout();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.mineLogoutSuccess)));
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
