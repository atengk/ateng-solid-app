/// 纯会员骨架首页（游客态欢迎卡片、门店状态、快捷合规入口与已就绪能力概览）。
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
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/widgets/solid_brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/auth_session_provider.dart';
import '../providers/tenant_boot_provider.dart';

/// 应用首页。
class HomePage extends ConsumerWidget {
  /// 构造首页。
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final bootState = ref.watch(tenantBootProvider);
    final authState = ref.watch(authSessionProvider);
    final mallUiSlots = ref.watch(mallUiSlotsProvider);
    final profile = authState.profile;
    final config = bootState.config;
    final showMallHome =
        (config?.mallEnabled ?? false) && mallUiSlots.hasHomeSection;
    final storeName = bootState.displayStoreName(brand);
    final modeLabel = (config?.isStandalone ?? false)
        ? l10n.homeModeStandalone
        : (config?.tenantEnabled ?? false)
        ? l10n.homeModeAggregated
        : l10n.homeModePureMember;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        centerTitle: false,
        title: Row(
          children: <Widget>[
            SolidBrandMark(size: 28, brand: brand),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('home_scanner_button'),
            tooltip: l10n.homeScannerTooltip,
            onPressed: () => unawaited(context.push(AppRoutes.scanner)),
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          if (bootState.canSwitchStore)
            TextButton.icon(
              key: const ValueKey<String>('home_switch_store_button'),
              onPressed: () => unawaited(context.push(AppRoutes.stores)),
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: Text(l10n.homeSwitchStoreAction),
            ),
        ],
      ),
      body: SafeArea(
        child: showMallHome
            ? mallUiSlots.homeSectionBuilder!(context)
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              _StatusBadge(
                                icon: Icons.storefront_outlined,
                                label:
                                    '${l10n.homeCurrentStoreLabel}: $storeName',
                              ),
                              _StatusBadge(
                                icon: Icons.layers_outlined,
                                label: '${l10n.homeModeLabel}: $modeLabel',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            profile != null
                                ? l10n.homeMemberWelcome(profile.nickname)
                                : l10n.homeGuestTitle(brand.shortName),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            profile != null
                                ? l10n.mineMemberNoPrefix(profile.memberNo)
                                : l10n.homeGuestSubtitle,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.55,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: profile != null
                                ? FilledButton.tonalIcon(
                                    key: const ValueKey<String>(
                                      'home_profile_button',
                                    ),
                                    onPressed: () => unawaited(
                                      context.push(AppRoutes.memberProfile),
                                    ),
                                    icon: const Icon(Icons.edit_outlined),
                                    label: Text(l10n.homeProfileAction),
                                  )
                                : FilledButton.icon(
                                    key: const ValueKey<String>(
                                      'home_login_button',
                                    ),
                                    onPressed: () => unawaited(
                                      context.push(
                                        AppRoutes.buildLoginLocation(
                                          redirect: AppRoutes.home,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.person_outline_rounded,
                                    ),
                                    label: Text(l10n.homeLoginNowAction),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.homeQuickLinksTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: <Widget>[
                        ListTile(
                          leading: Icon(
                            Icons.description_outlined,
                            color: tokens.primary,
                          ),
                          title: Text(l10n.homeViewTermsAction),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () =>
                              unawaited(context.push(AppRoutes.legalTerms)),
                        ),
                        Divider(height: 1, color: tokens.border),
                        ListTile(
                          leading: Icon(
                            Icons.privacy_tip_outlined,
                            color: tokens.primary,
                          ),
                          title: Text(l10n.homeViewPrivacyAction),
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
                          title: Text(l10n.homeViewSdkListAction),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () =>
                              unawaited(context.push(AppRoutes.legalSdkList)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.homeCapabilitiesTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: <Widget>[
                          _CapabilityItem(text: l10n.homeCapPrivacy),
                          const SizedBox(height: 10),
                          _CapabilityItem(text: l10n.homeCapStorage),
                          const SizedBox(height: 10),
                          _CapabilityItem(text: l10n.homeCapRouter),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tokens.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: tokens.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CapabilityItem extends StatelessWidget {
  const _CapabilityItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.check_circle_outline_rounded,
          size: 18,
          color: tokens.success,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: tokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
