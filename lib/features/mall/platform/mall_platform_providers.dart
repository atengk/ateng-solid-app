/// 商城域外层原生能力 Provider 汇总（仅在 `lib/features/mall/` 内部自治）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_providers.dart';
import 'alipay_facade.dart';
import 'share_facade.dart';
import 'wechat_pay_facade.dart';

/// 微信 App 支付门面提供者（复用核心微信登录门面的共享 `Fluwx` 实例）。
final wechatPayFacadeProvider = Provider<WechatPayFacade>(
  (ref) =>
      FluwxWechatPayFacade(authFacade: ref.watch(wechatAuthFacadeProvider)),
);

/// 支付宝 App 支付门面提供者。
final alipayFacadeProvider = Provider<AlipayFacade>(
  (ref) => TobiasAlipayFacade(),
);

/// 支付结果轮询间隔等待签名（便于离线测试零等待验证 6 次轮询）。
typedef PayPollDelay = Future<void> Function(Duration duration);

/// 支付结果轮询等待函数提供者（生产默认 `Future.delayed`）。
final payPollDelayProvider = Provider<PayPollDelay>(
  (ref) => Future<void>.delayed,
);

/// 系统原生分享门面提供者。
final shareFacadeProvider = Provider<ShareFacade>((ref) => SharePlusFacade());
