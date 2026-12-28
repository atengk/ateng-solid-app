/// 商城自治双语字典（严格隔离于 `lib/features/mall/`，零写入核心 ARB）。
///
/// 物理裁剪商城模块时随目录整体移除，保证纯会员骨架词条零残留。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/widgets.dart';

/// 商城模块中英文双语文案集合。
final class MallL10n {
  const MallL10n._({required this.isEnglish});

  /// 当前生效语言是否为英文。
  final bool isEnglish;

  /// 从组件上下文读取当前生效的商城文案集合。
  static MallL10n of(BuildContext context) =>
      fromLocale(Localizations.localeOf(context));

  /// 按指定 [Locale] 构造商城文案集合（非英文统一回落简体中文）。
  static MallL10n fromLocale(Locale locale) =>
      MallL10n._(isEnglish: locale.languageCode.toLowerCase() == 'en');

  /// 关闭按钮文案。
  String get close => isEnglish ? 'Close' : '关闭';

  /// 画廊加载失败提示。
  String get galleryLoadFailed => isEnglish ? 'Unable to load image' : '图片加载失败';

  /// 画廊操作提示。
  String get galleryZoomHint =>
      isEnglish ? 'Pinch or double-tap to zoom' : '双指缩放或双击放大查看';

  /// 商品分享按钮文案。
  String get shareAction => isEnglish ? 'Share' : '分享';

  /// 分享失败提示。
  String get shareFailed =>
      isEnglish ? 'Unable to open share sheet' : '暂时无法调起系统分享';

  /// 微信支付渠道标题。
  String get payWechat => isEnglish ? 'WeChat Pay' : '微信支付';

  /// 支付宝支付渠道标题。
  String get payAlipay => isEnglish ? 'Alipay' : '支付宝';

  /// 模拟沙箱支付渠道标题。
  String get payMock => isEnglish ? 'Sandbox Mock Pay' : '模拟沙箱支付';

  /// 支付取消提示。
  String get payCancelled => isEnglish
      ? 'Payment cancelled. You can retry or switch method.'
      : '已取消支付，可重试或切换其他支付方式';

  /// 支付失败提示。
  String get payFailed => isEnglish
      ? 'Payment failed. Please retry or choose another channel.'
      : '支付未完成，请重试或更换支付方式';

  /// 支付结果确认中文案。
  String get payConfirming => isEnglish
      ? 'Confirming payment status, please refresh shortly.'
      : '支付结果确认中，请稍后刷新订单';

  /// 支付能力未开启降级提示。
  String get payUnavailable => isEnglish
      ? 'Online payment is currently unavailable for this store.'
      : '当前门店暂未开启在线支付';

  /// 通用重试按钮文案。
  String get retry => isEnglish ? 'Retry' : '重试';

  /// 通用刷新按钮文案。
  String get refresh => isEnglish ? 'Refresh' : '刷新';

  /// 凭证图片超过 5MB 提示。
  String get evidenceTooLarge =>
      isEnglish ? 'Each photo must be 5MB or smaller.' : '单张凭证图片不能超过 5MB';

  /// 凭证图片格式非法提示。
  String get evidenceUnsupportedFormat => isEnglish
      ? 'Only JPG, JPEG, PNG, or WEBP photos are supported.'
      : '仅支持 JPG、JPEG、PNG 或 WEBP 格式图片';

  /// 凭证图片为空提示。
  String get evidenceEmptyFile =>
      isEnglish ? 'Selected image is empty.' : '所选图片内容为空';
}
