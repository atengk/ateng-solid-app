/// 商城域外层平台门面离线 Fake 集合（随 `test/features/mall/` 物理裁剪一并清理）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/platform/platform_exceptions.dart';
import 'package:ateng_solid_app/features/mall/platform/alipay_facade.dart';
import 'package:ateng_solid_app/features/mall/platform/share_facade.dart';
import 'package:ateng_solid_app/features/mall/platform/wechat_pay_facade.dart';

/// 微信 App 支付门面 Fake。
final class FakeWechatPayFacade implements WechatPayFacade {
  /// 构造微信支付 Fake。
  FakeWechatPayFacade({
    this.nextResult = const WechatPayResult(
      outcome: WechatPayOutcome.success,
      errCode: 0,
    ),
    this.errorReason,
  });

  /// 预设返回值。
  WechatPayResult nextResult;

  /// 非空时抛出指定不可用原因。
  PlatformUnavailableReason? errorReason;

  /// 调用次数。
  int callCount = 0;

  /// 最近一次支付请求参数。
  WechatPayRequest? lastRequest;

  @override
  Future<WechatPayResult> pay({
    required AppEnv env,
    required WechatPayRequest request,
  }) async {
    callCount++;
    lastRequest = request;
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(feature: 'wechat_pay', reason: reason);
    }
    return nextResult;
  }
}

/// 支付宝 App 支付门面 Fake。
final class FakeAlipayFacade implements AlipayFacade {
  /// 构造支付宝支付 Fake。
  FakeAlipayFacade({
    this.installed = true,
    this.nextResult = const AlipayResult(
      outcome: AlipayOutcome.needVerify,
      resultStatus: '9000',
    ),
    this.errorReason,
  });

  /// 模拟是否已安装支付宝客户端。
  bool installed;

  /// 预设支付返回值。
  AlipayResult nextResult;

  /// 非空时抛出指定不可用原因。
  PlatformUnavailableReason? errorReason;

  /// 调用次数。
  int callCount = 0;

  /// 最近一次传入的签名订单串。
  String? lastOrderString;

  /// 最近一次传入的 iOS Universal Link。
  String? lastUniversalLink;

  @override
  Future<bool> isInstalled() async => installed;

  @override
  Future<AlipayResult> pay({
    required String orderString,
    String? universalLink,
  }) async {
    callCount++;
    lastOrderString = orderString;
    lastUniversalLink = universalLink;
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(feature: 'alipay', reason: reason);
    }
    return nextResult;
  }
}

/// 系统原生分享门面 Fake。
final class FakeShareFacade implements ShareFacade {
  /// 构造系统分享 Fake。
  FakeShareFacade({this.shouldSucceed = true, this.errorReason});

  /// 模拟分享返回状态。
  bool shouldSucceed;

  /// 非空时抛出指定不可用原因。
  PlatformUnavailableReason? errorReason;

  /// 调用次数。
  int callCount = 0;

  /// 最近一次分享载荷（便于断言非空 iPad 锚点矩形）。
  SharePayload? lastPayload;

  @override
  Future<bool> share(SharePayload payload) async {
    callCount++;
    lastPayload = payload;
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(
        feature: 'system_share',
        reason: reason,
      );
    }
    return shouldSucceed;
  }
}
