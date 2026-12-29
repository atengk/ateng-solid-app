/// 账号与安全中心页（内嵌弹窗绑手机、第三方身份管理、生物识别应用锁与注销入口）。
///
/// 手机号绑定与换绑严格采用 Modal Bottom Sheet 内嵌承载，不增设第 13 条独立路由。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../data/member_auth_models.dart';
import '../data/member_security_models.dart';
import '../providers/app_lock_provider.dart';
import '../providers/auth_session_provider.dart';
import '../providers/member_security_provider.dart';
import '../providers/tenant_boot_provider.dart';

/// 账号与安全页面。
class MemberSecurityPage extends ConsumerStatefulWidget {
  /// 构造账号与安全页面。
  const MemberSecurityPage({super.key});

  @override
  ConsumerState<MemberSecurityPage> createState() => _MemberSecurityPageState();
}

class _MemberSecurityPageState extends ConsumerState<MemberSecurityPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(ref.read(memberSecurityProvider.notifier).loadIdentities());
    });
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openBindPhoneSheet() async {
    final bound = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _BindPhoneBottomSheet(),
    );
    if (bound == true && mounted) {
      _showMessage(AppLocalizations.of(context).securityBindPhoneSuccess);
    }
  }

  Future<void> _handleBindChannel(String channelType) async {
    final l10n = AppLocalizations.of(context);
    try {
      if (channelType == MemberIdentityChannel.wechatApp) {
        await ref.read(memberSecurityProvider.notifier).bindWechatApp();
      } else if (channelType == MemberIdentityChannel.apple) {
        await ref.read(memberSecurityProvider.notifier).bindApple();
      } else {
        return;
      }
      _showMessage(l10n.securityIdentityBindSuccess);
    } on PlatformUnavailableException catch (error) {
      _showMessage(_mapPlatformError(l10n, channelType, error.reason));
    } on AppApiException catch (exception) {
      if (exception.code == AppErrorCodes.identityAlreadyBound) {
        _showMessage(l10n.securityIdentityConflictError);
      } else {
        _showMessage(exception.message);
      }
    }
  }

  Future<void> _handleUnbindChannel(MemberBoundIdentity identity) async {
    final l10n = AppLocalizations.of(context);
    if (!identity.unbindable) {
      _showMessage(l10n.securityIdentityLastCredentialHint);
      return;
    }
    final label = _channelLabel(l10n, identity.channelType);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.securityIdentityUnbindConfirmTitle),
        content: Text(l10n.securityIdentityUnbindConfirmBody(label)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('security_unbind_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await ref
          .read(memberSecurityProvider.notifier)
          .unbindIdentity(identity.channelType);
      _showMessage(l10n.securityIdentityUnbindSuccess);
    } on AppApiException catch (exception) {
      if (exception.code == AppErrorCodes.lastIdentityUnbindBlocked) {
        _showMessage(l10n.securityIdentityLastCredentialHint);
      } else {
        _showMessage(exception.message);
      }
    }
  }

  Future<void> _handleToggleAppLock(bool nextValue) async {
    final l10n = AppLocalizations.of(context);
    final lockNotifier = ref.read(appLockProvider.notifier);
    try {
      if (nextValue) {
        final ok = await lockNotifier.enable(
          localizedReason: l10n.securityAppLockEnableReason,
        );
        _showMessage(
          ok ? l10n.securityAppLockEnabledToast : l10n.securityAppLockFailed,
        );
      } else {
        final ok = await lockNotifier.disable(
          localizedReason: l10n.securityAppLockDisableReason,
        );
        _showMessage(
          ok ? l10n.securityAppLockDisabledToast : l10n.securityAppLockFailed,
        );
      }
    } on PlatformUnavailableException catch (error) {
      final message = switch (error.reason) {
        PlatformUnavailableReason.hardwareUnavailable =>
          l10n.securityAppLockUnsupported,
        PlatformUnavailableReason.notEnrolled =>
          l10n.securityAppLockNotEnrolled,
        PlatformUnavailableReason.userCancelled =>
          l10n.securityAppLockCancelled,
        _ => l10n.securityAppLockFailed,
      };
      _showMessage(message);
    }
  }

  String _channelLabel(AppLocalizations l10n, String channelType) {
    return switch (channelType) {
      MemberIdentityChannel.wechatMp => l10n.securityIdentityWechatMp,
      MemberIdentityChannel.wechatApp => l10n.securityIdentityWechatApp,
      MemberIdentityChannel.apple => l10n.securityIdentityApple,
      _ => channelType,
    };
  }

  String _mapPlatformError(
    AppLocalizations l10n,
    String channelType,
    PlatformUnavailableReason reason,
  ) {
    if (channelType == MemberIdentityChannel.apple) {
      return switch (reason) {
        PlatformUnavailableReason.userCancelled => l10n.platformAppleCancelled,
        PlatformUnavailableReason.unsupportedPlatform =>
          l10n.platformAppleUnsupported,
        _ => l10n.platformGenericFailed,
      };
    }
    return switch (reason) {
      PlatformUnavailableReason.missingConfig =>
        l10n.platformWechatMissingConfig,
      PlatformUnavailableReason.appNotInstalled =>
        l10n.platformWechatNotInstalled,
      PlatformUnavailableReason.userCancelled => l10n.platformWechatCancelled,
      _ => l10n.platformGenericFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final profile = ref.watch(authSessionProvider).profile;
    final securityState = ref.watch(memberSecurityProvider);
    final lockState = ref.watch(appLockProvider);
    final bootConfig = ref.watch(tenantBootProvider).config;
    final platform = ref.watch(targetPlatformProvider);
    final appleAvailable = ref
        .watch(appleAuthFacadeProvider)
        .isAvailable(platform);

    final phoneBound = profile?.phoneBound ?? false;
    final phoneDisplay =
        phoneBound && (profile?.phoneMasked?.isNotEmpty ?? false)
        ? profile!.phoneMasked!
        : l10n.profilePhoneUnbound;

    final wechatMp = securityState.findByChannel(
      MemberIdentityChannel.wechatMp,
    );
    final wechatApp = securityState.findByChannel(
      MemberIdentityChannel.wechatApp,
    );
    final apple = securityState.findByChannel(MemberIdentityChannel.apple);
    final showWechatAppRow =
        wechatApp != null || (bootConfig?.wechatAppEnabled ?? true);
    final showAppleRow = apple != null || appleAvailable;
    final hasAnyIdentityItem =
        securityState.errorMessage != null ||
        showWechatAppRow ||
        showAppleRow ||
        wechatMp != null;

    final identityRows = <Widget>[
      if (securityState.errorMessage != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.securityIdentityLoadFailed,
                  style: TextStyle(color: tokens.warning),
                ),
              ),
              TextButton(
                onPressed: () => unawaited(
                  ref.read(memberSecurityProvider.notifier).loadIdentities(),
                ),
                child: Text(l10n.commonRetry),
              ),
            ],
          ),
        ),
      if (showWechatAppRow)
        _IdentityTile(
          channelType: MemberIdentityChannel.wechatApp,
          label: l10n.securityIdentityWechatApp,
          icon: Icons.chat_bubble_outline_rounded,
          identity: wechatApp,
          busy: securityState.busy,
          onBind: () =>
              unawaited(_handleBindChannel(MemberIdentityChannel.wechatApp)),
          onUnbind: wechatApp == null
              ? null
              : () => unawaited(_handleUnbindChannel(wechatApp)),
        ),
      if (showAppleRow)
        _IdentityTile(
          channelType: MemberIdentityChannel.apple,
          label: l10n.securityIdentityApple,
          icon: Icons.apple_rounded,
          identity: apple,
          busy: securityState.busy,
          onBind: () =>
              unawaited(_handleBindChannel(MemberIdentityChannel.apple)),
          onUnbind: apple == null
              ? null
              : () => unawaited(_handleUnbindChannel(apple)),
        ),
      if (wechatMp != null)
        _IdentityTile(
          channelType: MemberIdentityChannel.wechatMp,
          label: l10n.securityIdentityWechatMp,
          icon: Icons.qr_code_rounded,
          identity: wechatMp,
          busy: securityState.busy,
          onBind: null,
          onUnbind: () => unawaited(_handleUnbindChannel(wechatMp)),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.securityTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _SectionHeading(text: l10n.securitySectionPhone),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.phone_iphone_rounded,
                  color: tokens.primary,
                ),
                title: Text(l10n.securityPhoneBoundLabel),
                subtitle: Text(
                  phoneDisplay,
                  style: SolidTheme.tabularFigures(
                    TextStyle(color: tokens.textSecondary),
                  ),
                ),
                trailing: OutlinedButton(
                  key: const ValueKey<String>('security_bind_phone_button'),
                  onPressed: () => unawaited(_openBindPhoneSheet()),
                  child: Text(
                    phoneBound
                        ? l10n.securityPhoneChangeAction
                        : l10n.securityPhoneBindAction,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeading(text: l10n.securitySectionIdentities),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: hasAnyIdentityItem
                    ? Column(
                        children: <Widget>[
                          for (
                            var i = 0;
                            i < identityRows.length;
                            i++
                          ) ...<Widget>[
                            if (i > 0) Divider(height: 1, color: tokens.border),
                            identityRows[i],
                          ],
                        ],
                      )
                    : ListTile(
                        key: const ValueKey<String>(
                          'security_identity_empty_hint',
                        ),
                        leading: Icon(
                          Icons.link_off_rounded,
                          color: tokens.textSecondary,
                        ),
                        title: Text(
                          l10n.securityIdentityEmptyHint,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeading(text: l10n.securitySectionAppLock),
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                key: const ValueKey<String>('security_app_lock_switch'),
                secondary: Icon(
                  Icons.fingerprint_rounded,
                  color: tokens.primary,
                ),
                title: Text(l10n.securityAppLockTitle),
                subtitle: Text(l10n.securityAppLockDesc),
                value: lockState.enabled,
                onChanged: (value) => unawaited(_handleToggleAppLock(value)),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeading(text: l10n.securitySectionDanger),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                key: const ValueKey<String>('security_delete_account_tile'),
                leading: Icon(
                  Icons.person_remove_outlined,
                  color: tokens.price,
                ),
                title: Text(
                  l10n.securityDeleteAccountTitle,
                  style: TextStyle(color: tokens.price),
                ),
                subtitle: Text(l10n.securityDeleteAccountDesc),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    unawaited(context.push(AppRoutes.memberAccountDelete)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityTile extends StatelessWidget {
  const _IdentityTile({
    required this.channelType,
    required this.label,
    required this.icon,
    required this.identity,
    required this.busy,
    required this.onBind,
    required this.onUnbind,
  });

  final String channelType;
  final String label;
  final IconData icon;
  final MemberBoundIdentity? identity;
  final bool busy;
  final VoidCallback? onBind;
  final VoidCallback? onUnbind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final bound = identity;

    return ListTile(
      leading: Icon(icon, color: tokens.primary),
      title: Text(label),
      subtitle: Text(
        bound == null
            ? l10n.securityIdentityUnbound
            : (bound.unbindable
                  ? l10n.securityIdentityBound
                  : '${l10n.securityIdentityBound} · ${l10n.securityIdentityLastCredentialHint}'),
        style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
      ),
      trailing: bound == null
          ? (onBind == null
                ? null
                : OutlinedButton(
                    key: ValueKey<String>(
                      'security_bind_${channelType}_button',
                    ),
                    onPressed: busy ? null : onBind,
                    child: Text(l10n.securityIdentityBindAction),
                  ))
          : OutlinedButton(
              key: ValueKey<String>('security_unbind_${channelType}_button'),
              onPressed: (busy || !bound.unbindable) ? null : onUnbind,
              child: Text(l10n.securityIdentityUnbindAction),
            ),
    );
  }
}

class _BindPhoneBottomSheet extends ConsumerStatefulWidget {
  const _BindPhoneBottomSheet();

  @override
  ConsumerState<_BindPhoneBottomSheet> createState() =>
      _BindPhoneBottomSheetState();
}

class _BindPhoneBottomSheetState extends ConsumerState<_BindPhoneBottomSheet> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  Timer? _timer;
  int _countdown = 0;
  bool _sending = false;
  bool _submitting = false;
  String? _inlineError;

  static final RegExp _phoneRegex = RegExp(r'^\d{6,20}$');

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _countdown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown <= 1) {
        timer.cancel();
        setState(() => _countdown = 0);
        return;
      }
      setState(() => _countdown--);
    });
  }

  Future<void> _handleSend() async {
    if (_sending || _countdown > 0) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final phone = _phoneController.text.trim();
    if (!_phoneRegex.hasMatch(phone)) {
      setState(() => _inlineError = l10n.loginPhoneInvalid);
      return;
    }
    setState(() {
      _sending = true;
      _inlineError = null;
    });
    try {
      final result = await ref
          .read(authSessionProvider.notifier)
          .sendSmsCode(
            SmsSendPayload(phone: phone, scene: MemberSmsScene.bindPhone),
          );
      if (!mounted) {
        return;
      }
      _startCountdown(result.cooldownSeconds);
    } on AppApiException catch (exception) {
      if (mounted) {
        setState(() => _inlineError = exception.message);
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Future<void> _handleSubmit() async {
    if (_submitting) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final phone = _phoneController.text.trim();
    final code = _codeController.text.trim();
    if (!_phoneRegex.hasMatch(phone)) {
      setState(() => _inlineError = l10n.loginPhoneInvalid);
      return;
    }
    if (code.isEmpty) {
      setState(() => _inlineError = l10n.loginSmsCodeRequired);
      return;
    }
    setState(() {
      _submitting = true;
      _inlineError = null;
    });
    try {
      await ref
          .read(memberSecurityProvider.notifier)
          .bindPhone(MemberBindPhonePayload(phone: phone, code: code));
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on AppApiException catch (exception) {
      if (!mounted) {
        return;
      }
      setState(() {
        _inlineError = exception.code == AppErrorCodes.phoneAlreadyBound
            ? l10n.securityPhoneConflictError
            : exception.message;
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.securityBindPhoneSheetTitle,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey<String>('bind_phone_input'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.loginPhoneLabel,
              hintText: l10n.loginPhoneHint,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('bind_phone_code_input'),
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.loginSmsCodeLabel,
                    hintText: l10n.loginSmsCodeHint,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                key: const ValueKey<String>('bind_phone_send_button'),
                onPressed: (_sending || _countdown > 0)
                    ? null
                    : () => unawaited(_handleSend()),
                child: Text(
                  _countdown > 0
                      ? l10n.loginSmsCountdown(_countdown)
                      : l10n.loginSmsSendButton,
                  style: SolidTheme.tabularFigures(
                    const TextStyle(fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          if (_inlineError != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey<String>('bind_phone_error_banner'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.price.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tokens.price.withValues(alpha: 0.35)),
              ),
              child: Text(
                _inlineError!,
                style: TextStyle(fontSize: 13, color: tokens.price),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            key: const ValueKey<String>('bind_phone_submit_button'),
            onPressed: _submitting ? null : () => unawaited(_handleSubmit()),
            child: Text(l10n.securityBindPhoneSubmit),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.text});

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
