/// 原生扫一扫页面（前置相机用途说明 + 永久拒绝温和引导 + 统一入口安全解析）。
///
/// 严格防钓鱼防开放重定向：非白名单外部 URL 与普通文本仅轻提示未识别，
/// 严禁自动调用 `url_launcher` 外跳浏览器。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/app_router.dart';
import '../../../core/platform/permission_service.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/app_lock_provider.dart';
import '../providers/entry_link_coordinator.dart';

/// 扫一扫二维码解析页面。
class ScannerPage extends ConsumerStatefulWidget {
  /// 构造扫码页面。
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  AppPermissionStatus? _permissionStatus;
  bool _handlingScan = false;
  bool _requestingPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_checkInitialPermission());
    });
  }

  Future<void> _checkInitialPermission() async {
    final status = await ref
        .read(permissionServiceProvider)
        .checkCameraStatus();
    if (!mounted) {
      return;
    }
    setState(() => _permissionStatus = status);
  }

  Future<void> _handleRequestPermission() async {
    if (_requestingPermission) {
      return;
    }
    setState(() => _requestingPermission = true);
    try {
      final status = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref.read(permissionServiceProvider).requestCameraPermission(),
          );
      if (!mounted) {
        return;
      }
      setState(() => _permissionStatus = status);
    } finally {
      if (mounted) {
        setState(() => _requestingPermission = false);
      }
    }
  }

  Future<void> _handleOpenSettings() async {
    await ref
        .read(appLockProvider.notifier)
        .runSuspended(
          () => ref.read(permissionServiceProvider).openSystemSettings(),
        );
  }

  Future<void> _handleCodeDetected(String rawValue) async {
    if (_handlingScan || !mounted) {
      return;
    }
    _handlingScan = true;
    try {
      await ref
          .read(entryLinkCoordinatorProvider.notifier)
          .handleRawInput(
            rawValue,
            context: context,
            router: ref.read(appRouterProvider),
          );
    } finally {
      _handlingScan = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final status = _permissionStatus;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scannerTitle)),
      body: SafeArea(
        child: switch (status) {
          null => Center(child: Text(l10n.commonLoading)),
          AppPermissionStatus.granted => _buildScannerView(l10n, tokens),
          AppPermissionStatus.permanentlyDenied ||
          AppPermissionStatus.restricted => _buildPermanentDeniedCard(
            l10n,
            tokens,
          ),
          AppPermissionStatus.denied => _buildRationaleCard(l10n, tokens),
        },
      ),
    );
  }

  Widget _buildScannerView(AppLocalizations l10n, SolidThemeTokens tokens) {
    final cameraBuilder = ref.watch(scannerCameraBuilderProvider);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: cameraBuilder(
            context,
            (rawValue) => unawaited(_handleCodeDetected(rawValue)),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 32,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xB3000000),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              l10n.scannerScanHint,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRationaleCard(AppLocalizations l10n, SolidThemeTokens tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            key: const ValueKey<String>('scanner_rationale_card'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 44,
                    color: tokens.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.scannerRationaleTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.scannerRationaleBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey<String>(
                        'scanner_request_permission_button',
                      ),
                      onPressed: _requestingPermission
                          ? null
                          : () => unawaited(_handleRequestPermission()),
                      child: Text(l10n.scannerRequestPermissionButton),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPermanentDeniedCard(
    AppLocalizations l10n,
    SolidThemeTokens tokens,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            key: const ValueKey<String>('scanner_permanent_denied_card'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.no_photography_outlined,
                    size: 44,
                    color: tokens.warning,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.scannerPermanentDeniedTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.scannerPermanentDeniedBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey<String>(
                        'scanner_open_settings_button',
                      ),
                      onPressed: () => unawaited(_handleOpenSettings()),
                      child: Text(l10n.scannerOpenSettingsButton),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
