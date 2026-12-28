/// 微信 App 原生支付门面（与微信登录共享同一 [Fluwx] 实例及隐私同意后注册态）。
///
/// 严格解析服务端 `PayUnifiedOrderResult.appParamsJson` JSON 字符串中的小写键，
/// 将秒级字符串 `timestamp` 转为整型后交由 `fluwx` v6 发起微信支付；
/// 未配置、未安装、超时与取消结果统一收口为结构化类型，严禁重复调用 `registerApi`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';
import 'dart:convert';

import 'package:fluwx/fluwx.dart';

import '../../../core/config/app_env.dart';
import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/wechat_auth_facade.dart';

/// 微信 App 支付调起请求参数模型。
final class WechatPayRequest {
  /// 构造微信 App 支付请求参数。
  const WechatPayRequest({
    required this.appId,
    required this.partnerId,
    required this.prepayId,
    required this.packageValue,
    required this.nonceStr,
    required this.timestamp,
    required this.sign,
  });

  /// 微信开放平台移动应用 AppID。
  final String appId;

  /// 微信支付商户号。
  final String partnerId;

  /// 微信预支付交易会话 ID。
  final String prepayId;

  /// 扩展字段（通常固定为 `"Sign=WXPay"`）。
  final String packageValue;

  /// 随机字符串。
  final String nonceStr;

  /// 秒级 Unix 时间戳（整型，`fluwx` 映射到原生 UInt32）。
  final int timestamp;

  /// 支付签名。
  final String sign;

  /// 解析服务端 `PayUnifiedOrderResult.appParamsJson` JSON 字符串。
  ///
  /// 缺失必需字段或 `timestamp` 非有效正整数时抛出 [FormatException]。
  factory WechatPayRequest.fromAppParamsJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('appParamsJson 不能为空');
    }
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('appParamsJson 必须是 JSON 对象');
    }

    String readRequiredString(String key) {
      final value = decoded[key]?.toString().trim() ?? '';
      if (value.isEmpty) {
        throw FormatException('appParamsJson 缺少必需字段: $key');
      }
      return value;
    }

    final rawTimestamp = readRequiredString('timestamp');
    final parsedTimestamp = int.tryParse(rawTimestamp);
    if (parsedTimestamp == null || parsedTimestamp <= 0) {
      throw FormatException('appParamsJson timestamp 无效: $rawTimestamp');
    }

    return WechatPayRequest(
      appId: readRequiredString('appid'),
      partnerId: readRequiredString('partnerid'),
      prepayId: readRequiredString('prepayid'),
      packageValue: readRequiredString('package'),
      nonceStr: readRequiredString('noncestr'),
      timestamp: parsedTimestamp,
      sign: readRequiredString('sign'),
    );
  }
}

/// 微信支付 SDK 返回结果分类。
enum WechatPayOutcome {
  /// SDK 返回成功（仍须以服务端订单状态轮询为准）。
  success,

  /// 消费者主动取消支付（`errCode == -2`）。
  cancelled,

  /// 支付失败或渠道异常。
  failed,
}

/// 微信支付 SDK 返回结果。
final class WechatPayResult {
  /// 构造微信支付结果。
  const WechatPayResult({required this.outcome, this.errCode, this.errStr});

  /// 归一化结果分类。
  final WechatPayOutcome outcome;

  /// 微信 SDK 原始错误码（`0` 成功、`-2` 取消）。
  final int? errCode;

  /// 微信 SDK 原始错误描述。
  final String? errStr;

  /// 按微信原生返回码归一化结果对象。
  factory WechatPayResult.fromResponseCode(int? errCode, {String? errStr}) {
    if (errCode == 0) {
      return WechatPayResult(
        outcome: WechatPayOutcome.success,
        errCode: errCode,
        errStr: errStr,
      );
    }
    if (errCode == -2) {
      return WechatPayResult(
        outcome: WechatPayOutcome.cancelled,
        errCode: errCode,
        errStr: errStr,
      );
    }
    return WechatPayResult(
      outcome: WechatPayOutcome.failed,
      errCode: errCode,
      errStr: errStr,
    );
  }
}

/// 微信 App 支付原生门面抽象契约。
abstract interface class WechatPayFacade {
  /// 调起微信客户端完成实物商品订单支付并等待结果回调。
  Future<WechatPayResult> pay({
    required AppEnv env,
    required WechatPayRequest request,
  });
}

/// 基于 `fluwx` v6 共享实例的微信支付门面实现。
final class FluwxWechatPayFacade implements WechatPayFacade {
  /// 构造微信支付门面（注入共享 [WechatAuthFacade] 以复用唯一 [Fluwx] 实例）。
  FluwxWechatPayFacade({required this._authFacade});

  final WechatAuthFacade _authFacade;

  static const Duration _payTimeout = Duration(seconds: 120);

  @override
  Future<WechatPayResult> pay({
    required AppEnv env,
    required WechatPayRequest request,
  }) async {
    final registered = await _authFacade.registerIfConfigured(env: env);
    if (!registered) {
      throw const PlatformUnavailableException(
        feature: 'wechat_pay',
        reason: PlatformUnavailableReason.pluginError,
        detail: 'WeChat SDK registration returned false',
      );
    }
    final client = _authFacade.sharedClient;
    if (client == null) {
      throw const PlatformUnavailableException(
        feature: 'wechat_pay',
        reason: PlatformUnavailableReason.unsupportedPlatform,
        detail: 'Shared Fluwx instance is unavailable',
      );
    }

    final installed = await client.isWeChatInstalled;
    if (!installed) {
      throw const PlatformUnavailableException(
        feature: 'wechat_pay',
        reason: PlatformUnavailableReason.appNotInstalled,
        detail: 'WeChat app is not installed',
      );
    }

    final completer = Completer<WechatPayResult>();
    final subscription = client.addSubscriber((response) {
      if (response is! WeChatPaymentResponse || completer.isCompleted) {
        return;
      }
      completer.complete(
        WechatPayResult.fromResponseCode(
          response.errCode,
          errStr: response.errStr,
        ),
      );
    });

    try {
      final launched = await client.pay(
        which: Payment(
          appId: request.appId,
          partnerId: request.partnerId,
          prepayId: request.prepayId,
          packageValue: request.packageValue,
          nonceStr: request.nonceStr,
          timestamp: request.timestamp,
          sign: request.sign,
        ),
      );
      if (!launched) {
        throw const PlatformUnavailableException(
          feature: 'wechat_pay',
          reason: PlatformUnavailableReason.pluginError,
          detail: 'Failed to launch WeChat Pay',
        );
      }
      return await completer.future.timeout(
        _payTimeout,
        onTimeout: () => throw const PlatformUnavailableException(
          feature: 'wechat_pay',
          reason: PlatformUnavailableReason.pluginError,
          detail: 'WeChat Pay callback timed out',
        ),
      );
    } finally {
      subscription.cancel();
    }
  }
}
