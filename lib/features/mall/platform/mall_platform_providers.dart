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

/// 系统原生分享门面提供者。
final shareFacadeProvider = Provider<ShareFacade>((ref) => SharePlusFacade());
