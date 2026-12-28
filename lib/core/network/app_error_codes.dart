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

  /// 支付商户未配置。
  static const int payMerchantNotConfigured = 126001;

  /// 支付商户已停用。
  static const int payMerchantDisabled = 126003;

  /// 订单已完成支付，请勿重复支付。
  static const int payOrderAlreadyPaid = 126008;

  /// 支付单当前状态不允许此操作。
  static const int payOrderStateNotAllowed = 126010;

  /// 支付并发锁繁忙，请稍后重试。
  static const int payLockBusy = 126011;

  /// 上游支付渠道网关请求失败。
  static const int payChannelGatewayFailed = 126014;

  /// 生产环境禁止发起模拟支付。
  static const int payMockForbiddenInProd = 126018;

  /// 当前门店未开通 `mall` 套餐（触发清购物车钩子并重拉引导配置降级纯会员态）。
  static const int mallPackageNotGranted = 128001;

  /// 首页轮播配置不存在。
  static const int mallBannerNotFound = 128002;

  /// 轮播跳转目标无效或已删除。
  static const int mallBannerTargetInvalid = 128003;

  /// 商品分类不存在。
  static const int mallCategoryNotFound = 128004;

  /// 商品分类层级超出上限（最多两级）。
  static const int mallCategoryLevelExceeded = 128005;

  /// 同级分类名称重复。
  static const int mallCategoryNameDuplicate = 128006;

  /// 分类下存在子分类或商品，禁止删除。
  static const int mallCategoryHasChildrenOrProducts = 128007;

  /// 商品不存在。
  static const int mallProductNotFound = 128008;

  /// 商品编码重复。
  static const int mallProductCodeDuplicate = 128009;

  /// 商品已下架或暂不可售。
  static const int mallProductNotOnSale = 128010;

  /// 商品上架中或存在在途订单/售后，禁止删除。
  static const int mallProductDeleteForbidden = 128011;

  /// 上架商品至少需要一个启用且售价大于零的规格。
  static const int mallProductOnSaleInvalid = 128012;

  /// 商品规格不存在。
  static const int mallSkuNotFound = 128013;

  /// 规格编码重复。
  static const int mallSkuCodeDuplicate = 128014;

  /// 商品库存不足。
  static const int mallStockInsufficient = 128015;

  /// 购物车商品种类已达上限（50 种）。
  static const int mallCartLimitExceeded = 128016;

  /// 购物车中无有效可结算商品。
  static const int mallCartItemInvalid = 128017;

  /// 收货地址不存在。
  static const int mallAddressNotFound = 128018;

  /// 收货地址数量已达上限（20 条）。
  static const int mallAddressLimitExceeded = 128019;

  /// 商品购买数量须在 `1 .. 99` 之间。
  static const int mallItemQtyInvalid = 128020;

  /// 订单不存在。
  static const int mallOrderNotFound = 128021;

  /// 当前订单状态不支持此操作。
  static const int mallOrderStateNotAllowed = 128022;

  /// 商品价格已变动，请确认最新金额后重新提交。
  static const int mallOrderPriceChanged = 128023;

  /// 订单已提交，请勿重复操作。
  static const int mallOrderDuplicateSubmit = 128024;

  /// 订单已超时关闭。
  static const int mallOrderExpired = 128025;

  /// 订单存在处理中的售后申请。
  static const int mallOrderHasActiveAfterSale = 128026;

  /// 支付服务未启用。
  static const int mallPayServiceUnavailable = 128027;

  /// 微信支付需要绑定微信账号 `openId`。
  static const int mallPayOpenIdRequired = 128028;

  /// 模拟支付未启用或当前环境禁止使用。
  static const int mallMockPayDisabled = 128029;

  /// 售后申请单不存在。
  static const int mallAfterSaleNotFound = 128030;

  /// 该订单已存在进行中的售后申请。
  static const int mallAfterSaleDuplicate = 128031;

  /// 订单已超过售后申请有效期。
  static const int mallAfterSaleWindowExpired = 128032;

  /// 当前售后状态不支持此操作。
  static const int mallAfterSaleStateNotAllowed = 128033;

  /// 售后凭证图片不合法或超过张数上限。
  static const int mallAfterSaleEvidenceInvalid = 128034;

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
