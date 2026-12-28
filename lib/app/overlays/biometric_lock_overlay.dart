/// 生物识别应用锁全屏遮罩覆层（屏蔽返回键 + 底部逃生口防死锁）。
///
/// 挂载于 `GlobalOverlayHost`（位于 `Navigator` 上层），因此退出逃生确认采用
/// 组件内联确认面板而非 `showDialog`，确保任何路由状态下均零上下文异常。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_exceptions.dart';
import '../../core/platform/platform_providers.dart';
import '../../core/theme/solid_theme_tokens.dart';
import '../../core/widgets/solid_brand_mark.dart';
import '../../features/member/providers/app_lock_provider.dart';
import '../../l10n/app_localizations.dart';

/// 生物识别应用锁遮罩组件。
class BiometricLockOverlay extends ConsumerStatefulWidget {
  /// 构造应用锁遮罩。
  const BiometricLockOverlay({super.key});

  @override
  ConsumerState<BiometricLockOverlay> createState() =>
      _BiometricLockOverlayState();
}

class _BiometricLockOverlayState extends ConsumerState<BiometricLockOverlay> {
  bool _busy = false;
  bool _confirmingLogout = false;
  String? _statusHint;

  Future<void> _handleUnlock() async {
    if (_busy) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _statusHint = null;
    });
    try {
      final ok = await ref
          .read(appLockProvider.notifier)
          .unlock(localizedReason: l10n.securityAppLockUnlockReason);
      if (!ok && mounted) {
        setState(() => _statusHint = l10n.securityAppLockFailed);
      }
    } on PlatformUnavailableException catch (error) {
      if (!mounted) {
        return;
      }
      final hint = switch (error.reason) {
        PlatformUnavailableReason.userCancelled =>
          l10n.securityAppLockCancelled,
        PlatformUnavailableReason.notEnrolled =>
          l10n.securityAppLockNotEnrolled,
        PlatformUnavailableReason.hardwareUnavailable =>
          l10n.securityAppLockUnsupported,
        _ => l10n.securityAppLockFailed,
      };
      setState(() => _statusHint = hint);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _handleEscapeLogout() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(appLockProvider.notifier).escapeHatchLogout();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _confirmingLogout = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);

    return PopScope(
      canPop: false,
      child: Material(
        color: tokens.bgCanvas,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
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
                            Icons.lock_outline_rounded,
                            size: 30,
                            color: tokens.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _confirmingLogout
                              ? l10n.biometricEscapeConfirmTitle
                              : l10n.biometricOverlayTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _confirmingLogout
                              ? l10n.biometricEscapeConfirmBody
                              : l10n.biometricOverlayBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                        if (_statusHint != null) ...<Widget>[
                          const SizedBox(height: 12),
                          Text(
                            _statusHint!,
                            key: const ValueKey<String>(
                              'biometric_overlay_hint',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: tokens.warning,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (_confirmingLogout) ...<Widget>[
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              key: const ValueKey<String>(
                                'biometric_escape_confirm_button',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.price,
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => unawaited(_handleEscapeLogout()),
                              child: Text(l10n.commonConfirm),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(
                                      () => _confirmingLogout = false,
                                    ),
                              child: Text(l10n.commonCancel),
                            ),
                          ),
                        ] else ...<Widget>[
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: const ValueKey<String>(
                                'biometric_unlock_button',
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => unawaited(_handleUnlock()),
                              icon: const Icon(Icons.fingerprint_rounded),
                              label: Text(l10n.biometricOverlayUnlockButton),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            key: const ValueKey<String>(
                              'biometric_escape_logout_button',
                            ),
                            onPressed: _busy
                                ? null
                                : () =>
                                      setState(() => _confirmingLogout = true),
                            child: Text(
                              l10n.biometricOverlayEscapeButton,
                              style: TextStyle(color: tokens.textSecondary),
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
      ),
    );
  }
}
