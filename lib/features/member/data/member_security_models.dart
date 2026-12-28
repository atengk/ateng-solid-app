/// 账号安全治理、第三方身份管理与即时自助注销 1:1 不可变契约模型。
///
/// 身份视图严格零敏感标识泄漏（不含 `openId`、`unionId`、`revokeToken`、`appId`）；
/// 所有请求载荷覆写 `toString()` 排除令牌、授权码、手机号与验证码。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 正式外部登录渠道常量。
final class MemberIdentityChannel {
  const MemberIdentityChannel._();

  /// 微信小程序。
  static const String wechatMp = 'WECHAT_MP';

  /// 微信开放平台移动应用。
  static const String wechatApp = 'WECHAT_APP';

  /// Sign in with Apple。
  static const String apple = 'APPLE';
}

/// 会员已绑定正式外部渠道脱敏视图（对应 `MemberBoundIdentityVO`）。
final class MemberBoundIdentity {
  /// 构造已绑定身份视图。
  const MemberBoundIdentity({
    required this.channelType,
    this.boundTime,
    this.lastLoginTime,
    required this.unbindable,
  });

  /// 正式渠道类型（`WECHAT_MP` / `WECHAT_APP` / `APPLE`）。
  final String channelType;

  /// 该渠道首次绑定时间字符串（可为空）。
  final String? boundTime;

  /// 最近通过该渠道登录时间字符串（可为空）。
  final String? lastLoginTime;

  /// 服务端计算的当前是否允许解绑（解绑后须至少保留一种正式登录凭证）。
  final bool unbindable;

  /// 从 JSON Map 解析绑定身份视图。
  factory MemberBoundIdentity.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    return MemberBoundIdentity(
      channelType: _trimOrEmpty(map['channelType']).toUpperCase(),
      boundTime: _trimOrNull(map['boundTime']),
      lastLoginTime: _trimOrNull(map['lastLoginTime']),
      unbindable: _readBool(map['unbindable']),
    );
  }
}

/// 短信绑定或更换手机号请求载荷（对应 `MemberBindPhoneRequest`）。
final class MemberBindPhonePayload {
  /// 构造绑号请求载荷。
  const MemberBindPhonePayload({required this.phone, required this.code});

  /// 目标手机号。
  final String phone;

  /// `BIND_PHONE` 场景一次性短信验证码。
  final String code;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() => <String, Object?>{
    'phone': phone.trim(),
    'code': code.trim(),
  };

  @override
  String toString() =>
      'MemberBindPhonePayload(hasPhone=${phone.trim().isNotEmpty})';
}

/// 已登录会员绑定微信 App 请求载荷（对应 `MemberBindWxAppRequest`）。
final class MemberBindWxAppPayload {
  /// 构造绑定微信 App 载荷。
  const MemberBindWxAppPayload({required this.code, this.appId});

  /// 微信移动应用 SDK 返回的一次性授权码。
  final String code;

  /// 可选开放平台 AppID。
  final String? appId;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanAppId = _trimOrNull(appId);
    return <String, Object?>{'code': code.trim(), 'appId': ?cleanAppId};
  }

  @override
  String toString() =>
      'MemberBindWxAppPayload(hasCode=${code.trim().isNotEmpty})';
}

/// 已登录会员绑定 Sign in with Apple 请求载荷（对应 `MemberBindAppleRequest`）。
final class MemberBindApplePayload {
  /// 构造绑定 Apple 载荷。
  const MemberBindApplePayload({
    required this.identityToken,
    this.authorizationCode,
    this.rawNonce,
    this.nonce,
    this.appId,
  });

  /// Apple 签发的 RS256 身份令牌 JWT。
  final String identityToken;

  /// 可选一次性授权码。
  final String? authorizationCode;

  /// 可选原始随机 nonce。
  final String? rawNonce;

  /// 可选 SHA-256 摘要 nonce。
  final String? nonce;

  /// 可选 Apple 客户端 Bundle ID。
  final String? appId;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanAuthCode = _trimOrNull(authorizationCode);
    final cleanRawNonce = _trimOrNull(rawNonce);
    final cleanNonce = _trimOrNull(nonce);
    final cleanAppId = _trimOrNull(appId);
    return <String, Object?>{
      'identityToken': identityToken.trim(),
      'authorizationCode': ?cleanAuthCode,
      'rawNonce': ?cleanRawNonce,
      'nonce': ?cleanNonce,
      'appId': ?cleanAppId,
    };
  }

  @override
  String toString() =>
      'MemberBindApplePayload(hasToken=${identityToken.trim().isNotEmpty})';
}

/// 即时自助注销账号请求载荷（对应 `MemberDeleteAccountRequest`）。
final class MemberDeleteAccountPayload {
  /// 构造注销确认载荷。
  const MemberDeleteAccountPayload({this.smsCode, required this.confirmed});

  /// 已绑定手机号会员必填的 `DELETE_ACCOUNT` 场景短信验证码；纯三方未绑手机留空。
  final String? smsCode;

  /// 显式二次确认标识（必须为 `true`）。
  final bool confirmed;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanCode = _trimOrNull(smsCode);
    return <String, Object?>{'smsCode': ?cleanCode, 'confirmed': confirmed};
  }

  @override
  String toString() => 'MemberDeleteAccountPayload(confirmed=$confirmed)';
}

String _trimOrEmpty(Object? value) => value?.toString().trim() ?? '';

String? _trimOrNull(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

bool _readBool(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final lower = value.trim().toLowerCase();
    return lower == 'true' || lower == '1';
  }
  return false;
}
