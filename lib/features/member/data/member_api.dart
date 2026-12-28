/// 会员启动引导、公开门店、认证登录与个人资料 API 客户端封装。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/platform/image_picker_facade.dart';
import 'app_version_models.dart';
import 'member_auth_models.dart';
import 'member_models.dart';
import 'member_security_models.dart';

/// 会员端 REST API 封装。
final class MemberApi {
  /// 构造会员接口客户端。
  const MemberApi(this._client);

  final ApiClient _client;

  /// 获取客户端启动引导配置（`GET /app/auth/boot-config`）。
  Future<MemberBootConfig> getBootConfig({
    String? tenantIdOverride,
    String? clientAppIdOverride,
  }) {
    return _client.get<MemberBootConfig>(
      '/app/auth/boot-config',
      tenantIdOverride: tenantIdOverride,
      clientAppIdOverride: clientAppIdOverride,
      parser: MemberBootConfig.fromJson,
    );
  }

  /// 获取公开可切换门店列表（`GET /app/auth/tenants`）。
  ///
  /// 空响应或非列表结构统一兜底为空集合 `const <TenantSummary>[]`。
  Future<List<TenantSummary>> listPublicTenants({String? keyword}) {
    final trimmed = keyword?.trim();
    return _client.get<List<TenantSummary>>(
      '/app/auth/tenants',
      queryParameters: trimmed == null || trimmed.isEmpty
          ? null
          : <String, Object?>{'keyword': trimmed},
      parser: (data) {
        if (data is! List<dynamic>) {
          return const <TenantSummary>[];
        }
        return data
            .map(TenantSummary.fromJson)
            .where((item) => item.tenantId.isNotEmpty)
            .toList(growable: false);
      },
    );
  }

  /// 检查原生 App 三态版本更新策略（`GET /app/auth/app-version/check`）。
  ///
  /// 严禁触发全局错码兜底，确保超时或服务异常绝不阻断正常使用。
  Future<AppVersionCheckResult> checkAppVersion({
    required String platform,
    required int versionCode,
  }) {
    return _client.get<AppVersionCheckResult>(
      '/app/auth/app-version/check',
      queryParameters: <String, Object?>{
        'platform': platform.trim().toUpperCase(),
        'versionCode': versionCode,
      },
      includeAuthToken: false,
      dispatchGlobalHandlers: false,
      parser: AppVersionCheckResult.fromJson,
    );
  }

  /// 微信开放平台移动应用授权码登录（`POST /app/auth/wx-app/login`）。
  Future<MemberLoginResult> loginByWechatApp(WxAppLoginPayload payload) {
    return _client.post<MemberLoginResult>(
      '/app/auth/wx-app/login',
      data: payload.toJson(),
      includeAuthToken: false,
      parser: MemberLoginResult.fromJson,
    );
  }

  /// Sign in with Apple 原生登录（`POST /app/auth/apple/login`）。
  Future<MemberLoginResult> loginByApple(AppleLoginPayload payload) {
    return _client.post<MemberLoginResult>(
      '/app/auth/apple/login',
      data: payload.toJson(),
      includeAuthToken: false,
      parser: MemberLoginResult.fromJson,
    );
  }

  /// 发送一次性短信验证码（`POST /app/auth/sms/send`）。
  ///
  /// `LOGIN` 场景匿名调用；`BIND_PHONE` 与 `DELETE_ACCOUNT` 携带 `satoken-app`。
  Future<MemberSmsSendResult> sendSmsCode(SmsSendPayload payload) {
    return _client.post<MemberSmsSendResult>(
      '/app/auth/sms/send',
      data: payload.toJson(),
      includeAuthToken: payload.scene != MemberSmsScene.login,
      parser: MemberSmsSendResult.fromJson,
    );
  }

  /// 短信验证码登录（`POST /app/auth/sms/login`）。
  Future<MemberLoginResult> loginBySms(SmsLoginPayload payload) {
    return _client.post<MemberLoginResult>(
      '/app/auth/sms/login',
      data: payload.toJson(),
      includeAuthToken: false,
      parser: MemberLoginResult.fromJson,
    );
  }

  /// 服务端受控模拟登录（`POST /app/auth/mock/login`）。
  Future<MemberLoginResult> loginByMock([
    MockLoginPayload payload = const MockLoginPayload(),
  ]) {
    return _client.post<MemberLoginResult>(
      '/app/auth/mock/login',
      data: payload.toJson(),
      includeAuthToken: false,
      parser: MemberLoginResult.fromJson,
    );
  }

  /// 注销当前设备会话令牌（`POST /app/auth/logout`，不触发全局 401 嵌套跳转）。
  Future<void> logout() {
    return _client.post<void>(
      '/app/auth/logout',
      includeAuthToken: true,
      dispatchGlobalHandlers: false,
      parser: (_) {},
    );
  }

  /// 获取当前登录会员脱敏个人资料（`GET /app/member/profile`）。
  Future<MemberProfile> getProfile() {
    return _client.get<MemberProfile>(
      '/app/member/profile',
      includeAuthToken: true,
      parser: MemberProfile.fromJson,
    );
  }

  /// 更新当前登录会员昵称、性别或合法头像地址（`PUT /app/member/profile`）。
  Future<MemberProfile> updateProfile(MemberProfileUpdatePayload payload) {
    return _client.put<MemberProfile>(
      '/app/member/profile',
      data: payload.toJson(),
      includeAuthToken: true,
      parser: MemberProfile.fromJson,
    );
  }

  /// 上传当前登录会员头像图片（`POST /app/member/avatar`，multipart 字段 `file`）。
  Future<MemberAvatarUploadResult> uploadAvatar(PickedAvatarImage image) {
    return _client.postMultipart<MemberAvatarUploadResult>(
      '/app/member/avatar',
      fieldName: 'file',
      bytes: image.bytes,
      filename: image.filename,
      contentType: image.contentType,
      includeAuthToken: true,
      parser: MemberAvatarUploadResult.fromJson,
    );
  }

  /// 使用 `BIND_PHONE` 场景短信验证码绑定或更换手机号（`POST /app/member/bind-phone`）。
  Future<MemberProfile> bindPhone(MemberBindPhonePayload payload) {
    return _client.post<MemberProfile>(
      '/app/member/bind-phone',
      data: payload.toJson(),
      includeAuthToken: true,
      parser: MemberProfile.fromJson,
    );
  }

  /// 查询当前登录会员已绑定正式外部渠道列表（`GET /app/member/identities`）。
  Future<List<MemberBoundIdentity>> listIdentities() {
    return _client.get<List<MemberBoundIdentity>>(
      '/app/member/identities',
      includeAuthToken: true,
      parser: _parseIdentityList,
    );
  }

  /// 绑定微信 App 身份（`POST /app/member/bind-wx-app`）。
  Future<List<MemberBoundIdentity>> bindWechatApp(
    MemberBindWxAppPayload payload,
  ) {
    return _client.post<List<MemberBoundIdentity>>(
      '/app/member/bind-wx-app',
      data: payload.toJson(),
      includeAuthToken: true,
      parser: _parseIdentityList,
    );
  }

  /// 绑定 Sign in with Apple 身份（`POST /app/member/bind-apple`）。
  Future<List<MemberBoundIdentity>> bindApple(MemberBindApplePayload payload) {
    return _client.post<List<MemberBoundIdentity>>(
      '/app/member/bind-apple',
      data: payload.toJson(),
      includeAuthToken: true,
      parser: _parseIdentityList,
    );
  }

  /// 解绑指定正式外部渠道（`DELETE /app/member/identities/{channelType}`）。
  Future<List<MemberBoundIdentity>> unbindIdentity(String channelType) {
    return _client.delete<List<MemberBoundIdentity>>(
      '/app/member/identities/${channelType.trim().toUpperCase()}',
      includeAuthToken: true,
      parser: _parseIdentityList,
    );
  }

  /// 即时自助注销当前登录会员账号（`POST /app/member/account/delete`）。
  Future<void> deleteAccount(MemberDeleteAccountPayload payload) {
    return _client.post<void>(
      '/app/member/account/delete',
      data: payload.toJson(),
      includeAuthToken: true,
      parser: (_) {},
    );
  }

  static List<MemberBoundIdentity> _parseIdentityList(Object? data) {
    if (data is! List<dynamic>) {
      return const <MemberBoundIdentity>[];
    }
    return data
        .map(MemberBoundIdentity.fromJson)
        .where((item) => item.channelType.isNotEmpty)
        .toList(growable: false);
  }
}

/// [MemberApi] 单例提供者。
final memberApiProvider = Provider<MemberApi>(
  (ref) => MemberApi(ref.watch(apiClientProvider)),
);
