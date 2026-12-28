/// C 端会员认证与个人资料 1:1 手写不可变契约模型（对齐 `Spec 12A` 后端接口）。
///
/// 所有雪花主外键 ID（`memberId`）统一强制转为字符串，避免数值精度丢失；
/// 敏感令牌与验证码字段统一排除出 `toString()`，防止日志泄露。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 短信验证码业务场景枚举。
enum MemberSmsScene {
  /// 登录或自动注册场景（匿名）。
  login('LOGIN'),

  /// 绑定或换绑手机号场景（登录态）。
  bindPhone('BIND_PHONE'),

  /// 即时自助注销账号核验场景（强制登录态，`phone` 可留空取本人已绑号）。
  deleteAccount('DELETE_ACCOUNT');

  const MemberSmsScene(this.wireValue);

  /// 后端协议字段值。
  final String wireValue;
}

/// 会员登录成功响应模型（对应 `MemberLoginVO`）。
final class MemberLoginResult {
  /// 构造登录结果。
  const MemberLoginResult({
    required this.tokenName,
    required this.tokenValue,
    required this.expireIn,
    required this.memberId,
    required this.memberNo,
    required this.nickname,
    this.avatarUrl,
    required this.phoneBound,
    required this.isNewMember,
  });

  /// 请求头令牌名（固定为 `satoken-app`）。
  final String tokenName;

  /// 访问令牌值（裸令牌，严禁拼接 `Bearer ` 前缀）。
  final String tokenValue;

  /// 剩余绝对有效期（秒）。
  final int expireIn;

  /// 会员主键 ID（雪花 ID 强制字符串）。
  final String memberId;

  /// 全局唯一会员编号。
  final String memberNo;

  /// 会员昵称。
  final String nickname;

  /// 会员头像地址（可为空）。
  final String? avatarUrl;

  /// 是否已绑定手机号。
  final bool phoneBound;

  /// 本次登录是否新建了会员档案。
  final bool isNewMember;

  /// 从 JSON Map 解析登录响应。
  factory MemberLoginResult.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final rawTokenName = _trimOrNull(map['tokenName']);
    final rawNewMember = map.containsKey('isNewMember')
        ? map['isNewMember']
        : map['newMember'];
    return MemberLoginResult(
      tokenName: rawTokenName ?? 'satoken-app',
      tokenValue: _trimOrEmpty(map['tokenValue']),
      expireIn: _readInt(map['expireIn']),
      memberId: _trimOrEmpty(map['memberId']),
      memberNo: _trimOrEmpty(map['memberNo']),
      nickname: _trimOrEmpty(map['nickname']),
      avatarUrl: _trimOrNull(map['avatarUrl']),
      phoneBound: _readBool(map['phoneBound']),
      isNewMember: _readBool(rawNewMember),
    );
  }

  /// 转为兜底个人资料快照（仅在登录后立即拉取 `/profile` 异常时降级使用）。
  MemberProfile toFallbackProfile({String registerChannel = ''}) {
    return MemberProfile(
      memberId: memberId,
      memberNo: memberNo,
      nickname: nickname,
      avatarUrl: avatarUrl,
      gender: 2,
      phoneBound: phoneBound,
      registerChannel: registerChannel,
      createTime: '',
    );
  }

  @override
  String toString() =>
      'MemberLoginResult(memberId=$memberId, memberNo=$memberNo, phoneBound=$phoneBound, isNewMember=$isNewMember)';
}

/// 短信验证码发送结果模型（对应 `MemberSmsSendVO`）。
final class MemberSmsSendResult {
  /// 构造短信发送结果。
  const MemberSmsSendResult({
    required this.cooldownSeconds,
    required this.expireSeconds,
  });

  /// 同号同场景重发冷却秒数（缺省兜底 `60`）。
  final int cooldownSeconds;

  /// 验证码有效秒数（缺省兜底 `300`）。
  final int expireSeconds;

  /// 从 JSON Map 解析短信发送结果。
  factory MemberSmsSendResult.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final cooldown = _readInt(map['cooldownSeconds']);
    final expire = _readInt(map['expireSeconds']);
    return MemberSmsSendResult(
      cooldownSeconds: cooldown > 0 ? cooldown : 60,
      expireSeconds: expire > 0 ? expire : 300,
    );
  }
}

/// 会员脱敏个人资料模型（对应 `MemberProfileVO`）。
final class MemberProfile {
  /// 构造个人资料模型。
  const MemberProfile({
    required this.memberId,
    required this.memberNo,
    required this.nickname,
    this.avatarUrl,
    this.gender = 2,
    this.phoneMasked,
    required this.phoneBound,
    required this.registerChannel,
    required this.createTime,
  });

  /// 会员主键 ID（雪花 ID 强制字符串）。
  final String memberId;

  /// 全局唯一会员编号。
  final String memberNo;

  /// 会员昵称。
  final String nickname;

  /// 头像访问地址（可为相对路径或预签名链接）。
  final String? avatarUrl;

  /// 性别（`0` 男 / `1` 女 / `2` 未知）。
  final int gender;

  /// 脱敏手机号（绝不回传明文）。
  final String? phoneMasked;

  /// 是否已绑定手机号。
  final bool phoneBound;

  /// 注册渠道标识。
  final String registerChannel;

  /// 创建时间字符串。
  final String createTime;

  /// 从 JSON Map 解析个人资料。
  factory MemberProfile.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final rawGender = map['gender'] == null ? 2 : _readInt(map['gender']);
    final gender = (rawGender >= 0 && rawGender <= 2) ? rawGender : 2;
    return MemberProfile(
      memberId: _trimOrEmpty(map['memberId']),
      memberNo: _trimOrEmpty(map['memberNo']),
      nickname: _trimOrEmpty(map['nickname']),
      avatarUrl: _trimOrNull(map['avatarUrl']),
      gender: gender,
      phoneMasked: _trimOrNull(map['phoneMasked']),
      phoneBound: _readBool(map['phoneBound']),
      registerChannel: _trimOrEmpty(map['registerChannel']),
      createTime: _trimOrEmpty(map['createTime']),
    );
  }

  /// 复制并覆写部分字段。
  MemberProfile copyWith({
    String? nickname,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    int? gender,
    String? phoneMasked,
    bool? phoneBound,
  }) {
    return MemberProfile(
      memberId: memberId,
      memberNo: memberNo,
      nickname: nickname ?? this.nickname,
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      gender: gender ?? this.gender,
      phoneMasked: phoneMasked ?? this.phoneMasked,
      phoneBound: phoneBound ?? this.phoneBound,
      registerChannel: registerChannel,
      createTime: createTime,
    );
  }
}

/// 头像上传结果模型（对应 `MemberAvatarUploadVO`）。
final class MemberAvatarUploadResult {
  /// 构造头像上传结果。
  const MemberAvatarUploadResult({
    required this.avatarKey,
    required this.avatarUrl,
  });

  /// 服务端持久化的相对对象键。
  final String avatarKey;

  /// 2 小时 `inline` 预签名预览直链。
  final String avatarUrl;

  /// 从 JSON Map 解析头像上传结果。
  factory MemberAvatarUploadResult.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    return MemberAvatarUploadResult(
      avatarKey: _trimOrEmpty(map['avatarKey']),
      avatarUrl: _trimOrEmpty(map['avatarUrl']),
    );
  }
}

/// 微信 App 登录请求载荷（对应 `WxAppLoginRequest`）。
final class WxAppLoginPayload {
  /// 构造微信 App 登录载荷。
  const WxAppLoginPayload({required this.code, this.appId, this.deviceType});

  /// 微信 SDK 返回的一次性授权码。
  final String code;

  /// 可选开放平台 AppID。
  final String? appId;

  /// 可选设备类型。
  final String? deviceType;

  /// 序列化为请求 JSON（自动过滤空可选字段）。
  Map<String, Object?> toJson() {
    final cleanAppId = _trimOrNull(appId);
    final cleanDevice = _trimOrNull(deviceType);
    return <String, Object?>{
      'code': code.trim(),
      'appId': ?cleanAppId,
      'deviceType': ?cleanDevice,
    };
  }

  @override
  String toString() => 'WxAppLoginPayload(hasCode=${code.trim().isNotEmpty})';
}

/// Sign in with Apple 登录请求载荷（对应 `AppleLoginRequest`）。
final class AppleLoginPayload {
  /// 构造 Apple 登录载荷。
  const AppleLoginPayload({
    required this.identityToken,
    this.authorizationCode,
    this.rawNonce,
    this.nonce,
    this.nickname,
    this.appId,
    this.deviceType,
  });

  /// Apple 签发的 RS256 身份令牌 JWT。
  final String identityToken;

  /// 可选一次性授权码。
  final String? authorizationCode;

  /// 可选原始 nonce。
  final String? rawNonce;

  /// 可选 SHA-256 摘要 nonce。
  final String? nonce;

  /// 可选首登姓名。
  final String? nickname;

  /// 可选 Apple Bundle ID。
  final String? appId;

  /// 可选设备类型。
  final String? deviceType;

  /// 序列化为请求 JSON（自动过滤空可选字段）。
  Map<String, Object?> toJson() {
    final cleanAuthCode = _trimOrNull(authorizationCode);
    final cleanRawNonce = _trimOrNull(rawNonce);
    final cleanNonce = _trimOrNull(nonce);
    final cleanNickname = _trimOrNull(nickname);
    final cleanAppId = _trimOrNull(appId);
    final cleanDevice = _trimOrNull(deviceType);
    return <String, Object?>{
      'identityToken': identityToken.trim(),
      'authorizationCode': ?cleanAuthCode,
      'rawNonce': ?cleanRawNonce,
      'nonce': ?cleanNonce,
      'nickname': ?cleanNickname,
      'appId': ?cleanAppId,
      'deviceType': ?cleanDevice,
    };
  }

  @override
  String toString() =>
      'AppleLoginPayload(hasToken=${identityToken.trim().isNotEmpty})';
}

/// 短信验证码发送请求载荷（对应 `SmsSendRequest`）。
final class SmsSendPayload {
  /// 构造短信发码载荷。
  const SmsSendPayload({this.phone, this.scene = MemberSmsScene.login});

  /// 接收手机号（`DELETE_ACCOUNT` 场景可留空取本人已绑号）。
  final String? phone;

  /// 业务场景。
  final MemberSmsScene scene;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanPhone = _trimOrNull(phone);
    return <String, Object?>{'phone': ?cleanPhone, 'scene': scene.wireValue};
  }

  @override
  String toString() => 'SmsSendPayload(scene=${scene.wireValue})';
}

/// 短信验证码登录请求载荷（对应 `SmsLoginRequest`）。
final class SmsLoginPayload {
  /// 构造短信登录载荷。
  const SmsLoginPayload({
    required this.phone,
    required this.code,
    this.deviceType,
  });

  /// 登录手机号。
  final String phone;

  /// 短信验证码。
  final String code;

  /// 可选设备类型。
  final String? deviceType;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanDevice = _trimOrNull(deviceType);
    return <String, Object?>{
      'phone': phone.trim(),
      'code': code.trim(),
      'deviceType': ?cleanDevice,
    };
  }

  @override
  String toString() => 'SmsLoginPayload(hasPhone=${phone.trim().isNotEmpty})';
}

/// 非生产环境模拟登录请求载荷（对应 `MockLoginRequest`）。
final class MockLoginPayload {
  /// 构造模拟登录载荷（全部字段可选）。
  const MockLoginPayload({
    this.phone,
    this.nickname,
    this.openId,
    this.appId,
    this.deviceType,
  });

  /// 可选模拟手机号。
  final String? phone;

  /// 可选模拟昵称。
  final String? nickname;

  /// 可选模拟渠道 OpenID。
  final String? openId;

  /// 可选应用标识。
  final String? appId;

  /// 可选设备类型。
  final String? deviceType;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanPhone = _trimOrNull(phone);
    final cleanNickname = _trimOrNull(nickname);
    final cleanOpenId = _trimOrNull(openId);
    final cleanAppId = _trimOrNull(appId);
    final cleanDevice = _trimOrNull(deviceType);
    return <String, Object?>{
      'phone': ?cleanPhone,
      'nickname': ?cleanNickname,
      'openId': ?cleanOpenId,
      'appId': ?cleanAppId,
      'deviceType': ?cleanDevice,
    };
  }
}

/// 个人资料更新请求载荷（对应 `MemberProfileUpdateRequest`）。
final class MemberProfileUpdatePayload {
  /// 构造资料更新载荷。
  const MemberProfileUpdatePayload({
    this.nickname,
    this.gender,
    this.avatarUrl,
  });

  /// 可选会员昵称（1~64 字符）。
  final String? nickname;

  /// 可选性别（`0` 男 / `1` 女 / `2` 未知）。
  final int? gender;

  /// 可选头像地址或对象键。
  final String? avatarUrl;

  /// 序列化为请求 JSON。
  Map<String, Object?> toJson() {
    final cleanNickname = _trimOrNull(nickname);
    final cleanAvatar = _trimOrNull(avatarUrl);
    return <String, Object?>{
      'nickname': ?cleanNickname,
      'gender': ?gender,
      'avatarUrl': ?cleanAvatar,
    };
  }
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

int _readInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}
