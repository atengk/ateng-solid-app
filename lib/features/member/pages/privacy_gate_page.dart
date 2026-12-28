/// 隐私冷启动门禁页（严格零抢跑，拒绝态不闪退且仅 Android 展示温和退出）。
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
import '../../../core/widgets/solid_brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/privacy_provider.dart';

/// 隐私保护与服务协议冷启动门禁页面。
class PrivacyGatePage extends ConsumerWidget {
  /// 构造隐私冷启动门禁页面。
  const PrivacyGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final privacyStatus = ref.watch(privacyProvider);
    final platform = ref.watch(targetPlatformProvider);
    final exitFacade = ref.watch(appExitFacadeProvider);

    final isRefused = privacyStatus == PrivacyStatus.refused;
    final showExitButton = isRefused && exitFacade.canExit(platform);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Center(child: SolidBrandMark(size: 52, brand: brand)),
                      const SizedBox(height: 16),
                      Text(
                        isRefused
                            ? l10n.privacyGateRefusedTitle
                            : l10n.privacyGateTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (isRefused) ...<Widget>[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tokens.bgCanvas,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.shield_outlined,
                                size: 20,
                                color: tokens.warning,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.privacyGateRefusedBody,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.55,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...<Widget>[
                        Text(
                          l10n.privacyGateWelcome(brand.shortName),
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.55,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.privacyGateSummary,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.55,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        l10n.privacyGateReadPrompt,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _LegalLinkChip(
                            key: const ValueKey<String>('legal_link_terms'),
                            label: l10n.legalTermsTitle,
                            onTap: () =>
                                unawaited(context.push(AppRoutes.legalTerms)),
                          ),
                          _LegalLinkChip(
                            key: const ValueKey<String>('legal_link_privacy'),
                            label: l10n.legalPrivacyTitle,
                            onTap: () =>
                                unawaited(context.push(AppRoutes.legalPrivacy)),
                          ),
                          _LegalLinkChip(
                            key: const ValueKey<String>('legal_link_sdk'),
                            label: l10n.legalSdkListTitle,
                            onTap: () =>
                                unawaited(context.push(AppRoutes.legalSdkList)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const ValueKey<String>('privacy_gate_agree'),
                        onPressed: () => unawaited(
                          ref.read(privacyProvider.notifier).accept(),
                        ),
                        child: Text(
                          isRefused
                              ? l10n.privacyGateReagreeButton
                              : l10n.privacyGateAgreeButton,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (!isRefused)
                        OutlinedButton(
                          key: const ValueKey<String>('privacy_gate_disagree'),
                          onPressed: () =>
                              ref.read(privacyProvider.notifier).refuse(),
                          child: Text(l10n.privacyGateDisagreeButton),
                        )
                      else if (showExitButton)
                        OutlinedButton(
                          key: const ValueKey<String>('privacy_gate_exit'),
                          onPressed: () =>
                              unawaited(exitFacade.exitGracefully(platform)),
                          child: Text(l10n.privacyGateExitButton),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalLinkChip extends StatelessWidget {
  const _LegalLinkChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return ActionChip(
      onPressed: onTap,
      backgroundColor: tokens.primarySoft,
      side: BorderSide(color: tokens.primary.withValues(alpha: 0.25)),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: tokens.primary,
        ),
      ),
    );
  }
}
