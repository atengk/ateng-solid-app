/// 订单倒计时纯 Dart 日期解析与等宽格式化工具（规避 iOS 空格分隔日期解析坑）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

final RegExp _serverDateTimePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,3}))?$',
);

/// 订单剩余倒计时不可变快照。
final class OrderCountdownSnapshot {
  /// 构造倒计时快照。
  const OrderCountdownSnapshot({
    required this.expired,
    required this.remainingSeconds,
    required this.hours,
    required this.minutes,
    required this.seconds,
  });

  /// 是否已过期归零。
  final bool expired;

  /// 剩余整秒数（过期时恒为 `0`）。
  final int remainingSeconds;

  /// 小时文本（支持 >= 24 小时，至少两位）。
  final String hours;

  /// 两位分钟文本。
  final String minutes;

  /// 两位秒文本。
  final String seconds;

  /// 标准 `HH:MM:SS` 等宽格式串。
  String get formattedText => '$hours:$minutes:$seconds';

  /// 已过期归零常量。
  static const OrderCountdownSnapshot zeroExpired = OrderCountdownSnapshot(
    expired: true,
    remainingSeconds: 0,
    hours: '00',
    minutes: '00',
    seconds: '00',
  );
}

/// 手写正则解析服务端 `yyyy-MM-dd HH:mm:ss` 本地时间字符串（兼容 ISO `T` 与毫秒）。
DateTime? parseServerDateTime(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) {
    return null;
  }
  final match = _serverDateTimePattern.firstMatch(trimmed);
  if (match != null) {
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    final msRaw = match.group(7);
    final ms = msRaw == null ? 0 : int.parse(msRaw.padRight(3, '0'));
    return DateTime(year, month, day, hour, minute, second, ms);
  }
  return DateTime.tryParse(trimmed);
}

/// 计算目标过期时间距离 [now] 的剩余倒计时快照。
OrderCountdownSnapshot computeOrderCountdown(String? expireTime, DateTime now) {
  final target = parseServerDateTime(expireTime);
  if (target == null) {
    return OrderCountdownSnapshot.zeroExpired;
  }
  final diffMs = target.millisecondsSinceEpoch - now.millisecondsSinceEpoch;
  if (diffMs <= 0) {
    return OrderCountdownSnapshot.zeroExpired;
  }
  final remainingSeconds = diffMs ~/ 1000;
  if (remainingSeconds <= 0) {
    return OrderCountdownSnapshot.zeroExpired;
  }
  final hours = (remainingSeconds ~/ 3600).toString().padLeft(2, '0');
  final minutes = ((remainingSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
  return OrderCountdownSnapshot(
    expired: false,
    remainingSeconds: remainingSeconds,
    hours: hours,
    minutes: minutes,
    seconds: seconds,
  );
}
