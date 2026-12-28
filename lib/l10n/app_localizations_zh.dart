// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Ateng Solid';

  @override
  String get brandSubtitle => '跨平台原生 C 端会员骨架';

  @override
  String get shellReadyHint => '工程基线已就绪，支持深浅色与双语切换';

  @override
  String get themeLightLabel => '浅色';

  @override
  String get themeDarkLabel => '深色';

  @override
  String get themeSystemLabel => '跟随系统';

  @override
  String get languageZhLabel => '简体中文';

  @override
  String get languageEnLabel => 'English';

  @override
  String get commonRetry => '重试';

  @override
  String get commonCancel => '取消';

  @override
  String get commonConfirm => '确定';

  @override
  String get commonBack => '返回';

  @override
  String get commonLoading => '正在加载…';

  @override
  String get commonNotConfigured => '待配置';

  @override
  String get navHome => '首页';

  @override
  String get navCategory => '分类';

  @override
  String get navCart => '购物车';

  @override
  String get navMine => '我的';

  @override
  String get privacyGateTitle => '隐私保护与服务协议提示';

  @override
  String privacyGateWelcome(String brandName) {
    return '感谢使用 $brandName。在您浏览与使用前，请先阅读并了解以下协议与权限说明：';
  }

  @override
  String get privacyGateSummary =>
      '在您点击“同意并继续”之前，我们不会读取任何安全存储、不会注册第三方 SDK，也不会发起任何网络请求。同意后，我们仅在提供会员认证、门店服务与安全风控所必需的最小范围内处理相关信息。';

  @override
  String get privacyGateReadPrompt => '请仔细阅读：';

  @override
  String get privacyGateAgreeButton => '同意并继续';

  @override
  String get privacyGateDisagreeButton => '暂不同意';

  @override
  String get privacyGateRefusedTitle => '未同意隐私保护协议';

  @override
  String get privacyGateRefusedBody =>
      '由于您尚未同意隐私保护协议，当前仅停留在离线合规说明界面。应用未读取本地安全存储、未初始化任何第三方 SDK，也未发起任何网络请求。您仍可随时阅读相关协议文档，或在准备就绪后重新同意继续使用。';

  @override
  String get privacyGateReagreeButton => '重新阅读并同意';

  @override
  String get privacyGateExitButton => '退出应用';

  @override
  String get legalTermsTitle => '用户服务协议';

  @override
  String get legalPrivacyTitle => '隐私保护政策';

  @override
  String get legalSdkListTitle => '第三方 SDK 清单';

  @override
  String get legalOfflineBadge => '离线内置 · 断网可读';

  @override
  String get legalUpdatedAt => '最近更新：2026-12-28';

  @override
  String get legalEntityLabel => '运营主体';

  @override
  String get legalContactLabel => '客服邮箱';

  @override
  String get legalIcpLabel => 'ICP 备案号';

  @override
  String get legalAppFilingLabel => 'APP 备案号';

  @override
  String legalSectionPrefix(String index) {
    return '第 $index 条';
  }

  @override
  String get bootLoadingText => '正在获取门店配置…';

  @override
  String get bootTenantUnavailableTitle => '当前门店暂不可用';

  @override
  String get bootTenantUnavailableBody =>
      '所选门店可能已停用、过期或暂未开放服务。请尝试重新加载，或在支持聚合切换时更换其他可用门店。';

  @override
  String get bootServiceUnavailableTitle => '服务暂时不可用';

  @override
  String get bootServiceUnavailableBody => '无法完成门店与客户端配置引导，请检查网络连接或稍后再试。';

  @override
  String get bootConfigMissingTitle => '应用服务地址未配置';

  @override
  String get bootConfigMissingBody =>
      '当前正式构建未注入后端服务地址（API_BASE_URL），请联系管理员完成发布配置后重试。';

  @override
  String get bootReloadButton => '重新加载';

  @override
  String get bootSwitchStoreButton => '切换门店';

  @override
  String bootTraceIdLabel(String traceId) {
    return '追踪编号：$traceId';
  }

  @override
  String get storesTitle => '选择门店';

  @override
  String get storesSearchHint => '输入门店名称或编码搜索';

  @override
  String get storesEmpty => '未找到匹配的可用门店';

  @override
  String get storesCurrentTag => '当前门店';

  @override
  String get storesLoadFailed => '门店列表加载失败，请稍后重试';

  @override
  String get storesStandaloneBlocked => '当前为独立品牌应用，不支持切换门店';

  @override
  String get storesSwitchConfirmTitle => '切换门店将退出登录';

  @override
  String storesSwitchConfirmBody(String storeName) {
    return '您当前已登录。切换到“$storeName”前将注销旧会话、清空本地登录态与购物车缓存，并重置应用锁。是否继续？';
  }

  @override
  String storesSwitchSuccess(String storeName) {
    return '已切换至 $storeName';
  }

  @override
  String get storesSwitchFailed => '门店切换失败，请稍后重试';

  @override
  String homeGuestTitle(String brandName) {
    return '欢迎来到 $brandName';
  }

  @override
  String get homeGuestSubtitle => '您当前处于游客体验模式，核心浏览、门店引导与合规文档已就绪。';

  @override
  String get homeCurrentStoreLabel => '当前门店';

  @override
  String get homeModeLabel => '运行模式';

  @override
  String get homeModePureMember => '纯会员模式';

  @override
  String get homeModeStandalone => '独立品牌应用';

  @override
  String get homeModeAggregated => '平台聚合多门店';

  @override
  String get homeSwitchStoreAction => '切换门店';

  @override
  String get homeViewPrivacyAction => '查看隐私政策';

  @override
  String get homeViewTermsAction => '查看用户协议';

  @override
  String get homeViewSdkListAction => '第三方 SDK 清单';

  @override
  String get homeLoginEntryAction => '登录 / 注册（即将上线）';

  @override
  String get homeQuickLinksTitle => '合规与服务入口';

  @override
  String get homeCapabilitiesTitle => '已就绪基础能力';

  @override
  String get homeCapPrivacy => '零抢跑隐私冷启动门禁与断网可读合规文档';

  @override
  String get homeCapStorage => '双端自愈安全存储（Android 解密异常降级 / iOS 残留清理）';

  @override
  String get homeCapRouter => '单例路由宿主与 4/2 Tab 静态导航映射引擎';

  @override
  String get mineTitle => '我的';

  @override
  String get mineGuestName => '游客用户';

  @override
  String get mineGuestHint => '登录后可管理个人资料、安全设置与第三方账号绑定';

  @override
  String get mineLoginLaterBadge => '认证模块接入中';

  @override
  String get mineSectionServices => '常用服务';

  @override
  String get mineSectionCompliance => '合规与隐私';

  @override
  String get mineSectionPreferences => '外观与语言';

  @override
  String get mineItemStoreSwitch => '切换门店';

  @override
  String get mineItemStoreSwitchDesc => '浏览并切换至其他可用门店';

  @override
  String get mineItemTerms => '用户服务协议';

  @override
  String get mineItemPrivacy => '隐私保护政策';

  @override
  String get mineItemSdkList => '第三方 SDK 清单';

  @override
  String get mineItemTheme => '外观主题';

  @override
  String get mineItemLanguage => '显示语言';

  @override
  String mineCurrentStorePrefix(String storeName) {
    return '门店：$storeName';
  }

  @override
  String mineEntityFooter(String entity, String email) {
    return '$entity · 客服 $email';
  }
}
