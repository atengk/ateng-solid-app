/// 账号安全治理控制器（手机号绑定、第三方身份管理与即时自助账号注销）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/platform/platform_providers.dart';
import '../data/member_api.dart';
import '../data/member_security_models.dart';
import 'app_lock_provider.dart';
import 'auth_session_provider.dart';

/// 账号安全页面状态快照。
final class MemberSecurityState {
  /// 构造安全状态快照。
  const MemberSecurityState({
    this.identities = const <MemberBoundIdentity>[],
    this.loading = false,
    this.busy = false,
    this.errorMessage,
  });

  /// 当前已绑定的正式外部渠道列表。
  final List<MemberBoundIdentity> identities;

  /// 是否正在加载绑定列表。
  final bool loading;

  /// 是否正在提交绑定或解绑请求。
  final bool busy;

  /// 加载列表失败时的提示文本。
  final String? errorMessage;

  /// 根据渠道类型查询已绑定记录（未绑定返回 `null`）。
  MemberBoundIdentity? findByChannel(String channelType) {
    final target = channelType.trim().toUpperCase();
    for (final item in identities) {
      if (item.channelType == target) {
        return item;
      }
    }
    return null;
  }

  /// 复制并更新部分字段。
  MemberSecurityState copyWith({
    List<MemberBoundIdentity>? identities,
    bool? loading,
    bool? busy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MemberSecurityState(
      identities: identities ?? this.identities,
      loading: loading ?? this.loading,
      busy: busy ?? this.busy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// 账号安全治理状态控制器。
final class MemberSecurityNotifier extends Notifier<MemberSecurityState> {
  @override
  MemberSecurityState build() => const MemberSecurityState();

  /// 拉取当前会员已绑定正式外部渠道列表。
  Future<void> loadIdentities() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final list = await ref.read(memberApiProvider).listIdentities();
      state = state.copyWith(
        identities: list,
        loading: false,
        clearError: true,
      );
    } on AppApiException catch (exception) {
      state = state.copyWith(loading: false, errorMessage: exception.message);
    }
  }

  /// 绑定或换绑手机号，成功后同步个人资料并刷新身份列表（更新 `unbindable`）。
  Future<void> bindPhone(MemberBindPhonePayload payload) async {
    state = state.copyWith(busy: true);
    try {
      final updatedProfile = await ref
          .read(memberApiProvider)
          .bindPhone(payload);
      ref.read(authSessionProvider.notifier).applyProfile(updatedProfile);
      await loadIdentities();
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// 补绑微信 App 身份（外跳期间显式挂起自动应用锁计时）。
  Future<List<MemberBoundIdentity>> bindWechatApp() async {
    state = state.copyWith(busy: true);
    try {
      final env = ref.read(appEnvProvider);
      final authCode = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref.read(wechatAuthFacadeProvider).requestAuthCode(env: env),
          );
      final list = await ref
          .read(memberApiProvider)
          .bindWechatApp(
            MemberBindWxAppPayload(
              code: authCode,
              appId: env.wechatAppId.trim().isEmpty ? null : env.wechatAppId,
            ),
          );
      state = state.copyWith(identities: list, clearError: true);
      return list;
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// 补绑 Sign in with Apple 身份（外跳期间显式挂起自动应用锁计时）。
  Future<List<MemberBoundIdentity>> bindApple() async {
    state = state.copyWith(busy: true);
    try {
      final platform = ref.read(targetPlatformProvider);
      final credential = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref
                .read(appleAuthFacadeProvider)
                .requestCredential(platform: platform),
          );
      final list = await ref
          .read(memberApiProvider)
          .bindApple(
            MemberBindApplePayload(
              identityToken: credential.identityToken,
              authorizationCode: credential.authorizationCode,
              rawNonce: credential.rawNonce,
              nonce: credential.nonce,
            ),
          );
      state = state.copyWith(identities: list, clearError: true);
      return list;
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// 解绑指定正式外部渠道（命中 `127025`/`127034` 时主动重拉列表确保状态一致）。
  Future<List<MemberBoundIdentity>> unbindIdentity(String channelType) async {
    state = state.copyWith(busy: true);
    try {
      final list = await ref
          .read(memberApiProvider)
          .unbindIdentity(channelType);
      state = state.copyWith(identities: list, clearError: true);
      return list;
    } on AppApiException catch (exception) {
      if (exception.code == AppErrorCodes.lastIdentityUnbindBlocked ||
          exception.code == AppErrorCodes.identityNotBound) {
        await loadIdentities();
      }
      rethrow;
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// 提交即时自助注销账号（成功后清理令牌、会话、购物车与应用锁，保留隐私与偏好）。
  Future<void> deleteAccount(MemberDeleteAccountPayload payload) async {
    state = state.copyWith(busy: true);
    try {
      await ref.read(memberApiProvider).deleteAccount(payload);
      await ref
          .read(authSessionProvider.notifier)
          .completeAccountDeletionCleanup();
    } finally {
      state = state.copyWith(busy: false);
    }
  }
}

/// 账号安全治理状态提供者。
final memberSecurityProvider =
    NotifierProvider<MemberSecurityNotifier, MemberSecurityState>(
      MemberSecurityNotifier.new,
    );
