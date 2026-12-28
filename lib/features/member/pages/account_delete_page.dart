/// 双轨即时自助账号注销向导页（已绑手机短信轨 / 纯三方强确认轨）。
///
/// 关键分支：
/// - `127026`：在途订单或售后阻断，停留在向导页并醒目呈现服务端具体原因；
/// - `127027`：纯三方超出近期认证窗口，弹窗引导跳转 `/login?reauth=1&redirect=/member/account-delete`；
/// - 注销成功后清安全存储、会话、购物车与应用锁，保留隐私同意与外观/语言偏好后回游客首页。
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
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../data/member_auth_models.dart';
import '../data/member_security_models.dart';
import '../providers/auth_session_provider.dart';
import '../providers/member_security_provider.dart';

/// 自助账号注销向导页面。
class AccountDeletePage extends ConsumerStatefulWidget {
  /// 构造注销向导页。
  const AccountDeletePage({super.key});

  @override
  ConsumerState<AccountDeletePage> createState() => _AccountDeletePageState();
}

class _AccountDeletePageState extends ConsumerState<AccountDeletePage> {
  final TextEditingController _smsController = TextEditingController();
  Timer? _timer;
  int _countdown = 0;
  bool _sendingSms = false;
  bool _submitting = false;
  bool _confirmedRisk = false;
  String? _blockedReason;

  @override
  void dispose() {
    _timer?.cancel();
    _smsController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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

  Future<void> _handleSendDeleteSms() async {
    if (_sendingSms || _countdown > 0) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _sendingSms = true;
      _blockedReason = null;
    });
    try {
      // 已绑手机轨严格留空 phone，由服务端自动读取当前会话本人已绑定号码。
      final result = await ref
          .read(authSessionProvider.notifier)
          .sendSmsCode(
            const SmsSendPayload(scene: MemberSmsScene.deleteAccount),
          );
      if (!mounted) {
        return;
      }
      _startCountdown(result.cooldownSeconds);
      _showMessage(l10n.loginSmsSendSuccess);
    } on AppApiException catch (exception) {
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _sendingSms = false);
      }
    }
  }

  Future<void> _handleSubmitDelete({required bool phoneBound}) async {
    if (_submitting || !_confirmedRisk) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final smsCode = phoneBound ? _smsController.text.trim() : null;
    if (phoneBound && (smsCode == null || smsCode.isEmpty)) {
      _showMessage(l10n.loginSmsCodeRequired);
      return;
    }

    setState(() {
      _submitting = true;
      _blockedReason = null;
    });

    try {
      await ref
          .read(memberSecurityProvider.notifier)
          .deleteAccount(
            MemberDeleteAccountPayload(smsCode: smsCode, confirmed: true),
          );
      if (!mounted) {
        return;
      }
      _showMessage(l10n.deleteAccountSuccessToast);
      context.go(AppRoutes.home);
    } on AppApiException catch (exception) {
      if (!mounted) {
        return;
      }
      if (exception.code == AppErrorCodes.accountDeleteBlocked) {
        setState(() => _blockedReason = exception.message);
        return;
      }
      if (exception.code == AppErrorCodes.accountDeleteReauthRequired) {
        await _promptReauthDialog(l10n);
        return;
      }
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _promptReauthDialog(AppLocalizations l10n) async {
    final goReauth = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey<String>('delete_account_reauth_dialog'),
        title: Text(l10n.deleteAccountReauthTitle),
        content: Text(l10n.deleteAccountReauthBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('delete_account_reauth_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAccountReauthButton),
          ),
        ],
      ),
    );
    if (goReauth == true && mounted) {
      context.go(
        AppRoutes.buildLoginLocation(
          redirect: AppRoutes.memberAccountDelete,
          reauth: true,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final profile = ref.watch(authSessionProvider).profile;

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.deleteAccountTitle)),
        body: Center(child: Text(l10n.commonLoading)),
      );
    }

    final phoneBound = profile.phoneBound;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteAccountTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.warning_amber_rounded, color: tokens.price),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.deleteAccountRiskTitle,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: tokens.price,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _RiskItem(text: l10n.deleteAccountRiskAnonymize),
                    const SizedBox(height: 8),
                    _RiskItem(text: l10n.deleteAccountRiskRelease),
                    const SizedBox(height: 8),
                    _RiskItem(text: l10n.deleteAccountRiskLogout),
                    const SizedBox(height: 8),
                    _RiskItem(text: l10n.deleteAccountRiskNewAccount),
                  ],
                ),
              ),
            ),
            if (_blockedReason != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                key: const ValueKey<String>('delete_account_blocked_banner'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.price.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: tokens.price.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.deleteAccountBlockedTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: tokens.price,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _blockedReason!,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: phoneBound
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.deleteAccountPhoneTrackTitle,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.deleteAccountPhoneTrackBody(
                              profile.phoneMasked ?? '-',
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: TextField(
                                  key: const ValueKey<String>(
                                    'delete_account_sms_input',
                                  ),
                                  controller: _smsController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: l10n.loginSmsCodeLabel,
                                    hintText: l10n.loginSmsCodeHint,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton(
                                key: const ValueKey<String>(
                                  'delete_account_send_sms_button',
                                ),
                                onPressed: (_sendingSms || _countdown > 0)
                                    ? null
                                    : () => unawaited(_handleSendDeleteSms()),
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
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.deleteAccountThirdPartyTrackTitle,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.deleteAccountThirdPartyTrackBody,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: CheckboxListTile(
                key: const ValueKey<String>('delete_account_confirm_checkbox'),
                value: _confirmedRisk,
                onChanged: (value) =>
                    setState(() => _confirmedRisk = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  l10n.deleteAccountConfirmCheckbox,
                  style: TextStyle(fontSize: 13, color: tokens.textPrimary),
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const ValueKey<String>('delete_account_submit_button'),
              style: FilledButton.styleFrom(backgroundColor: tokens.price),
              onPressed: (!_confirmedRisk || _submitting)
                  ? null
                  : () =>
                        unawaited(_handleSubmitDelete(phoneBound: phoneBound)),
              child: Text(l10n.deleteAccountSubmitButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _RiskItem extends StatelessWidget {
  const _RiskItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(Icons.circle, size: 7, color: tokens.price),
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
