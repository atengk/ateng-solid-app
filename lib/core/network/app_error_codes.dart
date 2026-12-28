/// `ateng-solid-app` 跨端统一业务错误码常量（对齐 `Spec 12A` 后端契约）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 原生 App 业务与传输错误码清单。
final class AppErrorCodes {
  const AppErrorCodes._();

  /// 请求成功。
  static const int success = 200;

  /// 未登录或会话令牌失效。
  static const int unauthorized = 401;

  /// 门店/租户停用、过期或非法 `X-Tenant-Id`（严禁跳登录死循环）。
  static const int tenantUnavailable = 101005;

  /// 会员账号已停用（同 `401` 单飞清态并跳登录提示联系客服）。
  static const int memberDisabled = 127002;

  /// 手机号已被同门店其他会员绑定。
  static const int phoneAlreadyBound = 127003;

  /// 终端应用未登记。
  static const int clientAppNotFound = 127005;

  /// 终端应用已停用。
  static const int clientAppDisabled = 127006;

  /// 终端应用与当前租户不匹配（串租户拦截）。
  static const int clientAppTenantMismatch = 127008;

  /// 短信验证码错误或已失效。
  static const int smsCodeInvalid = 127018;

  /// 短信发送频率超限。
  static const int smsRateLimited = 127019;

  /// 当前门店未授予 `member` 套餐能力。
  static const int memberPackageNotGranted = 127023;

  /// 第三方身份已被同门店其他会员绑定。
  static const int identityAlreadyBound = 127024;

  /// 最后一种可用登录凭证禁止解绑。
  static const int lastIdentityUnbindBlocked = 127025;

  /// 存在在途订单或进行中售后，阻断即时自助注销。
  static const int accountDeleteBlocked = 127026;

  /// 纯三方未绑手机注销超出近期认证窗口，需重新验证身份。
  static const int accountDeleteReauthRequired = 127027;

  /// Apple 登录凭证校验失败。
  static const int appleLoginFailed = 127032;

  /// 微信开放平台移动应用登录失败。
  static const int wechatAppLoginFailed = 127033;

  /// 当前会员未绑定目标第三方渠道。
  static const int identityNotBound = 127034;

  /// 当前门店未开通 `mall` 套餐（触发清购物车钩子并重拉引导配置降级纯会员态）。
  static const int mallPackageNotGranted = 128001;

  /// 属于服务不可用/客户端配置阻断的启动兜底错误码集合。
  static const Set<int> bootFatalCodes = <int>{
    clientAppNotFound,
    clientAppDisabled,
    clientAppTenantMismatch,
    memberPackageNotGranted,
  };

  /// 是否属于必须切至全局启动兜底覆层的错误码（含门店不可用与客户端阻断）。
  static bool isBootFallbackCode(int code) =>
      code == tenantUnavailable || bootFatalCodes.contains(code);

  /// 是否属于会话失效类错误码（需单飞清理会话并引导重新登录）。
  static bool isSessionInvalidCode(int code) =>
      code == unauthorized || code == memberDisabled;
}
