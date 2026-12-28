/// C 端商城支付载荷与模拟确认响应模型（1:1 对齐后端 `PayUnifiedOrderResult`）。
///
/// 关键契约约束：
/// - 服务端不存在 `clientPayParams`、`payParams` 或 `orderStr` 字段；
/// - 支付宝 App 支付原样透传纯字符串 [PayUnifiedOrderResult.orderString]；
/// - 微信 App 支付须反序列化 [PayUnifiedOrderResult.appParamsJson]（切勿误用 `orderString`）；
/// - 原生 App 发起 `/pay` 请求必须显式传 `tradeScene = "APP"`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../../../core/utils/money_format.dart';
import 'mall_trade_models.dart';

/// 支付渠道类型枚举。
enum PayChannelType {
  /// 微信支付。
  wechatPay('WECHAT_PAY'),

  /// 支付宝支付。
  alipay('ALIPAY'),

  /// 非生产受控模拟沙箱支付。
  mock('MOCK');

  const PayChannelType(this.apiValue);

  /// 服务端枚举标识。
  final String apiValue;

  /// 解析服务端渠道标识（未知值返回 `null`）。
  static PayChannelType? fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'WECHAT_PAY' => PayChannelType.wechatPay,
      'ALIPAY' => PayChannelType.alipay,
      'MOCK' => PayChannelType.mock,
      _ => null,
    };
  }
}

/// 支付交易场景常量。
final class PayTradeScene {
  const PayTradeScene._();

  /// 原生移动 App 支付场景（缺省会导致后端走 JSAPI 并报 `128028`）。
  static const String app = 'APP';
}

/// 统一下单扁平支付凭据模型（完整覆盖服务端 `PayUnifiedOrderResult` 15 个字段）。
final class PayUnifiedOrderResult {
  /// 构造统一下单结果。
  const PayUnifiedOrderResult({
    this.available = false,
    this.payOrderNo = '',
    this.channel,
    this.tradeScene = '',
    this.merchantCode = '',
    this.status = '',
    this.amount = '0.00',
    this.qrCode = '',
    this.payUrl = '',
    this.formHtml = '',
    this.orderString = '',
    this.prepayId = '',
    this.jsapiParamsJson = '',
    this.appParamsJson = '',
    this.expireTime = '',
  });

  /// 从服务端 JSON 映射反序列化。
  factory PayUnifiedOrderResult.fromJson(Object? raw) {
    final map = _asMap(raw);
    return PayUnifiedOrderResult(
      available: _asBool(map['available']),
      payOrderNo: _asString(map['payOrderNo']),
      channel: PayChannelType.fromRaw(map['channel']),
      tradeScene: _asString(map['tradeScene']),
      merchantCode: _asString(map['merchantCode']),
      status: _asString(map['status']),
      amount: _asAmount(map['amount']),
      qrCode: _asString(map['qrCode']),
      payUrl: _asString(map['payUrl']),
      formHtml: _asString(map['formHtml']),
      orderString: _asString(map['orderString']),
      prepayId: _asString(map['prepayId']),
      jsapiParamsJson: _asString(map['jsapiParamsJson']),
      appParamsJson: _asString(map['appParamsJson']),
      expireTime: _asString(map['expireTime']),
    );
  }

  /// 支付扩展是否可用。
  final bool available;

  /// 平台全局唯一支付单号。
  final String payOrderNo;

  /// 支付渠道类型。
  final PayChannelType? channel;

  /// 交易场景类型。
  final String tradeScene;

  /// 命中的逻辑商户编码。
  final String merchantCode;

  /// 支付单主状态（`WAITING` / `SUCCESS` / `CLOSED` / `EXPIRED`）。
  final String status;

  /// 应付金额（十进制元字符串）。
  final String amount;

  /// 扫码支付二维码内容。
  final String qrCode;

  /// 网页或 H5 支付地址。
  final String payUrl;

  /// 支付宝网页表单 HTML。
  final String formHtml;

  /// 支付宝 App 支付签名订单串（微信端切勿误用此字段）。
  final String orderString;

  /// 渠道预支付会话标识。
  final String prepayId;

  /// 小程序/公众号 JSAPI 调起参数 JSON 字符串。
  final String jsapiParamsJson;

  /// 微信 App 端调起参数 JSON 字符串（小写键，秒级字符串 `timestamp`）。
  final String appParamsJson;

  /// 支付过期时间字符串。
  final String expireTime;
}

/// 非生产环境模拟确认支付结果模型。
final class MallMockPayResult {
  /// 构造模拟支付结果。
  const MallMockPayResult({
    this.orderNo = '',
    this.payOrderNo = '',
    this.confirmed = false,
    this.orderStatus = MallOrderStatus.pendingPay,
    this.payStatus = '',
    this.message = '',
  });

  /// 从服务端 JSON 映射反序列化。
  factory MallMockPayResult.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallMockPayResult(
      orderNo: _asString(map['orderNo']),
      payOrderNo: _asString(map['payOrderNo']),
      confirmed: _asBool(map['confirmed']),
      orderStatus: MallOrderStatus.fromRaw(map['orderStatus']),
      payStatus: _asString(map['payStatus']),
      message: _asString(map['message']),
    );
  }

  /// 商城业务订单号。
  final String orderNo;

  /// 关联支付单号。
  final String payOrderNo;

  /// 模拟支付是否已确认成功。
  final bool confirmed;

  /// 确认后最新订单主状态。
  final MallOrderStatus orderStatus;

  /// 确认后最新支付状态编码。
  final String payStatus;

  /// 可选说明信息。
  final String message;
}

// --- 内部 JSON 防御性解析辅助 ---

Map<String, Object?> _asMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return const <String, Object?>{};
}

String _asString(Object? raw, [String fallback = '']) {
  if (raw == null) {
    return fallback;
  }
  return raw.toString().trim();
}

String _asAmount(Object? raw, [String fallback = '0.00']) {
  if (raw == null) {
    return fallback;
  }
  final text = raw.toString().trim();
  if (text.isEmpty) {
    return fallback;
  }
  return MoneyFormat.formatYuanString(text);
}

bool _asBool(Object? raw) {
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  final normalized = raw?.toString().trim().toLowerCase() ?? '';
  return normalized == 'true' || normalized == '1';
}
