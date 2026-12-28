/// 全局启动引导兜底覆层（处理 `101005` / `127005-08` / `127023` 与正式环境缺配置）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/platform/platform_providers.dart';
import '../../core/theme/solid_theme.dart';
import '../../core/theme/solid_theme_tokens.dart';
import '../../core/widgets/solid_brand_mark.dart';
import '../../features/member/providers/tenant_boot_provider.dart';
import '../../l10n/app_localizations.dart';
import '../router/app_routes.dart';

/// 启动阻断与异常兜底全屏覆层组件。
class BootFallbackOverlay extends ConsumerWidget {
  /// 构造兜底覆层。
  const BootFallbackOverlay({
    super.key,
    required this.router,
    required this.error,
    required this.canSwitchStore,
  });

  /// 单例路由实例（用于在覆层上下文直接切换至 `/stores`）。
  final GoRouter router;

  /// 当前激活的兜底错误详情。
  final BootErrorState error;

  /// 是否允许向用户呈现聚合门店切换逃生入口。
  final bool canSwitchStore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);

    final (title, body, icon) = switch (error.kind) {
      BootErrorKind.tenantUnavailable => (
        l10n.bootTenantUnavailableTitle,
        l10n.bootTenantUnavailableBody,
        Icons.storefront_outlined,
      ),
      BootErrorKind.serviceUnavailable => (
        l10n.bootServiceUnavailableTitle,
        l10n.bootServiceUnavailableBody,
        Icons.cloud_off_outlined,
      ),
      BootErrorKind.configMissing => (
        l10n.bootConfigMissingTitle,
        l10n.bootConfigMissingBody,
        Icons.settings_outlined,
      ),
    };

    return Material(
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
                      SolidBrandMark(size: 44, brand: brand),
                      const SizedBox(height: 16),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: tokens.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, size: 28, color: tokens.primary),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bgCanvas,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tokens.border),
                        ),
                        child: Text(
                          l10n.bootTraceIdLabel(error.traceId),
                          style: SolidTheme.tabularFigures(
                            TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => unawaited(
                            ref.read(tenantBootProvider.notifier).bootstrap(),
                          ),
                          child: Text(l10n.bootReloadButton),
                        ),
                      ),
                      if (canSwitchStore) ...<Widget>[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => router.go(AppRoutes.stores),
                            child: Text(l10n.bootSwitchStoreButton),
                          ),
                        ),
                      ],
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
