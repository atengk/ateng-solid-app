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

  @override
  String get homeLoginNowAction => '登录 / 注册';

  @override
  String homeMemberWelcome(String name) {
    return '你好，$name';
  }

  @override
  String get homeProfileAction => '编辑个人资料';

  @override
  String get mineTapToLogin => '点击登录 / 注册';

  @override
  String get mineItemProfile => '个人资料';

  @override
  String get mineItemProfileDesc => '管理昵称、性别与头像';

  @override
  String get mineLogoutButton => '退出登录';

  @override
  String get mineLogoutConfirmTitle => '确认退出登录';

  @override
  String get mineLogoutConfirmBody => '退出后将清空本地会话令牌、购物车缓存并重置应用锁，是否继续？';

  @override
  String get mineLogoutSuccess => '已退出登录';

  @override
  String mineMemberNoPrefix(String memberNo) {
    return '编号：$memberNo';
  }

  @override
  String get loginTitle => '会员登录';

  @override
  String get loginSubtitle => '请选择登录方式，登录后可管理个人资料与安全设置';

  @override
  String get loginReauthBannerTitle => '需重新验证身份';

  @override
  String get loginReauthBannerBody => '为保障账号安全，请重新完成一次登录后自动返回原操作页面。';

  @override
  String get loginSessionExpiredNotice => '登录状态已失效，请重新登录。';

  @override
  String get loginAccountDisabledNotice => '当前会员账号已停用，请联系客服处理。';

  @override
  String get loginAgreementPrefix => '我已阅读并同意';

  @override
  String get loginAgreementAnd => '与';

  @override
  String get loginAgreementRequiredToast => '请先阅读并勾选《用户服务协议》与《隐私保护政策》';

  @override
  String get loginPhoneLabel => '手机号';

  @override
  String get loginPhoneHint => '请输入手机号';

  @override
  String get loginPhoneInvalid => '请输入正确的手机号';

  @override
  String get loginSmsCodeLabel => '短信验证码';

  @override
  String get loginSmsCodeHint => '请输入验证码';

  @override
  String get loginSmsCodeRequired => '请输入短信验证码';

  @override
  String get loginSmsSendButton => '获取验证码';

  @override
  String loginSmsCountdown(int seconds) {
    return '${seconds}s 后重发';
  }

  @override
  String get loginSmsSendSuccess => '验证码已发送，请注意查收';

  @override
  String get loginSmsSubmitButton => '短信登录';

  @override
  String get loginThirdPartySection => '其他登录方式';

  @override
  String get loginWechatButton => '微信一键登录';

  @override
  String get loginAppleButton => '通过 Apple 登录';

  @override
  String get loginMockSectionTitle => '演示模拟登录';

  @override
  String get loginMockSectionHint => '当前环境已开启服务端受控模拟登录，仅供联调与体验使用。';

  @override
  String get loginMockPhoneLabel => '模拟手机号（可选）';

  @override
  String get loginMockNicknameLabel => '模拟昵称（可选）';

  @override
  String get loginMockSubmitButton => '一键模拟登录';

  @override
  String get loginSuccessToast => '登录成功';

  @override
  String get loginNoMethodHint => '当前门店暂未开放可用的登录方式，请联系管理员。';

  @override
  String get platformWechatMissingConfig => '微信登录暂未配置开放平台参数';

  @override
  String get platformWechatNotInstalled => '未检测到微信客户端，请先安装微信';

  @override
  String get platformWechatCancelled => '已取消微信授权';

  @override
  String get platformAppleCancelled => '已取消 Apple 登录';

  @override
  String get platformAppleUnsupported => '当前设备不支持 Apple 登录';

  @override
  String get platformGenericFailed => '第三方授权失败，请稍后重试';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileAvatarChange => '更换头像';

  @override
  String get profileAvatarFromGallery => '从相册选择';

  @override
  String get profileAvatarFromCamera => '拍照';

  @override
  String get profileAvatarTooLarge => '图片大小不能超过 2MB，请重新选择';

  @override
  String get profileAvatarUploadSuccess => '头像已更新';

  @override
  String get profileNicknameLabel => '昵称';

  @override
  String get profileNicknameHint => '1~64 个字符';

  @override
  String get profileNicknameInvalid => '昵称长度须在 1 到 64 个字符之间';

  @override
  String get profileGenderLabel => '性别';

  @override
  String get profileGenderMale => '男';

  @override
  String get profileGenderFemale => '女';

  @override
  String get profileGenderUnknown => '保密';

  @override
  String get profilePhoneLabel => '手机号';

  @override
  String get profilePhoneUnbound => '未绑定';

  @override
  String get profileMemberNoLabel => '会员编号';

  @override
  String get profileRegisterChannelLabel => '注册渠道';

  @override
  String get profileChannelSms => '短信验证码';

  @override
  String get profileChannelWechatMp => '微信小程序';

  @override
  String get profileChannelWechatApp => '微信 App';

  @override
  String get profileChannelApple => 'Sign in with Apple';

  @override
  String get profileChannelMock => '演示模拟';

  @override
  String get profileCreateTimeLabel => '注册时间';

  @override
  String get profileSaveButton => '保存修改';

  @override
  String get profileSaveSuccess => '资料已保存';

  @override
  String get profileLoadFailed => '资料加载失败，请重试';

  @override
  String get mineItemSecurity => '账号与安全';

  @override
  String get mineItemSecurityDesc => '手机号、第三方绑定、应用锁与注销';

  @override
  String get securityTitle => '账号与安全';

  @override
  String get securitySectionPhone => '手机号绑定';

  @override
  String get securityPhoneBoundLabel => '当前手机号';

  @override
  String get securityPhoneBindAction => '绑定手机号';

  @override
  String get securityPhoneChangeAction => '更换手机号';

  @override
  String get securityBindPhoneSheetTitle => '绑定 / 更换手机号';

  @override
  String get securityBindPhoneSubmit => '确认绑定';

  @override
  String get securityBindPhoneSuccess => '手机号已更新';

  @override
  String get securityPhoneConflictError => '该手机号已被同门店其他账号绑定，不支持自动合并';

  @override
  String get securitySectionIdentities => '第三方登录方式';

  @override
  String get securityIdentityWechatMp => '微信小程序';

  @override
  String get securityIdentityWechatApp => '微信 App';

  @override
  String get securityIdentityApple => 'Sign in with Apple';

  @override
  String get securityIdentityBound => '已绑定';

  @override
  String get securityIdentityUnbound => '未绑定';

  @override
  String get securityIdentityBindAction => '去绑定';

  @override
  String get securityIdentityUnbindAction => '解绑';

  @override
  String get securityIdentityUnbindConfirmTitle => '确认解除绑定';

  @override
  String securityIdentityUnbindConfirmBody(String channel) {
    return '解绑“$channel”后，您将无法继续通过该方式登录当前账号，是否继续？';
  }

  @override
  String get securityIdentityLastCredentialHint => '至少保留一种可用登录方式';

  @override
  String get securityIdentityBindSuccess => '第三方账号已绑定';

  @override
  String get securityIdentityUnbindSuccess => '第三方账号已解绑';

  @override
  String get securityIdentityConflictError => '该第三方身份已被同门店其他账号绑定，不支持自动合并';

  @override
  String get securityIdentityLoadFailed => '加载第三方绑定列表失败，请重试';

  @override
  String get securityIdentityEmptyHint => '当前门店暂未开启第三方登录绑定';

  @override
  String get securitySectionAppLock => '安全锁';

  @override
  String get securityAppLockTitle => '生物识别应用锁';

  @override
  String get securityAppLockDesc => '冷启动或后台满 30 秒后需验证生物识别或锁屏密码';

  @override
  String get securityAppLockEnableReason => '请验证身份以开启应用锁';

  @override
  String get securityAppLockDisableReason => '请验证身份以关闭应用锁';

  @override
  String get securityAppLockUnlockReason => '请验证身份以解锁应用';

  @override
  String get securityAppLockUnsupported => '当前设备不支持生物识别或锁屏密码验证';

  @override
  String get securityAppLockNotEnrolled => '请先在系统设置中录入指纹、面容或锁屏密码';

  @override
  String get securityAppLockCancelled => '已取消身份验证';

  @override
  String get securityAppLockFailed => '身份验证未通过，请重试';

  @override
  String get securityAppLockEnabledToast => '已开启应用锁';

  @override
  String get securityAppLockDisabledToast => '已关闭应用锁';

  @override
  String get securitySectionDanger => '危险操作';

  @override
  String get securityDeleteAccountTitle => '注销账号';

  @override
  String get securityDeleteAccountDesc => '不可逆操作，立即匿名化档案并释放绑定信息';

  @override
  String get deleteAccountTitle => '注销账号';

  @override
  String get deleteAccountRiskTitle => '注销前请知悉（不可逆）';

  @override
  String get deleteAccountRiskAnonymize => '会员个人档案将被立即匿名化处理且无法恢复。';

  @override
  String get deleteAccountRiskRelease => '已绑定的手机号与第三方登录身份将被释放。';

  @override
  String get deleteAccountRiskLogout => '全部设备会话将立即强制下线。';

  @override
  String get deleteAccountRiskNewAccount => '未来若使用相同方式重新登录，将被视为全新账号。';

  @override
  String get deleteAccountPhoneTrackTitle => '短信验证码核验';

  @override
  String deleteAccountPhoneTrackBody(String phone) {
    return '验证码将发送至当前已绑定手机号（$phone）。';
  }

  @override
  String get deleteAccountThirdPartyTrackTitle => '纯第三方账号核验';

  @override
  String get deleteAccountThirdPartyTrackBody =>
      '当前账号未绑定手机号。勾选下方确认后提交，若超出近期登录复验窗口将引导您重新验证身份。';

  @override
  String get deleteAccountConfirmCheckbox => '我已了解上述不可逆后果，确认立即注销账号';

  @override
  String get deleteAccountSubmitButton => '确认注销账号';

  @override
  String get deleteAccountBlockedTitle => '当前暂无法注销';

  @override
  String get deleteAccountReauthTitle => '需要重新验证身份';

  @override
  String get deleteAccountReauthBody =>
      '为保障账号安全，纯第三方账号注销需在近期完成一次重新登录验证。是否立即前往重新验证？';

  @override
  String get deleteAccountReauthButton => '重新验证身份';

  @override
  String get deleteAccountSuccessToast => '账号已注销，已返回游客首页';

  @override
  String get biometricOverlayTitle => '应用已锁定';

  @override
  String get biometricOverlayBody => '为保护您的会员隐私，请验证生物识别或系统锁屏密码继续使用。';

  @override
  String get biometricOverlayUnlockButton => '立即解锁';

  @override
  String get biometricOverlayEscapeButton => '退出登录并关闭应用锁';

  @override
  String get biometricEscapeConfirmTitle => '退出登录并关闭应用锁';

  @override
  String get biometricEscapeConfirmBody => '退出后将清空本地会话并关闭生物识别应用锁，返回游客模式。是否继续？';

  @override
  String get homeScannerTooltip => '扫一扫';

  @override
  String get mineItemScanner => '扫一扫';

  @override
  String get mineItemScannerDesc => '扫描门店、商品或应用链接二维码';

  @override
  String get mineItemSettings => '设置';

  @override
  String get mineItemSettingsDesc => '外观、语言、缓存清理与检查更新';

  @override
  String get mineItemAbout => '关于我们';

  @override
  String get mineItemAboutDesc => '版本信息与工信部双备案公示';

  @override
  String get mineUpdateBadgeLabel => '新版本';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionCache => '存储与缓存';

  @override
  String get settingsCacheSizeLabel => '当前缓存大小';

  @override
  String get settingsCacheCalculating => '正在统计…';

  @override
  String get settingsCacheClearButton => '清理缓存';

  @override
  String get settingsCacheClearSuccess => '已清理图片与临时缓存';

  @override
  String get settingsCacheSafeHint =>
      '仅清理图片磁盘/内存缓存与临时目录，绝不触碰登录令牌、隐私同意、门店、外观语言偏好与生物识别应用锁。';

  @override
  String get settingsSectionUpdate => '版本与更新';

  @override
  String get settingsCheckUpdateTitle => '检查更新';

  @override
  String get settingsCheckUpdateChecking => '正在检查…';

  @override
  String settingsCheckUpdateHasNew(String version) {
    return '发现新版本 $version';
  }

  @override
  String get settingsCheckUpdateUpToDate => '当前已是最新版本';

  @override
  String get settingsCheckUpdateFailed => '检查更新失败，请稍后重试';

  @override
  String get settingsSectionPermissions => '权限用途说明';

  @override
  String get settingsPermCameraTitle => '相机权限';

  @override
  String get settingsPermCameraDesc => '仅在您主动开启扫一扫识别二维码时申请使用';

  @override
  String get settingsPermBiometricTitle => '生物识别与锁屏凭据';

  @override
  String get settingsPermBiometricDesc => '仅在本地安全域核验应用锁，不上传任何生物特征数据';

  @override
  String get settingsPermPhotosTitle => '系统相册选择器';

  @override
  String get settingsPermPhotosDesc => '更换头像走系统单选器，不申请宽泛相册读取权限';

  @override
  String get updateForceTitle => '发现必须更新的新版本';

  @override
  String get updateOptionalTitle => '发现新版本';

  @override
  String updateVersionBadge(String version) {
    return '版本 $version';
  }

  @override
  String get updateDefaultMessage => '为获得更稳定的体验与安全保障，建议立即升级至最新版本。';

  @override
  String get updateForceAction => '立即前往更新';

  @override
  String get updateOptionalAction => '前往更新';

  @override
  String get updateLaterAction => '稍后再说';

  @override
  String get updateOpenUrlFailed => '无法打开外部更新链接，请稍后重试';

  @override
  String get scannerTitle => '扫一扫';

  @override
  String get scannerScanHint => '请将门店码、商品码或应用链接二维码放入框内';

  @override
  String get scannerRationaleTitle => '相机权限使用说明';

  @override
  String get scannerRationaleBody =>
      '扫一扫需要访问您的相机，仅用于识别门店二维码、商品码及本应用专属链接，不会留存或上传拍摄画面。';

  @override
  String get scannerRequestPermissionButton => '授权并开启扫码';

  @override
  String get scannerPermanentDeniedTitle => '相机权限已被关闭';

  @override
  String get scannerPermanentDeniedBody => '您已永久拒绝相机权限，请在系统设置中重新开启后再使用扫一扫功能。';

  @override
  String get scannerOpenSettingsButton => '前往系统设置';

  @override
  String get scannerUnrecognizedCode => '未识别的应用二维码，仅支持门店或商品码';

  @override
  String get scannerStandaloneRejected => '当前为独立品牌应用，不支持切换门店';

  @override
  String get scannerMallUnavailable => '当前门店未开通商城服务';

  @override
  String get scannerSwitchConfirmTitle => '切换门店确认';

  @override
  String scannerSwitchConfirmBody(String tenantId) {
    return '检测到其他门店二维码（编号 $tenantId）。您当前已登录，切换门店将注销旧会话并清空本地缓存，是否继续？';
  }

  @override
  String get scannerSwitchSuccess => '已切换至目标门店';

  @override
  String get aboutTitle => '关于我们';

  @override
  String aboutVersionText(String version, String buildNumber) {
    return 'v$version ($buildNumber)';
  }

  @override
  String get aboutSectionFiling => '合规备案公示';

  @override
  String get aboutFilingQueryHint => '点击前往工信部官方备案查询页';

  @override
  String get aboutOpenFilingFailed => '无法打开官方备案查询链接';
}
