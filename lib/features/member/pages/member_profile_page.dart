/// 个人资料与头像编辑页（需登录，支持原生缩放选图 + `<= 2MB` 前置拦截）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_result.dart';
import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../../l10n/app_localizations.dart';
import '../data/member_auth_models.dart';
import '../providers/app_lock_provider.dart';
import '../providers/auth_session_provider.dart';

/// 会员个人资料编辑页面。
class MemberProfilePage extends ConsumerStatefulWidget {
  /// 构造个人资料页面。
  const MemberProfilePage({super.key});

  @override
  ConsumerState<MemberProfilePage> createState() => _MemberProfilePageState();
}

class _MemberProfilePageState extends ConsumerState<MemberProfilePage> {
  final TextEditingController _nicknameController = TextEditingController();
  int _selectedGender = 2;
  String? _nicknameError;
  bool _saving = false;
  bool _uploadingAvatar = false;
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(authSessionProvider).profile;
    if (profile != null) {
      _nicknameController.text = profile.nickname;
      _selectedGender = profile.gender;
      _hydrated = true;
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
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

  Future<void> _pickAndUploadAvatar() async {
    if (_uploadingAvatar) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              key: const ValueKey<String>('profile_avatar_gallery_option'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.profileAvatarFromGallery),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              key: const ValueKey<String>('profile_avatar_camera_option'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.profileAvatarFromCamera),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) {
      return;
    }

    setState(() => _uploadingAvatar = true);
    try {
      final image = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () =>
                ref.read(imagePickerFacadeProvider).pickAvatar(source: source),
          );
      if (image == null || !mounted) {
        return;
      }
      await ref.read(authSessionProvider.notifier).uploadAvatar(image);
      _showMessage(l10n.profileAvatarUploadSuccess);
    } on AvatarTooLargeException {
      _showMessage(l10n.profileAvatarTooLarge);
    } on PlatformUnavailableException {
      _showMessage(l10n.platformGenericFailed);
    } on AppApiException catch (exception) {
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _uploadingAvatar = false);
      }
    }
  }

  Future<void> _handleSave() async {
    if (_saving) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty || nickname.length > 64) {
      setState(() => _nicknameError = l10n.profileNicknameInvalid);
      return;
    }
    setState(() {
      _nicknameError = null;
      _saving = true;
    });

    try {
      await ref
          .read(authSessionProvider.notifier)
          .updateProfile(
            MemberProfileUpdatePayload(
              nickname: nickname,
              gender: _selectedGender,
            ),
          );
      _showMessage(l10n.profileSaveSuccess);
    } on AppApiException catch (exception) {
      _showMessage(exception.message);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _formatRegisterChannel(AppLocalizations l10n, String raw) {
    return switch (raw.trim().toUpperCase()) {
      'SMS' || 'PHONE' => l10n.profileChannelSms,
      'WECHAT_MP' => l10n.profileChannelWechatMp,
      'WECHAT_APP' => l10n.profileChannelWechatApp,
      'APPLE' => l10n.profileChannelApple,
      'MOCK' => l10n.profileChannelMock,
      _ => raw,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final profile = ref.watch(authSessionProvider).profile;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;

    if (profile != null && !_hydrated) {
      _nicknameController.text = profile.nickname;
      _selectedGender = profile.gender;
      _hydrated = true;
    }

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: Center(child: Text(l10n.commonLoading)),
      );
    }

    final avatarUrl = profile.avatarUrl?.trim() ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: <Widget>[
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: avatarUrl.isEmpty
                          ? CircleAvatar(
                              radius: 42,
                              backgroundColor: tokens.primarySoft,
                              child: Icon(
                                Icons.person_outline_rounded,
                                size: 40,
                                color: tokens.primary,
                              ),
                            )
                          : SolidNetworkImage(
                              url: avatarUrl,
                              baseUrl: baseUrl,
                              width: 84,
                              height: 84,
                              memCacheWidth: 256,
                              borderRadius: BorderRadius.circular(42),
                            ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey<String>(
                        'profile_change_avatar_button',
                      ),
                      onPressed: _uploadingAvatar
                          ? null
                          : () => unawaited(_pickAndUploadAvatar()),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(l10n.profileAvatarChange),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      key: const ValueKey<String>('profile_nickname_input'),
                      controller: _nicknameController,
                      maxLength: 64,
                      onChanged: (_) {
                        if (_nicknameError != null) {
                          setState(() => _nicknameError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: l10n.profileNicknameLabel,
                        hintText: l10n.profileNicknameHint,
                        errorText: _nicknameError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.profileGenderLabel,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<int>>[
                        ButtonSegment<int>(
                          value: 0,
                          label: Text(l10n.profileGenderMale),
                        ),
                        ButtonSegment<int>(
                          value: 1,
                          label: Text(l10n.profileGenderFemale),
                        ),
                        ButtonSegment<int>(
                          value: 2,
                          label: Text(l10n.profileGenderUnknown),
                        ),
                      ],
                      selected: <int>{_selectedGender},
                      onSelectionChanged: (selection) =>
                          setState(() => _selectedGender = selection.first),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const ValueKey<String>('profile_save_button'),
                      onPressed: _saving
                          ? null
                          : () => unawaited(_handleSave()),
                      child: Text(l10n.profileSaveButton),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    _InfoRow(
                      label: l10n.profilePhoneLabel,
                      value:
                          profile.phoneBound &&
                              (profile.phoneMasked?.isNotEmpty ?? false)
                          ? profile.phoneMasked!
                          : l10n.profilePhoneUnbound,
                      tabular: true,
                    ),
                    Divider(height: 18, color: tokens.border),
                    _InfoRow(
                      label: l10n.profileMemberNoLabel,
                      value: profile.memberNo,
                      tabular: true,
                    ),
                    Divider(height: 18, color: tokens.border),
                    _InfoRow(
                      label: l10n.profileRegisterChannelLabel,
                      value: _formatRegisterChannel(
                        l10n,
                        profile.registerChannel,
                      ),
                    ),
                    if (profile.createTime.isNotEmpty) ...<Widget>[
                      Divider(height: 18, color: tokens.border),
                      _InfoRow(
                        label: l10n.profileCreateTimeLabel,
                        value: profile.createTime,
                        tabular: true,
                      ),
                    ],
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    final baseValueStyle = TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: tokens.textPrimary,
    );
    return Row(
      children: <Widget>[
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: tokens.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: tabular
                ? SolidTheme.tabularFigures(baseValueStyle)
                : baseValueStyle,
          ),
        ),
      ],
    );
  }
}
