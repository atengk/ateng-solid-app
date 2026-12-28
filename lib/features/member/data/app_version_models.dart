/// 原生 App 三态版本检查不可变响应模型（对齐 `MemberAppVersionCheckDTO`）。
///
/// 未知或缺失的 `updateType` 统一安全回落 [AppVersionUpdateType.upToDate]，
/// 确保异常响应绝不误弹强制更新遮罩阻断正常使用。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 版本更新策略三态枚举。
enum AppVersionUpdateType {
  /// 已是最新版本（静默无提示）。
  upToDate('UP_TO_DATE'),

  /// 可选更新（每日同版至多弱提示 1 次，设置页保留红点）。
  optional('OPTIONAL'),

  /// 强制更新（不可关闭且屏蔽系统返回键）。
  force('FORCE');

  const AppVersionUpdateType(this.wireValue);

  /// 后端协议字符串值。
  final String wireValue;

  /// 解析后端枚举字符串（未知或空值安全回落 [upToDate]）。
  static AppVersionUpdateType fromWire(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'OPTIONAL' => AppVersionUpdateType.optional,
      'FORCE' => AppVersionUpdateType.force,
      _ => AppVersionUpdateType.upToDate,
    };
  }
}

/// 版本检查响应模型。
final class AppVersionCheckResult {
  /// 构造版本检查结果。
  const AppVersionCheckResult({
    required this.updateType,
    this.latestVersionName,
    this.latestVersionCode,
    this.minSupportedCode,
    this.updateLog,
    this.downloadUrl,
    this.publishTime,
  });

  /// 更新策略枚举。
  final AppVersionUpdateType updateType;

  /// 最新已发布展示版本号。
  final String? latestVersionName;

  /// 最新已发布正整数构建号。
  final int? latestVersionCode;

  /// 最低兼容构建号。
  final int? minSupportedCode;

  /// 更新日志说明。
  final String? updateLog;

  /// 合规应用商店或官方下载外链。
  final String? downloadUrl;

  /// 最近发布时间字符串。
  final String? publishTime;

  /// 是否需要展示强制更新覆层。
  bool get isForce => updateType == AppVersionUpdateType.force;

  /// 是否存在可选更新。
  bool get isOptional => updateType == AppVersionUpdateType.optional;

  /// 从 JSON Map 解析版本检查结果。
  factory AppVersionCheckResult.fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    return AppVersionCheckResult(
      updateType: AppVersionUpdateType.fromWire(map['updateType']),
      latestVersionName: _trimOrNull(map['latestVersionName']),
      latestVersionCode: _readIntOrNull(map['latestVersionCode']),
      minSupportedCode: _readIntOrNull(map['minSupportedCode']),
      updateLog: _trimOrNull(map['updateLog']),
      downloadUrl: _trimOrNull(map['downloadUrl']),
      publishTime: _trimOrNull(map['publishTime']),
    );
  }
}

String? _trimOrNull(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int? _readIntOrNull(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : int.tryParse(text);
}
