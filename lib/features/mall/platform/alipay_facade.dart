/// 支付宝 App 原生支付门面（基于 `tobias` v6，手动维护原生查询白名单与回调转发）。
///
/// 统一归一化支付宝客户端返码：
/// - `9000` / `8000` / `6004`：进入服务端订单详情轮询，严禁仅凭前端返回值判成功；
/// - `6001`：消费者主动取消支付，留驻收银台；
/// - `6002` / `4000` 及其他：支付失败提示并允许切换渠道重试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/services.dart';
import 'package:tobias/tobias.dart';

import '../../../core/platform/platform_exceptions.dart';

/// 支付宝支付 SDK 返回结果分类。
enum AlipayOutcome {
  /// 需向服务端轮询核验最终订单状态（`9000` / `8000` / `6004`）。
  needVerify,

  /// 消费者主动取消支付（`6001`）。
  cancelled,

  /// 支付失败或网络中断（`6002` / `4000` 及其他）。
  failed,
}

/// 支付宝支付 SDK 归一化结果对象。
final class AlipayResult {
  /// 构造支付宝支付结果。
  const AlipayResult({required this.outcome, this.resultStatus, this.memo});

  /// 归一化结果分类。
  final AlipayOutcome outcome;

  /// 支付宝原生返回状态码字符串。
  final String? resultStatus;

  /// 支付宝原生返回的脱敏说明文案。
  final String? memo;

  /// 从支付宝 SDK 原始返回值 Map 归一化结果对象。
  factory AlipayResult.fromSdkMap(Map<Object?, Object?> raw) {
    final status = raw['resultStatus']?.toString().trim();
    final memo = raw['memo']?.toString().trim();
    final outcome = switch (status) {
      '9000' || '8000' || '6004' => AlipayOutcome.needVerify,
      '6001' => AlipayOutcome.cancelled,
      _ => AlipayOutcome.failed,
    };
    return AlipayResult(
      outcome: outcome,
      resultStatus: status,
      memo: (memo != null && memo.isNotEmpty) ? memo : null,
    );
  }
}

/// 支付宝 App 支付原生门面抽象契约。
abstract interface class AlipayFacade {
  /// 检测设备是否已安装支付宝客户端。
  Future<bool> isInstalled();

  /// 使用服务端签名的纯字符串 `orderString` 调起支付宝客户端支付。
  Future<AlipayResult> pay({
    required String orderString,
    String? universalLink,
  });
}

/// 基于 `tobias` v6 的默认支付宝支付门面实现。
final class TobiasAlipayFacade implements AlipayFacade {
  /// 构造支付宝支付门面实现。
  TobiasAlipayFacade({Tobias? tobias}) : _tobias = tobias ?? Tobias();

  final Tobias _tobias;

  @override
  Future<bool> isInstalled() async {
    try {
      return await _tobias.isAliPayInstalled;
    } on PlatformException catch (error) {
      throw PlatformUnavailableException(
        feature: 'alipay',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message ?? error.code,
      );
    }
  }

  @override
  Future<AlipayResult> pay({
    required String orderString,
    String? universalLink,
  }) async {
    final trimmedOrder = orderString.trim();
    if (trimmedOrder.isEmpty) {
      throw const PlatformUnavailableException(
        feature: 'alipay',
        reason: PlatformUnavailableReason.missingConfig,
        detail: 'orderString is empty',
      );
    }
    try {
      final rawLink = universalLink?.trim() ?? '';
      final Map<dynamic, dynamic> response = await _tobias.pay(
        trimmedOrder,
        universalLink: rawLink.isEmpty ? null : rawLink,
      );
      return AlipayResult.fromSdkMap(response);
    } on PlatformException catch (error) {
      throw PlatformUnavailableException(
        feature: 'alipay',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message ?? error.code,
      );
    }
  }
}
