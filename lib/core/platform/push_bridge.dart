/// 离线消息推送桥接极薄空抽象接口（零第三方推送 SDK 依赖）。
///
/// 脚手架首期不绑定极光、个推或 FCM 等离线厂商通道；
/// 下游商业二开方可在取得相应主体资质后实现该契约并在隐私协议同意后接入。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 推送点击或透传路由回调签名。
typedef PushDeepLinkCallback = void Function(String link);

/// 离线消息推送桥接抽象契约。
abstract interface class PushBridge {
  /// 初始化推送通道（严禁在隐私冷启动门禁同意前调用）。
  Future<void> initialize();

  /// 获取当前设备推送注册令牌（未启用推送时返回 `null`）。
  Future<String?> getToken();

  /// 绑定当前登录会员标识（用于定向服务通知）。
  Future<void> bindMember(String memberId);

  /// 解除会员标识绑定（登出、切店或注销时调用）。
  Future<void> unbindMember();

  /// 注册点击通知栏跳转应用内深链的回调。
  void setOnDeepLink(PushDeepLinkCallback? callback);
}

/// 默认零依赖空实现（不发起任何网络请求与设备标识读取）。
final class NoopPushBridge implements PushBridge {
  /// 构造空实现实例。
  const NoopPushBridge();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Future<void> bindMember(String memberId) async {}

  @override
  Future<void> unbindMember() async {}

  @override
  void setOnDeepLink(PushDeepLinkCallback? callback) {}
}
