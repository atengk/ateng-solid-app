/// 四态会员登录页（短信 / 微信 App / Sign in with Apple / 服务端受控模拟登录）。
///
/// 关键约束：
/// - 所有登录与发码操作统一强制前置勾选《用户服务协议》与《隐私保护政策》；
/// - Sign in with Apple 仅在 iOS 且服务端能力位开启时渲染官方样式按钮；
/// - 模拟登录区完全信任服务端 `bootConfig.mockLoginEnabled`（不硬编码构建模式屏蔽）；
/// - 携带 `reauth=1` 进入时展示近期身份复验横幅，重登成功后直返清洗后的 `redirect`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_result.dart';
import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/widgets/solid_brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../data/member_auth_models.dart';
import '../providers/app_lock_provider.dart';
import '../providers/auth_session_provider.dart';
import '../providers/tenant_boot_provider.dart';

/// 会员登录页面。
class LoginPage extends ConsumerStatefulWidget {
  /// 构造登录页。
  const LoginPage({
    super.key,
    this.redirectTarget = AppRoutes.home,
    this.reauth = false,
  });

  /// 登录成功后回跳的站内相对路径（已通过白名单清洗）。
  final String redirectTarget;

  /// 是否为近期身份复验模式（`reauth=1`）。
  final bool reauth;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _smsCodeController = TextEditingController();
  final TextEditingController _mockPhoneController = TextEditingController();
  final TextEditingController _mockNicknameController = TextEditingController();

  bool _agreed = false;
  bool _highlightAgreement = false;
  bool _submitting = false;
  bool _sendingSms = false;
  int _countdownSeconds = 0;
  Timer? _countdownTimer;

  static final RegExp _phoneRegex = RegExp(r'^\d{6,20}$');

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _smsCodeController.dispose();
    _mockPhoneController.dispose();
    _mockNicknameController.dispose();
    super.dispose();
  }

  bool _ensureAgreementAccepted() {
    if (_agreed) {
      return true;
    }
    setState(() => _highlightAgreement = true);
    _showMessage(AppLocalizations.of(context).loginAgreementRequiredToast);
    return false;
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
    _countdownTimer?.cancel();
    setState(() => _countdownSeconds = seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownSeconds <= 1) {
        timer.cancel();
        setState(() => _countdownSeconds = 0);
        return;
      }
      setState(() => _countdownSeconds--);
    });
  }

  Future<void> _handleSendSms() async {
    if (_sendingSms || _countdownSeconds > 0 || !_ensureAgreementAccepted()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final phone = _phoneController.text.trim();
    if (!_phoneRegex.hasMatch(phone)) {
      _showMessage(l10n.loginPhoneInvalid);
      return;
    }

    setState(() => _sendingSms = true);
    try {
      final result = await ref
          .read(authSessionProvider.notifier)
          .sendSmsCode(SmsSendPayload(phone: phone));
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

  Future<void> _handleSmsLogin() async {
    if (_submitting || !_ensureAgreementAccepted()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final phone = _phoneController.text.trim();
    final code = _smsCodeController.text.trim();
    if (!_phoneRegex.hasMatch(phone)) {
      _showMessage(l10n.loginPhoneInvalid);
      return;
    }
    if (code.isEmpty) {
      _showMessage(l10n.loginSmsCodeRequired);
      return;
    }
    await _runLogin(
      () => ref
          .read(authSessionProvider.notifier)
          .loginBySms(SmsLoginPayload(phone: phone, code: code)),
    );
  }

  Future<void> _handleWechatLogin() async {
    if (_submitting || !_ensureAgreementAccepted()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final env = ref.read(appEnvProvider);
    setState(() => _submitting = true);
    try {
      final authCode = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref.read(wechatAuthFacadeProvider).requestAuthCode(env: env),
          );
      await ref
          .read(authSessionProvider.notifier)
          .loginByWechatApp(
            WxAppLoginPayload(
              code: authCode,
              appId: env.wechatAppId.trim().isEmpty ? null : env.wechatAppId,
            ),
          );
      _onLoginSucceeded();
    } on PlatformUnavailableException catch (error) {
      _showMessage(_mapWechatError(l10n, error.reason));
    } on AppApiException catch (exception) {
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _handleAppleLogin() async {
    if (_submitting || !_ensureAgreementAccepted()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final platform = ref.read(targetPlatformProvider);
    setState(() => _submitting = true);
    try {
      final credential = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref
                .read(appleAuthFacadeProvider)
                .requestCredential(platform: platform),
          );
      await ref
          .read(authSessionProvider.notifier)
          .loginByApple(
            AppleLoginPayload(
              identityToken: credential.identityToken,
              authorizationCode: credential.authorizationCode,
              rawNonce: credential.rawNonce,
              nonce: credential.nonce,
              nickname: credential.nickname,
            ),
          );
      _onLoginSucceeded();
    } on PlatformUnavailableException catch (error) {
      _showMessage(_mapAppleError(l10n, error.reason));
    } on AppApiException catch (exception) {
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _handleMockLogin() async {
    if (_submitting || !_ensureAgreementAccepted()) {
      return;
    }
    final phone = _mockPhoneController.text.trim();
    final nickname = _mockNicknameController.text.trim();
    await _runLogin(
      () => ref
          .read(authSessionProvider.notifier)
          .loginByMock(
            MockLoginPayload(
              phone: phone.isEmpty ? null : phone,
              nickname: nickname.isEmpty ? null : nickname,
            ),
          ),
    );
  }

  Future<void> _runLogin(Future<MemberLoginResult> Function() action) async {
    setState(() => _submitting = true);
    try {
      await action();
      _onLoginSucceeded();
    } on AppApiException catch (exception) {
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _onLoginSucceeded() {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    _showMessage(l10n.loginSuccessToast);
    context.go(widget.redirectTarget);
  }

  String _mapWechatError(
    AppLocalizations l10n,
    PlatformUnavailableReason reason,
  ) {
    return switch (reason) {
      PlatformUnavailableReason.missingConfig =>
        l10n.platformWechatMissingConfig,
      PlatformUnavailableReason.appNotInstalled =>
        l10n.platformWechatNotInstalled,
      PlatformUnavailableReason.userCancelled => l10n.platformWechatCancelled,
      _ => l10n.platformGenericFailed,
    };
  }

  String _mapAppleError(
    AppLocalizations l10n,
    PlatformUnavailableReason reason,
  ) {
    return switch (reason) {
      PlatformUnavailableReason.userCancelled => l10n.platformAppleCancelled,
      PlatformUnavailableReason.unsupportedPlatform =>
        l10n.platformAppleUnsupported,
      _ => l10n.platformGenericFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final bootConfig = ref.watch(tenantBootProvider).config;
    final authState = ref.watch(authSessionProvider);
    final platform = ref.watch(targetPlatformProvider);
    final appleFacade = ref.watch(appleAuthFacadeProvider);

    final showSms = bootConfig?.smsLoginEnabled ?? false;
    final showWechat = bootConfig?.wechatAppEnabled ?? false;
    final showApple =
        appleFacade.isAvailable(platform) &&
        (bootConfig?.appleLoginEnabled ?? false);
    final showMock = bootConfig?.mockLoginEnabled ?? false;
    final hasAnyMethod = showSms || showWechat || showApple || showMock;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.loginTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: <Widget>[
                    SolidBrandMark(size: 48, brand: brand),
                    const SizedBox(height: 12),
                    Text(
                      brand.shortName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.loginSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.reauth) ...<Widget>[
              const SizedBox(height: 8),
              _BannerCard(
                key: const ValueKey<String>('login_reauth_banner'),
                icon: Icons.verified_user_outlined,
                color: tokens.warning,
                title: l10n.loginReauthBannerTitle,
                body: l10n.loginReauthBannerBody,
              ),
            ],
            if (authState.notice != AuthSessionNotice.none) ...<Widget>[
              const SizedBox(height: 8),
              _BannerCard(
                key: const ValueKey<String>('login_notice_banner'),
                icon: Icons.info_outline_rounded,
                color: authState.notice == AuthSessionNotice.accountDisabled
                    ? tokens.price
                    : tokens.warning,
                body: authState.notice == AuthSessionNotice.accountDisabled
                    ? l10n.loginAccountDisabledNotice
                    : l10n.loginSessionExpiredNotice,
              ),
            ],
            const SizedBox(height: 14),
            if (!hasAnyMethod)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    l10n.loginNoMethodHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                ),
              ),
            if (showSms) ...<Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextField(
                        key: const ValueKey<String>('login_phone_input'),
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: l10n.loginPhoneLabel,
                          hintText: l10n.loginPhoneHint,
                          prefixIcon: const Icon(Icons.phone_iphone_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              key: const ValueKey<String>(
                                'login_sms_code_input',
                              ),
                              controller: _smsCodeController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l10n.loginSmsCodeLabel,
                                hintText: l10n.loginSmsCodeHint,
                                prefixIcon: const Icon(Icons.pin_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            key: const ValueKey<String>(
                              'login_sms_send_button',
                            ),
                            onPressed: (_sendingSms || _countdownSeconds > 0)
                                ? null
                                : () => unawaited(_handleSendSms()),
                            child: Text(
                              _countdownSeconds > 0
                                  ? l10n.loginSmsCountdown(_countdownSeconds)
                                  : l10n.loginSmsSendButton,
                              style: SolidTheme.tabularFigures(
                                const TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const ValueKey<String>('login_sms_submit_button'),
                        onPressed: _submitting
                            ? null
                            : () => unawaited(_handleSmsLogin()),
                        child: Text(l10n.loginSmsSubmitButton),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (showWechat || showApple) ...<Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.loginThirdPartySection,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (showWechat)
                        OutlinedButton.icon(
                          key: const ValueKey<String>('login_wechat_button'),
                          onPressed: _submitting
                              ? null
                              : () => unawaited(_handleWechatLogin()),
                          icon: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: tokens.success,
                          ),
                          label: Text(l10n.loginWechatButton),
                        ),
                      if (showWechat && showApple) const SizedBox(height: 10),
                      if (showApple)
                        SignInWithAppleButton(
                          key: const ValueKey<String>('login_apple_button'),
                          text: l10n.loginAppleButton,
                          style: Theme.of(context).brightness == Brightness.dark
                              ? SignInWithAppleButtonStyle.white
                              : SignInWithAppleButtonStyle.black,
                          onPressed: () {
                            if (!_submitting) {
                              unawaited(_handleAppleLogin());
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (showMock) ...<Widget>[
              Card(
                key: const ValueKey<String>('login_mock_section'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.science_outlined,
                            size: 18,
                            color: tokens.warning,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.loginMockSectionTitle,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.loginMockSectionHint,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey<String>('login_mock_phone_input'),
                        controller: _mockPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: l10n.loginMockPhoneLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const ValueKey<String>(
                          'login_mock_nickname_input',
                        ),
                        controller: _mockNicknameController,
                        decoration: InputDecoration(
                          labelText: l10n.loginMockNicknameLabel,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonal(
                        key: const ValueKey<String>('login_mock_submit_button'),
                        onPressed: _submitting
                            ? null
                            : () => unawaited(_handleMockLogin()),
                        child: Text(l10n.loginMockSubmitButton),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            AnimatedContainer(
              key: const ValueKey<String>('login_agreement_container'),
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _highlightAgreement
                    ? tokens.price.withValues(alpha: 0.08)
                    : tokens.bgSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _highlightAgreement ? tokens.price : tokens.border,
                  width: _highlightAgreement ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Checkbox(
                    key: const ValueKey<String>('login_agreement_checkbox'),
                    value: _agreed,
                    onChanged: (value) {
                      setState(() {
                        _agreed = value ?? false;
                        if (_agreed) {
                          _highlightAgreement = false;
                        }
                      });
                    },
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            l10n.loginAgreementPrefix,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tokens.textSecondary,
                            ),
                          ),
                          InkWell(
                            onTap: () =>
                                unawaited(context.push(AppRoutes.legalTerms)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Text(
                                l10n.legalTermsTitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.primary,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            l10n.loginAgreementAnd,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tokens.textSecondary,
                            ),
                          ),
                          InkWell(
                            onTap: () =>
                                unawaited(context.push(AppRoutes.legalPrivacy)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Text(
                                l10n.legalPrivacyTitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    super.key,
    required this.icon,
    required this.color,
    this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String? title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (title != null && title!.isNotEmpty) ...<Widget>[
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
