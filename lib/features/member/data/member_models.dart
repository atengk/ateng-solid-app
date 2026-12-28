/// 会员启动引导与公开门店列表手写不可变响应模型（零代码生成）。
///
/// 所有后端雪花 ID 字段统一强制转换为字符串，避免 JS/数值精度丢失与类型抖动。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 原生 App 启动引导配置模型（对应 `GET /app/auth/boot-config`）。
final class MemberBootConfig {
  /// 构造引导配置不可变实例。
  const MemberBootConfig({
    required this.tenantEnabled,
    required this.effectiveTenantId,
    required this.tenantName,
    required this.clientMode,
    required this.wechatMpEnabled,
    required this.wechatAppEnabled,
    required this.appleLoginEnabled,
    required this.smsLoginEnabled,
    required this.mallEnabled,
    required this.mockLoginEnabled,
    required this.publicTenantListEnabled,
  });

  /// 后端是否启用多租户模式。
  final bool tenantEnabled;

  /// 当前生效租户 ID（雪花 ID 字符串，缺省 `"0"`）。
  final String effectiveTenantId;

  /// 当前生效门店展示名称。
  final String tenantName;

  /// 客户端运行模式（`STANDALONE` 或 `AGGREGATED`）。
  final String clientMode;

  /// 是否启用微信小程序登录。
  final bool wechatMpEnabled;

  /// 是否启用微信移动应用 App 登录。
  final bool wechatAppEnabled;

  /// 是否启用 Sign in with Apple 登录。
  final bool appleLoginEnabled;

  /// 是否启用短信验证码登录。
  final bool smsLoginEnabled;

  /// 当前门店是否开通商城套餐（控制 `4 Tab ⇄ 2 Tab` 显隐）。
  final bool mallEnabled;

  /// 是否允许展示服务端受控 Mock 登录入口。
  final bool mockLoginEnabled;

  /// 是否允许公开浏览门店切换列表。
  final bool publicTenantListEnabled;

  /// 是否为独立品牌 App 运行模式（禁止展示与访问门店切换器）。
  bool get isStandalone => clientMode.trim().toUpperCase() == 'STANDALONE';

  /// 当前配置是否允许打开并切换门店。
  bool get canSwitchStore =>
      tenantEnabled && !isStandalone && publicTenantListEnabled;

  /// 从 JSON Map 解析启动引导配置。
  factory MemberBootConfig.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final rawTenantId = map['effectiveTenantId']?.toString().trim() ?? '';
    final rawMode = map['clientMode']?.toString().trim() ?? '';
    return MemberBootConfig(
      tenantEnabled: _readBool(map['tenantEnabled']),
      effectiveTenantId: rawTenantId.isEmpty ? '0' : rawTenantId,
      tenantName: map['tenantName']?.toString().trim() ?? '',
      clientMode: rawMode.isEmpty ? 'AGGREGATED' : rawMode,
      wechatMpEnabled: _readBool(map['wechatMpEnabled']),
      wechatAppEnabled: _readBool(map['wechatAppEnabled']),
      appleLoginEnabled: _readBool(map['appleLoginEnabled']),
      smsLoginEnabled: _readBool(map['smsLoginEnabled']),
      mallEnabled: _readBool(map['mallEnabled']),
      mockLoginEnabled: _readBool(map['mockLoginEnabled']),
      publicTenantListEnabled: _readBool(map['publicTenantListEnabled']),
    );
  }

  /// 复制并覆盖部分字段。
  MemberBootConfig copyWith({
    bool? tenantEnabled,
    String? effectiveTenantId,
    String? tenantName,
    String? clientMode,
    bool? wechatMpEnabled,
    bool? wechatAppEnabled,
    bool? appleLoginEnabled,
    bool? smsLoginEnabled,
    bool? mallEnabled,
    bool? mockLoginEnabled,
    bool? publicTenantListEnabled,
  }) {
    return MemberBootConfig(
      tenantEnabled: tenantEnabled ?? this.tenantEnabled,
      effectiveTenantId: effectiveTenantId ?? this.effectiveTenantId,
      tenantName: tenantName ?? this.tenantName,
      clientMode: clientMode ?? this.clientMode,
      wechatMpEnabled: wechatMpEnabled ?? this.wechatMpEnabled,
      wechatAppEnabled: wechatAppEnabled ?? this.wechatAppEnabled,
      appleLoginEnabled: appleLoginEnabled ?? this.appleLoginEnabled,
      smsLoginEnabled: smsLoginEnabled ?? this.smsLoginEnabled,
      mallEnabled: mallEnabled ?? this.mallEnabled,
      mockLoginEnabled: mockLoginEnabled ?? this.mockLoginEnabled,
      publicTenantListEnabled:
          publicTenantListEnabled ?? this.publicTenantListEnabled,
    );
  }
}

/// 公开门店摘要模型（对应 `GET /app/auth/tenants` 数组项）。
final class TenantSummary {
  /// 构造门店摘要不可变实例。
  const TenantSummary({
    required this.tenantId,
    required this.tenantCode,
    required this.tenantName,
  });

  /// 门店租户 ID（雪花 ID 字符串）。
  final String tenantId;

  /// 门店编码。
  final String tenantCode;

  /// 门店展示名称。
  final String tenantName;

  /// 从 JSON Map 解析门店摘要。
  factory TenantSummary.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    return TenantSummary(
      tenantId: map['tenantId']?.toString().trim() ?? '',
      tenantCode: map['tenantCode']?.toString().trim() ?? '',
      tenantName: map['tenantName']?.toString().trim() ?? '',
    );
  }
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
