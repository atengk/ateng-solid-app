/// 商城通用等宽数字倒计时文本组件（归零单次防抖触发回调，销毁释放定时器）。
///
/// 统一服务收银台、订单列表与订单详情，避免重复实现 `Timer` 造成泄漏或多次刷新。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../l10n/mall_l10n.dart';
import '../utils/order_countdown.dart';

/// 等宽数字每秒倒计时文本组件。
class OrderCountdownText extends ConsumerStatefulWidget {
  /// 构造倒计时文本组件。
  const OrderCountdownText({
    super.key,
    required this.expireTime,
    this.prefix,
    this.expiredText,
    this.style,
    this.onExpired,
  });

  /// 服务端返回的过期时间字符串（`yyyy-MM-dd HH:mm:ss`）。
  final String expireTime;

  /// 未过期时展示在 `HH:MM:SS` 前的可选文案。
  final String? prefix;

  /// 已过期时替换展示的文案（缺省取商城双语“已超时”）。
  final String? expiredText;

  /// 自定义文本样式（组件内部自动叠加等宽数字特性）。
  final TextStyle? style;

  /// 首次进入过期态时单次触发的回调（用于激活服务端惰性关单刷新）。
  final VoidCallback? onExpired;

  @override
  ConsumerState<OrderCountdownText> createState() => _OrderCountdownTextState();
}

class _OrderCountdownTextState extends ConsumerState<OrderCountdownText> {
  Timer? _timer;
  late OrderCountdownSnapshot _snapshot;
  bool _expiredNotified = false;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(covariant OrderCountdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expireTime != widget.expireTime) {
      _restart();
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _restart() {
    _cancelTimer();
    _expiredNotified = false;
    final now = ref.read(clockProvider)();
    _snapshot = computeOrderCountdown(widget.expireTime, now);

    if (_snapshot.expired) {
      _notifyExpiredOnce();
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _cancelTimer();
        return;
      }
      final next = computeOrderCountdown(
        widget.expireTime,
        ref.read(clockProvider)(),
      );
      setState(() => _snapshot = next);
      if (next.expired) {
        _cancelTimer();
        _notifyExpiredOnce();
      }
    });
  }

  void _notifyExpiredOnce() {
    if (_expiredNotified) {
      return;
    }
    _expiredNotified = true;
    final callback = widget.onExpired;
    if (callback == null) {
      return;
    }
    // 延后到帧后执行，规避 initState / build 期间同步触发父组件 setState。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      callback();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final baseStyle = widget.style ?? DefaultTextStyle.of(context).style;
    final text = _snapshot.expired
        ? (widget.expiredText ?? l10n.countdownExpired)
        : '${widget.prefix ?? l10n.countdownPayRemaining}${_snapshot.formattedText}';

    return Text(text, style: SolidTheme.tabularFigures(baseStyle));
  }
}
