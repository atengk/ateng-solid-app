/// 关于与工信部双备案公示页（游客可达）。
///
/// 展示三态品牌主标、实时版本与构建号（`package_info_plus`）以及来自 `BrandConfig` 的
/// 域名 ICP 备案号与 APP 备案号可点击查询外链（通过 `ExternalUrlFacade` 跳转）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/platform/package_info_facade.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/widgets/solid_brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/app_lock_provider.dart';

/// 关于我们与合规备案页面。
class AboutPage extends ConsumerStatefulWidget {
  /// 构造关于页面。
  const AboutPage({super.key});

  @override
  ConsumerState<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends ConsumerState<AboutPage> {
  AppPackageInfo _pkgInfo = AppPackageInfo.fallback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadPackageInfo());
    });
  }

  Future<void> _loadPackageInfo() async {
    final info = await ref.read(packageInfoFacadeProvider).load();
    if (!mounted) {
      return;
    }
    setState(() => _pkgInfo = info);
  }

  Future<void> _openFilingPortal(String url) async {
    final l10n = AppLocalizations.of(context);
    final opened = await ref
        .read(appLockProvider.notifier)
        .runSuspended(
          () => ref.read(externalUrlFacadeProvider).openExternalUrl(url),
        );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.aboutOpenFilingFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final icpText = brand.icpRecordNo.trim().isEmpty
        ? l10n.commonNotConfigured
        : brand.icpRecordNo.trim();
    final appFilingText = brand.appFilingNo.trim().isEmpty
        ? l10n.commonNotConfigured
        : brand.appFilingNo.trim();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Column(
                  children: <Widget>[
                    SolidBrandMark(size: 56, brand: brand),
                    const SizedBox(height: 14),
                    Text(
                      brand.shortName,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.aboutVersionText(
                        _pkgInfo.version,
                        _pkgInfo.buildNumber,
                      ),
                      key: const ValueKey<String>('about_version_text'),
                      style: SolidTheme.tabularFigures(
                        TextStyle(fontSize: 13.5, color: tokens.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      brand.legalEntityName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      brand.supportEmail,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.aboutSectionFiling,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    key: const ValueKey<String>('about_icp_filing_tile'),
                    leading: Icon(Icons.public_rounded, color: tokens.primary),
                    title: Text(l10n.legalIcpLabel),
                    subtitle: Text(
                      '$icpText · ${l10n.aboutFilingQueryHint}',
                      style: SolidTheme.tabularFigures(
                        TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                      ),
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () =>
                        unawaited(_openFilingPortal(brand.filingQueryUrl)),
                  ),
                  Divider(height: 1, color: tokens.border),
                  ListTile(
                    key: const ValueKey<String>('about_app_filing_tile'),
                    leading: Icon(
                      Icons.verified_outlined,
                      color: tokens.primary,
                    ),
                    title: Text(l10n.legalAppFilingLabel),
                    subtitle: Text(
                      '$appFilingText · ${l10n.aboutFilingQueryHint}',
                      style: SolidTheme.tabularFigures(
                        TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                      ),
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () =>
                        unawaited(_openFilingPortal(brand.filingQueryUrl)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.mineSectionCompliance,
              style: TextStyle(
                fontSize: 13.5,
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
