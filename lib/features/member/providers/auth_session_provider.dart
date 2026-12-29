/// 会员认证会话状态机、资料/头像编辑与并发 `401`/`127002` 单飞清态控制器。
///
/// 通过单飞互斥锁保证并发鉴权失效时仅清理一次安全存储、购物车钩子与应用锁，
/// 并仅触发一次防嵌套登录页跳转。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/hooks/session_hooks.dart';
import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/platform/image_picker_facade.dart';
import '../../../core/platform/platform_providers.dart';
import '../data/member_api.dart';
import '../data/member_auth_models.dart';
import 'app_lock_provider.dart';

/// 头像文件超出 `2MB` 前置体积守卫时抛出的业务异常。
final class AvatarTooLargeException implements Exception {
  /// 构造头像超限异常。
  const AvatarTooLargeException({
    required this.actualBytes,
    this.maxBytes = maxAvatarBytes,
  });

  /// 实际字节大小。
  final int actualBytes;

  /// 允许的字节上限。
  final int maxBytes;

  @override
  String toString() =>
      'AvatarTooLargeException(actual=$actualBytes, max=$maxBytes)';
}

/// 会员会话状态枚举。
enum AuthStatus {
  /// 游客态（未登录）。
  guest,

  /// 正在提交登录请求。
  authenticating,

  /// 已登录并持有有效会话。
  authenticated,
}

/// 登录页顶部一次性会话异常提示分类。
enum AuthSessionNotice {
  /// 无特殊提示。
  none,

  /// 会话令牌过期或返回 `401`。
  sessionExpired,

  /// 会员账号已停用（`127002`）。
  accountDisabled,
}

/// 会员会话不可变状态快照。
final class AuthSessionState {
  /// 构造会员会话快照。
  const AuthSessionState({
    this.status = AuthStatus.guest,
    this.profile,
    this.notice = AuthSessionNotice.none,
  });

  /// 当前会话阶段。
  final AuthStatus status;

  /// 当前已登录会员脱敏个人资料（游客态为 `null`）。
  final MemberProfile? profile;

  /// 一次性异常退登提示（供 `/login` 横幅消费）。
  final AuthSessionNotice notice;

  /// 是否处于有效已登录态。
  bool get isLoggedIn => status == AuthStatus.authenticated && profile != null;

  /// 复制并更新部分字段。
  AuthSessionState copyWith({
    AuthStatus? status,
    MemberProfile? profile,
    bool clearProfile = false,
    AuthSessionNotice? notice,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      profile: clearProfile ? null : (profile ?? this.profile),
      notice: notice ?? this.notice,
    );
  }
}

/// 会员会话与鉴权单飞状态控制器。
final class AuthSessionNotifier extends Notifier<AuthSessionState> {
  Future<void>? _clearingInFlight;
  void Function()? _onRequireLoginRedirect;

  @override
  AuthSessionState build() {
    final hooks = ref.read(sessionHooksProvider);
    // 仅在尚未注入外部自定义测试桩时接管默认空桥接，兼容既有切店隔离测试。
    if (hooks.auth is NoopAuthSessionBridge) {
      hooks.registerAuthBridge(_AuthSessionBridgeAdapter(this));
    }
    return const AuthSessionState();
  }

  /// 当前是否存在有效已登录会话（供跨特征桥接安全读取，避免外部直接访问受保护 `state`）。
  bool get isLoggedIn => state.isLoggedIn;

  /// 由单例路由宿主注入防嵌套登录页跳转回调（避免 Provider 循环依赖）。
  void attachLoginNavigator(void Function() callback) {
    _onRequireLoginRedirect = callback;
  }

  /// 隐私同意且启动引导就绪后，按需从安全存储恢复既有登录态。
  Future<void> restoreSessionIfPresent() async {
    final token = await ref.read(secureTokenStorageProvider).readToken();
    if (token == null || token.isEmpty) {
      return;
    }
    try {
      final profile = await ref.read(memberApiProvider).getProfile();
      state = AuthSessionState(
        status: AuthStatus.authenticated,
        profile: profile,
        notice: AuthSessionNotice.none,
      );
      await ref
          .read(appLockProvider.notifier)
          .initializeForAuthenticatedSession();
    } on AppApiException catch (exception) {
      if (AppErrorCodes.isSessionInvalidCode(exception.code)) {
        await handleUnauthorizedOrDisabled(code: exception.code);
      }
    }
  }

  /// 发送短信验证码（`LOGIN` / `BIND_PHONE` / `DELETE_ACCOUNT`）。
  Future<MemberSmsSendResult> sendSmsCode(SmsSendPayload payload) {
    return ref.read(memberApiProvider).sendSmsCode(payload);
  }

  /// 短信验证码登录。
  Future<MemberLoginResult> loginBySms(SmsLoginPayload payload) {
    return _performLogin(
      action: () => ref.read(memberApiProvider).loginBySms(payload),
      fallbackChannel: 'SMS',
    );
  }

  /// 微信开放平台移动应用登录。
  Future<MemberLoginResult> loginByWechatApp(WxAppLoginPayload payload) {
    return _performLogin(
      action: () => ref.read(memberApiProvider).loginByWechatApp(payload),
      fallbackChannel: 'WECHAT_APP',
    );
  }

  /// Sign in with Apple 原生登录。
  Future<MemberLoginResult> loginByApple(AppleLoginPayload payload) {
    return _performLogin(
      action: () => ref.read(memberApiProvider).loginByApple(payload),
      fallbackChannel: 'APPLE',
    );
  }

  /// 服务端受控演示模拟登录。
  Future<MemberLoginResult> loginByMock([
    MockLoginPayload payload = const MockLoginPayload(),
  ]) {
    return _performLogin(
      action: () => ref.read(memberApiProvider).loginByMock(payload),
      fallbackChannel: 'MOCK',
    );
  }

  /// 主动退出登录（远端接口失败不阻断本地完整清态）。
  Future<void> logout() async {
    try {
      await ref.read(memberApiProvider).logout();
    } catch (_) {
      // 远端网络失败或令牌已失效时仍须完成本地清理，确保会话安全收敛。
    }
    await _clearLocalSessionOnly(notice: AuthSessionNotice.none);
  }

  /// 仅清理本地会话与跨模块缓存（供主动登出或聚合切店确认后复用）。
  Future<void> clearLocalSession() =>
      _clearLocalSessionOnly(notice: AuthSessionNotice.none);

  /// 并发 `401` / `127002` 单飞清态与防嵌套登录页跳转。
  Future<void> handleUnauthorizedOrDisabled({int? code}) async {
    final running = _clearingInFlight;
    if (running != null) {
      await running;
      return;
    }
    final notice = code == AppErrorCodes.memberDisabled
        ? AuthSessionNotice.accountDisabled
        : AuthSessionNotice.sessionExpired;
    final future = () async {
      // 并发请求在首笔清态刚完成后陆续返回 401/127002 时，仅当本地仍持有有效会话或残留令牌才执行清态，避免重复删键与清钩子。
      final hasActiveSession =
          state.isLoggedIn ||
          (await ref.read(secureTokenStorageProvider).readToken()) != null;
      if (hasActiveSession) {
        await _clearLocalSessionOnly(notice: notice);
      } else if (state.notice == AuthSessionNotice.none) {
        state = state.copyWith(notice: notice);
      }
      _onRequireLoginRedirect?.call();
    }();
    _clearingInFlight = future;
    try {
      await future;
    } finally {
      _clearingInFlight = null;
    }
  }

  /// 刷新当前登录会员个人资料。
  Future<MemberProfile> refreshProfile() async {
    final profile = await ref.read(memberApiProvider).getProfile();
    state = state.copyWith(
      status: AuthStatus.authenticated,
      profile: profile,
      notice: AuthSessionNotice.none,
    );
    return profile;
  }

  /// 保存昵称与性别修改，并同步更新本地会话资料快照。
  Future<MemberProfile> updateProfile(
    MemberProfileUpdatePayload payload,
  ) async {
    final updated = await ref.read(memberApiProvider).updateProfile(payload);
    state = state.copyWith(
      status: AuthStatus.authenticated,
      profile: updated,
      notice: AuthSessionNotice.none,
    );
    return updated;
  }

  /// 上传头像并刷新内存中的头像 URL（前置校验 `<= 2MB`，服务端已原子落库无需再调 `PUT`）。
  Future<MemberAvatarUploadResult> uploadAvatar(PickedAvatarImage image) async {
    if (image.bytes.length > maxAvatarBytes) {
      throw AvatarTooLargeException(actualBytes: image.bytes.length);
    }
    final uploaded = await ref.read(memberApiProvider).uploadAvatar(image);
    final current = state.profile;
    if (current != null) {
      state = state.copyWith(
        profile: current.copyWith(avatarUrl: uploaded.avatarUrl),
      );
    }
    return uploaded;
  }

  /// 直接同步外部操作返回的新个人资料快照（如绑定或换绑手机号后）。
  void applyProfile(MemberProfile profile) {
    state = state.copyWith(
      status: AuthStatus.authenticated,
      profile: profile,
      notice: AuthSessionNotice.none,
    );
  }

  /// 自助账号注销成功后的本地单飞清理（保留隐私同意、外观/语言与门店偏好）。
  Future<void> completeAccountDeletionCleanup() =>
      _clearLocalSessionOnly(notice: AuthSessionNotice.none);

  /// 清除登录页一次性提示横幅。
  void clearNotice() {
    if (state.notice != AuthSessionNotice.none) {
      state = state.copyWith(notice: AuthSessionNotice.none);
    }
  }

  Future<MemberLoginResult> _performLogin({
    required Future<MemberLoginResult> Function() action,
    required String fallbackChannel,
  }) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      notice: AuthSessionNotice.none,
    );
    try {
      final result = await action();
      await ref.read(secureTokenStorageProvider).writeToken(result.tokenValue);

      MemberProfile profile;
      try {
        profile = await ref.read(memberApiProvider).getProfile();
      } catch (_) {
        profile = result.toFallbackProfile(registerChannel: fallbackChannel);
      }

      state = AuthSessionState(
        status: AuthStatus.authenticated,
        profile: profile,
        notice: AuthSessionNotice.none,
      );
      return result;
    } catch (_) {
      state = state.copyWith(status: AuthStatus.guest, clearProfile: true);
      rethrow;
    }
  }

  Future<void> _clearLocalSessionOnly({
    required AuthSessionNotice notice,
  }) async {
    await ref.read(secureTokenStorageProvider).deleteToken();
    await ref.read(sessionHooksProvider).clearAllLocalSessionArtifacts();
    state = AuthSessionState(
      status: AuthStatus.guest,
      profile: null,
      notice: notice,
    );
  }
}

final class _AuthSessionBridgeAdapter implements AuthSessionBridge {
  const _AuthSessionBridgeAdapter(this._notifier);

  final AuthSessionNotifier _notifier;

  @override
  bool get isLoggedIn => _notifier.isLoggedIn;

  @override
  Future<void> logoutAndClearLocal() => _notifier.logout();

  @override
  Future<void> handleUnauthorizedOrDisabled({int? code}) =>
      _notifier.handleUnauthorizedOrDisabled(code: code);
}

/// 会员认证会话状态提供者。
final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSessionState>(
      AuthSessionNotifier.new,
    );
