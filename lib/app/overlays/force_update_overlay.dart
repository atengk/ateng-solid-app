/// 强制版本更新阻断覆层与可选版本更新弱提示卡片。
///
/// 强制更新覆层包裹 `PopScope(canPop: false)` 屏蔽系统返回键且不提供关闭按钮，
/// 全部更新跳转统一调用系统外链前往合规商店或官方页面。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_providers.dart';
import '../../core/theme/solid_theme.dart';
import '../../core/theme/solid_theme_tokens.dart';
import '../../core/widgets/solid_brand_mark.dart';
import '../../features/member/data/app_version_models.dart';
import '../../features/member/providers/app_version_provider.dart';
import '../../l10n/app_localizations.dart';
import 'overlay_slots.dart';

/// 强制更新全屏阻断覆层组件。
class ForceUpdateOverlay extends ConsumerStatefulWidget {
  /// 构造强制更新覆层。
  const ForceUpdateOverlay({super.key, required this.overlay});

  /// 当前强更展示元数据。
  final ForceUpdateOverlayState overlay;

  @override
  ConsumerState<ForceUpdateOverlay> createState() => _ForceUpdateOverlayState();
}

class _ForceUpdateOverlayState extends ConsumerState<ForceUpdateOverlay> {
  String? _errorText;

  Future<void> _handleOpenStore() async {
    final l10n = AppLocalizations.of(context);
    final opened = await ref
        .read(appVersionProvider.notifier)
        .openUpdateUrl(widget.overlay.storeUrl);
    if (!opened && mounted) {
      setState(() => _errorText = l10n.updateOpenUrlFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final versionLabel = widget.overlay.latestVersion.trim();
    final message = widget.overlay.message.trim().isEmpty
        ? l10n.updateDefaultMessage
        : widget.overlay.message.trim();

    return PopScope(
      canPop: false,
      child: Material(
        key: const ValueKey<String>('force_update_overlay'),
        color: tokens.bgCanvas,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SolidBrandMark(size: 46, brand: brand),
                        const SizedBox(height: 16),
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: tokens.primarySoft,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.system_update_rounded,
                            size: 30,
                            color: tokens.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.updateForceTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                        if (versionLabel.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              l10n.updateVersionBadge(versionLabel),
                              style: SolidTheme.tabularFigures(
                                TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.55,
                            color: tokens.textSecondary,
                          ),
                        ),
                        if (_errorText != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Text(
                            _errorText!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: tokens.price),
                          ),
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const ValueKey<String>(
                              'force_update_open_button',
                            ),
                            onPressed: () => unawaited(_handleOpenStore()),
                            child: Text(l10n.updateForceAction),
                          ),
                        ),
                      ],
                    ),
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

/// 可选版本更新弱提示卡片（支持“稍后再说”关闭并保留设置页红点）。
class OptionalUpdateOverlay extends ConsumerWidget {
  /// 构造可选更新弱提示。
  const OptionalUpdateOverlay({super.key, required this.result});

  /// 当前可选更新检查结果。
  final AppVersionCheckResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final versionLabel = result.latestVersionName?.trim() ?? '';
    final message = (result.updateLog?.trim().isNotEmpty ?? false)
        ? result.updateLog!.trim()
        : l10n.updateDefaultMessage;

    return ColoredBox(
      color: const Color(0x66000000),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Material(
              key: const ValueKey<String>('optional_update_dialog'),
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.new_releases_outlined,
                      size: 36,
                      color: tokens.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.updateOptionalTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    if (versionLabel.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        l10n.updateVersionBadge(versionLabel),
                        style: SolidTheme.tabularFigures(
                          TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton(
                            key: const ValueKey<String>(
                              'optional_update_dismiss_button',
                            ),
                            onPressed: () => ref
                                .read(appVersionProvider.notifier)
                                .dismissOptionalPrompt(),
                            child: Text(l10n.updateLaterAction),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            key: const ValueKey<String>(
                              'optional_update_open_button',
                            ),
                            onPressed: () {
                              ref
                                  .read(appVersionProvider.notifier)
                                  .dismissOptionalPrompt();
                              unawaited(
                                ref
                                    .read(appVersionProvider.notifier)
                                    .openUpdateUrl(result.downloadUrl),
                              );
                            },
                            child: Text(l10n.updateOptionalAction),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
