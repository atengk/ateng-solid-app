import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'Ateng Solid'**
  String get appTitle;

  /// No description provided for @brandSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'跨平台原生 C 端会员骨架'**
  String get brandSubtitle;

  /// No description provided for @shellReadyHint.
  ///
  /// In zh, this message translates to:
  /// **'工程基线已就绪，支持深浅色与双语切换'**
  String get shellReadyHint;

  /// No description provided for @themeLightLabel.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLightLabel;

  /// No description provided for @themeDarkLabel.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDarkLabel;

  /// No description provided for @themeSystemLabel.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystemLabel;

  /// No description provided for @languageZhLabel.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get languageZhLabel;

  /// No description provided for @languageEnLabel.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get languageEnLabel;

  /// No description provided for @commonRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get commonConfirm;

  /// No description provided for @commonBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get commonBack;

  /// No description provided for @commonLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载…'**
  String get commonLoading;

  /// No description provided for @commonNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'待配置'**
  String get commonNotConfigured;

  /// No description provided for @navHome.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get navHome;

  /// No description provided for @navCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get navCategory;

  /// No description provided for @navCart.
  ///
  /// In zh, this message translates to:
  /// **'购物车'**
  String get navCart;

  /// No description provided for @navMine.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get navMine;

  /// No description provided for @privacyGateTitle.
  ///
  /// In zh, this message translates to:
  /// **'隐私保护与服务协议提示'**
  String get privacyGateTitle;

  /// No description provided for @privacyGateWelcome.
  ///
  /// In zh, this message translates to:
  /// **'感谢使用 {brandName}。在您浏览与使用前，请先阅读并了解以下协议与权限说明：'**
  String privacyGateWelcome(String brandName);

  /// No description provided for @privacyGateSummary.
  ///
  /// In zh, this message translates to:
  /// **'在您点击“同意并继续”之前，我们不会读取任何安全存储、不会注册第三方 SDK，也不会发起任何网络请求。同意后，我们仅在提供会员认证、门店服务与安全风控所必需的最小范围内处理相关信息。'**
  String get privacyGateSummary;

  /// No description provided for @privacyGateReadPrompt.
  ///
  /// In zh, this message translates to:
  /// **'请仔细阅读：'**
  String get privacyGateReadPrompt;

  /// No description provided for @privacyGateAgreeButton.
  ///
  /// In zh, this message translates to:
  /// **'同意并继续'**
  String get privacyGateAgreeButton;

  /// No description provided for @privacyGateDisagreeButton.
  ///
  /// In zh, this message translates to:
  /// **'暂不同意'**
  String get privacyGateDisagreeButton;

  /// No description provided for @privacyGateRefusedTitle.
  ///
  /// In zh, this message translates to:
  /// **'未同意隐私保护协议'**
  String get privacyGateRefusedTitle;

  /// No description provided for @privacyGateRefusedBody.
  ///
  /// In zh, this message translates to:
  /// **'由于您尚未同意隐私保护协议，当前仅停留在离线合规说明界面。应用未读取本地安全存储、未初始化任何第三方 SDK，也未发起任何网络请求。您仍可随时阅读相关协议文档，或在准备就绪后重新同意继续使用。'**
  String get privacyGateRefusedBody;

  /// No description provided for @privacyGateReagreeButton.
  ///
  /// In zh, this message translates to:
  /// **'重新阅读并同意'**
  String get privacyGateReagreeButton;

  /// No description provided for @privacyGateExitButton.
  ///
  /// In zh, this message translates to:
  /// **'退出应用'**
  String get privacyGateExitButton;

  /// No description provided for @legalTermsTitle.
  ///
  /// In zh, this message translates to:
  /// **'用户服务协议'**
  String get legalTermsTitle;

  /// No description provided for @legalPrivacyTitle.
  ///
  /// In zh, this message translates to:
  /// **'隐私保护政策'**
  String get legalPrivacyTitle;

  /// No description provided for @legalSdkListTitle.
  ///
  /// In zh, this message translates to:
  /// **'第三方 SDK 清单'**
  String get legalSdkListTitle;

  /// No description provided for @legalOfflineBadge.
  ///
  /// In zh, this message translates to:
  /// **'离线内置 · 断网可读'**
  String get legalOfflineBadge;

  /// No description provided for @legalUpdatedAt.
  ///
  /// In zh, this message translates to:
  /// **'最近更新：2026-12-28'**
  String get legalUpdatedAt;

  /// No description provided for @legalEntityLabel.
  ///
  /// In zh, this message translates to:
  /// **'运营主体'**
  String get legalEntityLabel;

  /// No description provided for @legalContactLabel.
  ///
  /// In zh, this message translates to:
  /// **'客服邮箱'**
  String get legalContactLabel;

  /// No description provided for @legalIcpLabel.
  ///
  /// In zh, this message translates to:
  /// **'ICP 备案号'**
  String get legalIcpLabel;

  /// No description provided for @legalAppFilingLabel.
  ///
  /// In zh, this message translates to:
  /// **'APP 备案号'**
  String get legalAppFilingLabel;

  /// No description provided for @legalSectionPrefix.
  ///
  /// In zh, this message translates to:
  /// **'第 {index} 条'**
  String legalSectionPrefix(String index);

  /// No description provided for @bootLoadingText.
  ///
  /// In zh, this message translates to:
  /// **'正在获取门店配置…'**
  String get bootLoadingText;

  /// No description provided for @bootTenantUnavailableTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前门店暂不可用'**
  String get bootTenantUnavailableTitle;

  /// No description provided for @bootTenantUnavailableBody.
  ///
  /// In zh, this message translates to:
  /// **'所选门店可能已停用、过期或暂未开放服务。请尝试重新加载，或在支持聚合切换时更换其他可用门店。'**
  String get bootTenantUnavailableBody;

  /// No description provided for @bootServiceUnavailableTitle.
  ///
  /// In zh, this message translates to:
  /// **'服务暂时不可用'**
  String get bootServiceUnavailableTitle;

  /// No description provided for @bootServiceUnavailableBody.
  ///
  /// In zh, this message translates to:
  /// **'无法完成门店与客户端配置引导，请检查网络连接或稍后再试。'**
  String get bootServiceUnavailableBody;

  /// No description provided for @bootConfigMissingTitle.
  ///
  /// In zh, this message translates to:
  /// **'应用服务地址未配置'**
  String get bootConfigMissingTitle;

  /// No description provided for @bootConfigMissingBody.
  ///
  /// In zh, this message translates to:
  /// **'当前正式构建未注入后端服务地址（API_BASE_URL），请联系管理员完成发布配置后重试。'**
  String get bootConfigMissingBody;

  /// No description provided for @bootReloadButton.
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get bootReloadButton;

  /// No description provided for @bootSwitchStoreButton.
  ///
  /// In zh, this message translates to:
  /// **'切换门店'**
  String get bootSwitchStoreButton;

  /// No description provided for @bootTraceIdLabel.
  ///
  /// In zh, this message translates to:
  /// **'追踪编号：{traceId}'**
  String bootTraceIdLabel(String traceId);

  /// No description provided for @storesTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择门店'**
  String get storesTitle;

  /// No description provided for @storesSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'输入门店名称或编码搜索'**
  String get storesSearchHint;

  /// No description provided for @storesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的可用门店'**
  String get storesEmpty;

  /// No description provided for @storesCurrentTag.
  ///
  /// In zh, this message translates to:
  /// **'当前门店'**
  String get storesCurrentTag;

  /// No description provided for @storesLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'门店列表加载失败，请稍后重试'**
  String get storesLoadFailed;

  /// No description provided for @storesStandaloneBlocked.
  ///
  /// In zh, this message translates to:
  /// **'当前为独立品牌应用，不支持切换门店'**
  String get storesStandaloneBlocked;

  /// No description provided for @storesSwitchConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'切换门店将退出登录'**
  String get storesSwitchConfirmTitle;

  /// No description provided for @storesSwitchConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'您当前已登录。切换到“{storeName}”前将注销旧会话、清空本地登录态与购物车缓存，并重置应用锁。是否继续？'**
  String storesSwitchConfirmBody(String storeName);

  /// No description provided for @storesSwitchSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已切换至 {storeName}'**
  String storesSwitchSuccess(String storeName);

  /// No description provided for @storesSwitchFailed.
  ///
  /// In zh, this message translates to:
  /// **'门店切换失败，请稍后重试'**
  String get storesSwitchFailed;

  /// No description provided for @homeGuestTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎来到 {brandName}'**
  String homeGuestTitle(String brandName);

  /// No description provided for @homeGuestSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'您当前处于游客体验模式，核心浏览、门店引导与合规文档已就绪。'**
  String get homeGuestSubtitle;

  /// No description provided for @homeCurrentStoreLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前门店'**
  String get homeCurrentStoreLabel;

  /// No description provided for @homeModeLabel.
  ///
  /// In zh, this message translates to:
  /// **'运行模式'**
  String get homeModeLabel;

  /// No description provided for @homeModePureMember.
  ///
  /// In zh, this message translates to:
  /// **'纯会员模式'**
  String get homeModePureMember;

  /// No description provided for @homeModeStandalone.
  ///
  /// In zh, this message translates to:
  /// **'独立品牌应用'**
  String get homeModeStandalone;

  /// No description provided for @homeModeAggregated.
  ///
  /// In zh, this message translates to:
  /// **'平台聚合多门店'**
  String get homeModeAggregated;

  /// No description provided for @homeSwitchStoreAction.
  ///
  /// In zh, this message translates to:
  /// **'切换门店'**
  String get homeSwitchStoreAction;

  /// No description provided for @homeViewPrivacyAction.
  ///
  /// In zh, this message translates to:
  /// **'查看隐私政策'**
  String get homeViewPrivacyAction;

  /// No description provided for @homeViewTermsAction.
  ///
  /// In zh, this message translates to:
  /// **'查看用户协议'**
  String get homeViewTermsAction;

  /// No description provided for @homeViewSdkListAction.
  ///
  /// In zh, this message translates to:
  /// **'第三方 SDK 清单'**
  String get homeViewSdkListAction;

  /// No description provided for @homeLoginEntryAction.
  ///
  /// In zh, this message translates to:
  /// **'登录 / 注册（即将上线）'**
  String get homeLoginEntryAction;

  /// No description provided for @homeQuickLinksTitle.
  ///
  /// In zh, this message translates to:
  /// **'合规与服务入口'**
  String get homeQuickLinksTitle;

  /// No description provided for @homeCapabilitiesTitle.
  ///
  /// In zh, this message translates to:
  /// **'已就绪基础能力'**
  String get homeCapabilitiesTitle;

  /// No description provided for @homeCapPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'零抢跑隐私冷启动门禁与断网可读合规文档'**
  String get homeCapPrivacy;

  /// No description provided for @homeCapStorage.
  ///
  /// In zh, this message translates to:
  /// **'双端自愈安全存储（Android 解密异常降级 / iOS 残留清理）'**
  String get homeCapStorage;

  /// No description provided for @homeCapRouter.
  ///
  /// In zh, this message translates to:
  /// **'单例路由宿主与 4/2 Tab 静态导航映射引擎'**
  String get homeCapRouter;

  /// No description provided for @mineTitle.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get mineTitle;

  /// No description provided for @mineGuestName.
  ///
  /// In zh, this message translates to:
  /// **'游客用户'**
  String get mineGuestName;

  /// No description provided for @mineGuestHint.
  ///
  /// In zh, this message translates to:
  /// **'登录后可管理个人资料、安全设置与第三方账号绑定'**
  String get mineGuestHint;

  /// No description provided for @mineLoginLaterBadge.
  ///
  /// In zh, this message translates to:
  /// **'认证模块接入中'**
  String get mineLoginLaterBadge;

  /// No description provided for @mineSectionServices.
  ///
  /// In zh, this message translates to:
  /// **'常用服务'**
  String get mineSectionServices;

  /// No description provided for @mineSectionCompliance.
  ///
  /// In zh, this message translates to:
  /// **'合规与隐私'**
  String get mineSectionCompliance;

  /// No description provided for @mineSectionPreferences.
  ///
  /// In zh, this message translates to:
  /// **'外观与语言'**
  String get mineSectionPreferences;

  /// No description provided for @mineItemStoreSwitch.
  ///
  /// In zh, this message translates to:
  /// **'切换门店'**
  String get mineItemStoreSwitch;

  /// No description provided for @mineItemStoreSwitchDesc.
  ///
  /// In zh, this message translates to:
  /// **'浏览并切换至其他可用门店'**
  String get mineItemStoreSwitchDesc;

  /// No description provided for @mineItemTerms.
  ///
  /// In zh, this message translates to:
  /// **'用户服务协议'**
  String get mineItemTerms;

  /// No description provided for @mineItemPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'隐私保护政策'**
  String get mineItemPrivacy;

  /// No description provided for @mineItemSdkList.
  ///
  /// In zh, this message translates to:
  /// **'第三方 SDK 清单'**
  String get mineItemSdkList;

  /// No description provided for @mineItemTheme.
  ///
  /// In zh, this message translates to:
  /// **'外观主题'**
  String get mineItemTheme;

  /// No description provided for @mineItemLanguage.
  ///
  /// In zh, this message translates to:
  /// **'显示语言'**
  String get mineItemLanguage;

  /// No description provided for @mineCurrentStorePrefix.
  ///
  /// In zh, this message translates to:
  /// **'门店：{storeName}'**
  String mineCurrentStorePrefix(String storeName);

  /// No description provided for @mineEntityFooter.
  ///
  /// In zh, this message translates to:
  /// **'{entity} · 客服 {email}'**
  String mineEntityFooter(String entity, String email);

  /// No description provided for @homeLoginNowAction.
  ///
  /// In zh, this message translates to:
  /// **'登录 / 注册'**
  String get homeLoginNowAction;

  /// No description provided for @homeMemberWelcome.
  ///
  /// In zh, this message translates to:
  /// **'你好，{name}'**
  String homeMemberWelcome(String name);

  /// No description provided for @homeProfileAction.
  ///
  /// In zh, this message translates to:
  /// **'编辑个人资料'**
  String get homeProfileAction;

  /// No description provided for @mineTapToLogin.
  ///
  /// In zh, this message translates to:
  /// **'点击登录 / 注册'**
  String get mineTapToLogin;

  /// No description provided for @mineItemProfile.
  ///
  /// In zh, this message translates to:
  /// **'个人资料'**
  String get mineItemProfile;

  /// No description provided for @mineItemProfileDesc.
  ///
  /// In zh, this message translates to:
  /// **'管理昵称、性别与头像'**
  String get mineItemProfileDesc;

  /// No description provided for @mineLogoutButton.
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get mineLogoutButton;

  /// No description provided for @mineLogoutConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认退出登录'**
  String get mineLogoutConfirmTitle;

  /// No description provided for @mineLogoutConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'退出后将清空本地会话令牌、购物车缓存并重置应用锁，是否继续？'**
  String get mineLogoutConfirmBody;

  /// No description provided for @mineLogoutSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已退出登录'**
  String get mineLogoutSuccess;

  /// No description provided for @mineMemberNoPrefix.
  ///
  /// In zh, this message translates to:
  /// **'编号：{memberNo}'**
  String mineMemberNoPrefix(String memberNo);

  /// No description provided for @loginTitle.
  ///
  /// In zh, this message translates to:
  /// **'会员登录'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'请选择登录方式，登录后可管理个人资料与安全设置'**
  String get loginSubtitle;

  /// No description provided for @loginReauthBannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'需重新验证身份'**
  String get loginReauthBannerTitle;

  /// No description provided for @loginReauthBannerBody.
  ///
  /// In zh, this message translates to:
  /// **'为保障账号安全，请重新完成一次登录后自动返回原操作页面。'**
  String get loginReauthBannerBody;

  /// No description provided for @loginSessionExpiredNotice.
  ///
  /// In zh, this message translates to:
  /// **'登录状态已失效，请重新登录。'**
  String get loginSessionExpiredNotice;

  /// No description provided for @loginAccountDisabledNotice.
  ///
  /// In zh, this message translates to:
  /// **'当前会员账号已停用，请联系客服处理。'**
  String get loginAccountDisabledNotice;

  /// No description provided for @loginAgreementPrefix.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意'**
  String get loginAgreementPrefix;

  /// No description provided for @loginAgreementAnd.
  ///
  /// In zh, this message translates to:
  /// **'与'**
  String get loginAgreementAnd;

  /// No description provided for @loginAgreementRequiredToast.
  ///
  /// In zh, this message translates to:
  /// **'请先阅读并勾选《用户服务协议》与《隐私保护政策》'**
  String get loginAgreementRequiredToast;

  /// No description provided for @loginPhoneLabel.
  ///
  /// In zh, this message translates to:
  /// **'手机号'**
  String get loginPhoneLabel;

  /// No description provided for @loginPhoneHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机号'**
  String get loginPhoneHint;

  /// No description provided for @loginPhoneInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入正确的手机号'**
  String get loginPhoneInvalid;

  /// No description provided for @loginSmsCodeLabel.
  ///
  /// In zh, this message translates to:
  /// **'短信验证码'**
  String get loginSmsCodeLabel;

  /// No description provided for @loginSmsCodeHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入验证码'**
  String get loginSmsCodeHint;

  /// No description provided for @loginSmsCodeRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入短信验证码'**
  String get loginSmsCodeRequired;

  /// No description provided for @loginSmsSendButton.
  ///
  /// In zh, this message translates to:
  /// **'获取验证码'**
  String get loginSmsSendButton;

  /// No description provided for @loginSmsCountdown.
  ///
  /// In zh, this message translates to:
  /// **'{seconds}s 后重发'**
  String loginSmsCountdown(int seconds);

  /// No description provided for @loginSmsSendSuccess.
  ///
  /// In zh, this message translates to:
  /// **'验证码已发送，请注意查收'**
  String get loginSmsSendSuccess;

  /// No description provided for @loginSmsSubmitButton.
  ///
  /// In zh, this message translates to:
  /// **'短信登录'**
  String get loginSmsSubmitButton;

  /// No description provided for @loginThirdPartySection.
  ///
  /// In zh, this message translates to:
  /// **'其他登录方式'**
  String get loginThirdPartySection;

  /// No description provided for @loginWechatButton.
  ///
  /// In zh, this message translates to:
  /// **'微信一键登录'**
  String get loginWechatButton;

  /// No description provided for @loginAppleButton.
  ///
  /// In zh, this message translates to:
  /// **'通过 Apple 登录'**
  String get loginAppleButton;

  /// No description provided for @loginMockSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'演示模拟登录'**
  String get loginMockSectionTitle;

  /// No description provided for @loginMockSectionHint.
  ///
  /// In zh, this message translates to:
  /// **'当前环境已开启服务端受控模拟登录，仅供联调与体验使用。'**
  String get loginMockSectionHint;

  /// No description provided for @loginMockPhoneLabel.
  ///
  /// In zh, this message translates to:
  /// **'模拟手机号（可选）'**
  String get loginMockPhoneLabel;

  /// No description provided for @loginMockNicknameLabel.
  ///
  /// In zh, this message translates to:
  /// **'模拟昵称（可选）'**
  String get loginMockNicknameLabel;

  /// No description provided for @loginMockSubmitButton.
  ///
  /// In zh, this message translates to:
  /// **'一键模拟登录'**
  String get loginMockSubmitButton;

  /// No description provided for @loginSuccessToast.
  ///
  /// In zh, this message translates to:
  /// **'登录成功'**
  String get loginSuccessToast;

  /// No description provided for @loginNoMethodHint.
  ///
  /// In zh, this message translates to:
  /// **'当前门店暂未开放可用的登录方式，请联系管理员。'**
  String get loginNoMethodHint;

  /// No description provided for @platformWechatMissingConfig.
  ///
  /// In zh, this message translates to:
  /// **'微信登录暂未配置开放平台参数'**
  String get platformWechatMissingConfig;

  /// No description provided for @platformWechatNotInstalled.
  ///
  /// In zh, this message translates to:
  /// **'未检测到微信客户端，请先安装微信'**
  String get platformWechatNotInstalled;

  /// No description provided for @platformWechatCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消微信授权'**
  String get platformWechatCancelled;

  /// No description provided for @platformAppleCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消 Apple 登录'**
  String get platformAppleCancelled;

  /// No description provided for @platformAppleUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前设备不支持 Apple 登录'**
  String get platformAppleUnsupported;

  /// No description provided for @platformGenericFailed.
  ///
  /// In zh, this message translates to:
  /// **'第三方授权失败，请稍后重试'**
  String get platformGenericFailed;

  /// No description provided for @profileTitle.
  ///
  /// In zh, this message translates to:
  /// **'个人资料'**
  String get profileTitle;

  /// No description provided for @profileAvatarChange.
  ///
  /// In zh, this message translates to:
  /// **'更换头像'**
  String get profileAvatarChange;

  /// No description provided for @profileAvatarFromGallery.
  ///
  /// In zh, this message translates to:
  /// **'从相册选择'**
  String get profileAvatarFromGallery;

  /// No description provided for @profileAvatarFromCamera.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get profileAvatarFromCamera;

  /// No description provided for @profileAvatarTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'图片大小不能超过 2MB，请重新选择'**
  String get profileAvatarTooLarge;

  /// No description provided for @profileAvatarUploadSuccess.
  ///
  /// In zh, this message translates to:
  /// **'头像已更新'**
  String get profileAvatarUploadSuccess;

  /// No description provided for @profileNicknameLabel.
  ///
  /// In zh, this message translates to:
  /// **'昵称'**
  String get profileNicknameLabel;

  /// No description provided for @profileNicknameHint.
  ///
  /// In zh, this message translates to:
  /// **'1~64 个字符'**
  String get profileNicknameHint;

  /// No description provided for @profileNicknameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'昵称长度须在 1 到 64 个字符之间'**
  String get profileNicknameInvalid;

  /// No description provided for @profileGenderLabel.
  ///
  /// In zh, this message translates to:
  /// **'性别'**
  String get profileGenderLabel;

  /// No description provided for @profileGenderMale.
  ///
  /// In zh, this message translates to:
  /// **'男'**
  String get profileGenderMale;

  /// No description provided for @profileGenderFemale.
  ///
  /// In zh, this message translates to:
  /// **'女'**
  String get profileGenderFemale;

  /// No description provided for @profileGenderUnknown.
  ///
  /// In zh, this message translates to:
  /// **'保密'**
  String get profileGenderUnknown;

  /// No description provided for @profilePhoneLabel.
  ///
  /// In zh, this message translates to:
  /// **'手机号'**
  String get profilePhoneLabel;

  /// No description provided for @profilePhoneUnbound.
  ///
  /// In zh, this message translates to:
  /// **'未绑定'**
  String get profilePhoneUnbound;

  /// No description provided for @profileMemberNoLabel.
  ///
  /// In zh, this message translates to:
  /// **'会员编号'**
  String get profileMemberNoLabel;

  /// No description provided for @profileRegisterChannelLabel.
  ///
  /// In zh, this message translates to:
  /// **'注册渠道'**
  String get profileRegisterChannelLabel;

  /// No description provided for @profileChannelSms.
  ///
  /// In zh, this message translates to:
  /// **'短信验证码'**
  String get profileChannelSms;

  /// No description provided for @profileChannelWechatMp.
  ///
  /// In zh, this message translates to:
  /// **'微信小程序'**
  String get profileChannelWechatMp;

  /// No description provided for @profileChannelWechatApp.
  ///
  /// In zh, this message translates to:
  /// **'微信 App'**
  String get profileChannelWechatApp;

  /// No description provided for @profileChannelApple.
  ///
  /// In zh, this message translates to:
  /// **'Sign in with Apple'**
  String get profileChannelApple;

  /// No description provided for @profileChannelMock.
  ///
  /// In zh, this message translates to:
  /// **'演示模拟'**
  String get profileChannelMock;

  /// No description provided for @profileCreateTimeLabel.
  ///
  /// In zh, this message translates to:
  /// **'注册时间'**
  String get profileCreateTimeLabel;

  /// No description provided for @profileSaveButton.
  ///
  /// In zh, this message translates to:
  /// **'保存修改'**
  String get profileSaveButton;

  /// No description provided for @profileSaveSuccess.
  ///
  /// In zh, this message translates to:
  /// **'资料已保存'**
  String get profileSaveSuccess;

  /// No description provided for @profileLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'资料加载失败，请重试'**
  String get profileLoadFailed;

  /// No description provided for @mineItemSecurity.
  ///
  /// In zh, this message translates to:
  /// **'账号与安全'**
  String get mineItemSecurity;

  /// No description provided for @mineItemSecurityDesc.
  ///
  /// In zh, this message translates to:
  /// **'手机号、第三方绑定、应用锁与注销'**
  String get mineItemSecurityDesc;

  /// No description provided for @securityTitle.
  ///
  /// In zh, this message translates to:
  /// **'账号与安全'**
  String get securityTitle;

  /// No description provided for @securitySectionPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机号绑定'**
  String get securitySectionPhone;

  /// No description provided for @securityPhoneBoundLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前手机号'**
  String get securityPhoneBoundLabel;

  /// No description provided for @securityPhoneBindAction.
  ///
  /// In zh, this message translates to:
  /// **'绑定手机号'**
  String get securityPhoneBindAction;

  /// No description provided for @securityPhoneChangeAction.
  ///
  /// In zh, this message translates to:
  /// **'更换手机号'**
  String get securityPhoneChangeAction;

  /// No description provided for @securityBindPhoneSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'绑定 / 更换手机号'**
  String get securityBindPhoneSheetTitle;

  /// No description provided for @securityBindPhoneSubmit.
  ///
  /// In zh, this message translates to:
  /// **'确认绑定'**
  String get securityBindPhoneSubmit;

  /// No description provided for @securityBindPhoneSuccess.
  ///
  /// In zh, this message translates to:
  /// **'手机号已更新'**
  String get securityBindPhoneSuccess;

  /// No description provided for @securityPhoneConflictError.
  ///
  /// In zh, this message translates to:
  /// **'该手机号已被同门店其他账号绑定，不支持自动合并'**
  String get securityPhoneConflictError;

  /// No description provided for @securitySectionIdentities.
  ///
  /// In zh, this message translates to:
  /// **'第三方登录方式'**
  String get securitySectionIdentities;

  /// No description provided for @securityIdentityWechatMp.
  ///
  /// In zh, this message translates to:
  /// **'微信小程序'**
  String get securityIdentityWechatMp;

  /// No description provided for @securityIdentityWechatApp.
  ///
  /// In zh, this message translates to:
  /// **'微信 App'**
  String get securityIdentityWechatApp;

  /// No description provided for @securityIdentityApple.
  ///
  /// In zh, this message translates to:
  /// **'Sign in with Apple'**
  String get securityIdentityApple;

  /// No description provided for @securityIdentityBound.
  ///
  /// In zh, this message translates to:
  /// **'已绑定'**
  String get securityIdentityBound;

  /// No description provided for @securityIdentityUnbound.
  ///
  /// In zh, this message translates to:
  /// **'未绑定'**
  String get securityIdentityUnbound;

  /// No description provided for @securityIdentityBindAction.
  ///
  /// In zh, this message translates to:
  /// **'去绑定'**
  String get securityIdentityBindAction;

  /// No description provided for @securityIdentityUnbindAction.
  ///
  /// In zh, this message translates to:
  /// **'解绑'**
  String get securityIdentityUnbindAction;

  /// No description provided for @securityIdentityUnbindConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认解除绑定'**
  String get securityIdentityUnbindConfirmTitle;

  /// No description provided for @securityIdentityUnbindConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'解绑“{channel}”后，您将无法继续通过该方式登录当前账号，是否继续？'**
  String securityIdentityUnbindConfirmBody(String channel);

  /// No description provided for @securityIdentityLastCredentialHint.
  ///
  /// In zh, this message translates to:
  /// **'至少保留一种可用登录方式'**
  String get securityIdentityLastCredentialHint;

  /// No description provided for @securityIdentityBindSuccess.
  ///
  /// In zh, this message translates to:
  /// **'第三方账号已绑定'**
  String get securityIdentityBindSuccess;

  /// No description provided for @securityIdentityUnbindSuccess.
  ///
  /// In zh, this message translates to:
  /// **'第三方账号已解绑'**
  String get securityIdentityUnbindSuccess;

  /// No description provided for @securityIdentityConflictError.
  ///
  /// In zh, this message translates to:
  /// **'该第三方身份已被同门店其他账号绑定，不支持自动合并'**
  String get securityIdentityConflictError;

  /// No description provided for @securityIdentityLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载第三方绑定列表失败，请重试'**
  String get securityIdentityLoadFailed;

  /// No description provided for @securityIdentityEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'当前门店暂未开启第三方登录绑定'**
  String get securityIdentityEmptyHint;

  /// No description provided for @securitySectionAppLock.
  ///
  /// In zh, this message translates to:
  /// **'安全锁'**
  String get securitySectionAppLock;

  /// No description provided for @securityAppLockTitle.
  ///
  /// In zh, this message translates to:
  /// **'生物识别应用锁'**
  String get securityAppLockTitle;

  /// No description provided for @securityAppLockDesc.
  ///
  /// In zh, this message translates to:
  /// **'冷启动或后台满 30 秒后需验证生物识别或锁屏密码'**
  String get securityAppLockDesc;

  /// No description provided for @securityAppLockEnableReason.
  ///
  /// In zh, this message translates to:
  /// **'请验证身份以开启应用锁'**
  String get securityAppLockEnableReason;

  /// No description provided for @securityAppLockDisableReason.
  ///
  /// In zh, this message translates to:
  /// **'请验证身份以关闭应用锁'**
  String get securityAppLockDisableReason;

  /// No description provided for @securityAppLockUnlockReason.
  ///
  /// In zh, this message translates to:
  /// **'请验证身份以解锁应用'**
  String get securityAppLockUnlockReason;

  /// No description provided for @securityAppLockUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前设备不支持生物识别或锁屏密码验证'**
  String get securityAppLockUnsupported;

  /// No description provided for @securityAppLockNotEnrolled.
  ///
  /// In zh, this message translates to:
  /// **'请先在系统设置中录入指纹、面容或锁屏密码'**
  String get securityAppLockNotEnrolled;

  /// No description provided for @securityAppLockCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消身份验证'**
  String get securityAppLockCancelled;

  /// No description provided for @securityAppLockFailed.
  ///
  /// In zh, this message translates to:
  /// **'身份验证未通过，请重试'**
  String get securityAppLockFailed;

  /// No description provided for @securityAppLockEnabledToast.
  ///
  /// In zh, this message translates to:
  /// **'已开启应用锁'**
  String get securityAppLockEnabledToast;

  /// No description provided for @securityAppLockDisabledToast.
  ///
  /// In zh, this message translates to:
  /// **'已关闭应用锁'**
  String get securityAppLockDisabledToast;

  /// No description provided for @securitySectionDanger.
  ///
  /// In zh, this message translates to:
  /// **'危险操作'**
  String get securitySectionDanger;

  /// No description provided for @securityDeleteAccountTitle.
  ///
  /// In zh, this message translates to:
  /// **'注销账号'**
  String get securityDeleteAccountTitle;

  /// No description provided for @securityDeleteAccountDesc.
  ///
  /// In zh, this message translates to:
  /// **'不可逆操作，立即匿名化档案并释放绑定信息'**
  String get securityDeleteAccountDesc;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In zh, this message translates to:
  /// **'注销账号'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountRiskTitle.
  ///
  /// In zh, this message translates to:
  /// **'注销前请知悉（不可逆）'**
  String get deleteAccountRiskTitle;

  /// No description provided for @deleteAccountRiskAnonymize.
  ///
  /// In zh, this message translates to:
  /// **'会员个人档案将被立即匿名化处理且无法恢复。'**
  String get deleteAccountRiskAnonymize;

  /// No description provided for @deleteAccountRiskRelease.
  ///
  /// In zh, this message translates to:
  /// **'已绑定的手机号与第三方登录身份将被释放。'**
  String get deleteAccountRiskRelease;

  /// No description provided for @deleteAccountRiskLogout.
  ///
  /// In zh, this message translates to:
  /// **'全部设备会话将立即强制下线。'**
  String get deleteAccountRiskLogout;

  /// No description provided for @deleteAccountRiskNewAccount.
  ///
  /// In zh, this message translates to:
  /// **'未来若使用相同方式重新登录，将被视为全新账号。'**
  String get deleteAccountRiskNewAccount;

  /// No description provided for @deleteAccountPhoneTrackTitle.
  ///
  /// In zh, this message translates to:
  /// **'短信验证码核验'**
  String get deleteAccountPhoneTrackTitle;

  /// No description provided for @deleteAccountPhoneTrackBody.
  ///
  /// In zh, this message translates to:
  /// **'验证码将发送至当前已绑定手机号（{phone}）。'**
  String deleteAccountPhoneTrackBody(String phone);

  /// No description provided for @deleteAccountThirdPartyTrackTitle.
  ///
  /// In zh, this message translates to:
  /// **'纯第三方账号核验'**
  String get deleteAccountThirdPartyTrackTitle;

  /// No description provided for @deleteAccountThirdPartyTrackBody.
  ///
  /// In zh, this message translates to:
  /// **'当前账号未绑定手机号。勾选下方确认后提交，若超出近期登录复验窗口将引导您重新验证身份。'**
  String get deleteAccountThirdPartyTrackBody;

  /// No description provided for @deleteAccountConfirmCheckbox.
  ///
  /// In zh, this message translates to:
  /// **'我已了解上述不可逆后果，确认立即注销账号'**
  String get deleteAccountConfirmCheckbox;

  /// No description provided for @deleteAccountSubmitButton.
  ///
  /// In zh, this message translates to:
  /// **'确认注销账号'**
  String get deleteAccountSubmitButton;

  /// No description provided for @deleteAccountBlockedTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前暂无法注销'**
  String get deleteAccountBlockedTitle;

  /// No description provided for @deleteAccountReauthTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要重新验证身份'**
  String get deleteAccountReauthTitle;

  /// No description provided for @deleteAccountReauthBody.
  ///
  /// In zh, this message translates to:
  /// **'为保障账号安全，纯第三方账号注销需在近期完成一次重新登录验证。是否立即前往重新验证？'**
  String get deleteAccountReauthBody;

  /// No description provided for @deleteAccountReauthButton.
  ///
  /// In zh, this message translates to:
  /// **'重新验证身份'**
  String get deleteAccountReauthButton;

  /// No description provided for @deleteAccountSuccessToast.
  ///
  /// In zh, this message translates to:
  /// **'账号已注销，已返回游客首页'**
  String get deleteAccountSuccessToast;

  /// No description provided for @biometricOverlayTitle.
  ///
  /// In zh, this message translates to:
  /// **'应用已锁定'**
  String get biometricOverlayTitle;

  /// No description provided for @biometricOverlayBody.
  ///
  /// In zh, this message translates to:
  /// **'为保护您的会员隐私，请验证生物识别或系统锁屏密码继续使用。'**
  String get biometricOverlayBody;

  /// No description provided for @biometricOverlayUnlockButton.
  ///
  /// In zh, this message translates to:
  /// **'立即解锁'**
  String get biometricOverlayUnlockButton;

  /// No description provided for @biometricOverlayEscapeButton.
  ///
  /// In zh, this message translates to:
  /// **'退出登录并关闭应用锁'**
  String get biometricOverlayEscapeButton;

  /// No description provided for @biometricEscapeConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'退出登录并关闭应用锁'**
  String get biometricEscapeConfirmTitle;

  /// No description provided for @biometricEscapeConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'退出后将清空本地会话并关闭生物识别应用锁，返回游客模式。是否继续？'**
  String get biometricEscapeConfirmBody;

  /// No description provided for @homeScannerTooltip.
  ///
  /// In zh, this message translates to:
  /// **'扫一扫'**
  String get homeScannerTooltip;

  /// No description provided for @mineItemScanner.
  ///
  /// In zh, this message translates to:
  /// **'扫一扫'**
  String get mineItemScanner;

  /// No description provided for @mineItemScannerDesc.
  ///
  /// In zh, this message translates to:
  /// **'扫描门店、商品或应用链接二维码'**
  String get mineItemScannerDesc;

  /// No description provided for @mineItemSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get mineItemSettings;

  /// No description provided for @mineItemSettingsDesc.
  ///
  /// In zh, this message translates to:
  /// **'外观、语言、缓存清理与检查更新'**
  String get mineItemSettingsDesc;

  /// No description provided for @mineItemAbout.
  ///
  /// In zh, this message translates to:
  /// **'关于我们'**
  String get mineItemAbout;

  /// No description provided for @mineItemAboutDesc.
  ///
  /// In zh, this message translates to:
  /// **'版本信息与工信部双备案公示'**
  String get mineItemAboutDesc;

  /// No description provided for @mineUpdateBadgeLabel.
  ///
  /// In zh, this message translates to:
  /// **'新版本'**
  String get mineUpdateBadgeLabel;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsSectionCache.
  ///
  /// In zh, this message translates to:
  /// **'存储与缓存'**
  String get settingsSectionCache;

  /// No description provided for @settingsCacheSizeLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前缓存大小'**
  String get settingsCacheSizeLabel;

  /// No description provided for @settingsCacheCalculating.
  ///
  /// In zh, this message translates to:
  /// **'正在统计…'**
  String get settingsCacheCalculating;

  /// No description provided for @settingsCacheClearButton.
  ///
  /// In zh, this message translates to:
  /// **'清理缓存'**
  String get settingsCacheClearButton;

  /// No description provided for @settingsCacheClearSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已清理图片与临时缓存'**
  String get settingsCacheClearSuccess;

  /// No description provided for @settingsCacheSafeHint.
  ///
  /// In zh, this message translates to:
  /// **'仅清理图片磁盘/内存缓存与临时目录，绝不触碰登录令牌、隐私同意、门店、外观语言偏好与生物识别应用锁。'**
  String get settingsCacheSafeHint;

  /// No description provided for @settingsSectionUpdate.
  ///
  /// In zh, this message translates to:
  /// **'版本与更新'**
  String get settingsSectionUpdate;

  /// No description provided for @settingsCheckUpdateTitle.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get settingsCheckUpdateTitle;

  /// No description provided for @settingsCheckUpdateChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查…'**
  String get settingsCheckUpdateChecking;

  /// No description provided for @settingsCheckUpdateHasNew.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 {version}'**
  String settingsCheckUpdateHasNew(String version);

  /// No description provided for @settingsCheckUpdateUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'当前已是最新版本'**
  String get settingsCheckUpdateUpToDate;

  /// No description provided for @settingsCheckUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败，请稍后重试'**
  String get settingsCheckUpdateFailed;

  /// No description provided for @settingsSectionPermissions.
  ///
  /// In zh, this message translates to:
  /// **'权限用途说明'**
  String get settingsSectionPermissions;

  /// No description provided for @settingsPermCameraTitle.
  ///
  /// In zh, this message translates to:
  /// **'相机权限'**
  String get settingsPermCameraTitle;

  /// No description provided for @settingsPermCameraDesc.
  ///
  /// In zh, this message translates to:
  /// **'仅在您主动开启扫一扫识别二维码时申请使用'**
  String get settingsPermCameraDesc;

  /// No description provided for @settingsPermBiometricTitle.
  ///
  /// In zh, this message translates to:
  /// **'生物识别与锁屏凭据'**
  String get settingsPermBiometricTitle;

  /// No description provided for @settingsPermBiometricDesc.
  ///
  /// In zh, this message translates to:
  /// **'仅在本地安全域核验应用锁，不上传任何生物特征数据'**
  String get settingsPermBiometricDesc;

  /// No description provided for @settingsPermPhotosTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统相册选择器'**
  String get settingsPermPhotosTitle;

  /// No description provided for @settingsPermPhotosDesc.
  ///
  /// In zh, this message translates to:
  /// **'更换头像走系统单选器，不申请宽泛相册读取权限'**
  String get settingsPermPhotosDesc;

  /// No description provided for @updateForceTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现必须更新的新版本'**
  String get updateForceTitle;

  /// No description provided for @updateOptionalTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get updateOptionalTitle;

  /// No description provided for @updateVersionBadge.
  ///
  /// In zh, this message translates to:
  /// **'版本 {version}'**
  String updateVersionBadge(String version);

  /// No description provided for @updateDefaultMessage.
  ///
  /// In zh, this message translates to:
  /// **'为获得更稳定的体验与安全保障，建议立即升级至最新版本。'**
  String get updateDefaultMessage;

  /// No description provided for @updateForceAction.
  ///
  /// In zh, this message translates to:
  /// **'立即前往更新'**
  String get updateForceAction;

  /// No description provided for @updateOptionalAction.
  ///
  /// In zh, this message translates to:
  /// **'前往更新'**
  String get updateOptionalAction;

  /// No description provided for @updateLaterAction.
  ///
  /// In zh, this message translates to:
  /// **'稍后再说'**
  String get updateLaterAction;

  /// No description provided for @updateOpenUrlFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开外部更新链接，请稍后重试'**
  String get updateOpenUrlFailed;

  /// No description provided for @scannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'扫一扫'**
  String get scannerTitle;

  /// No description provided for @scannerScanHint.
  ///
  /// In zh, this message translates to:
  /// **'请将门店码、商品码或应用链接二维码放入框内'**
  String get scannerScanHint;

  /// No description provided for @scannerRationaleTitle.
  ///
  /// In zh, this message translates to:
  /// **'相机权限使用说明'**
  String get scannerRationaleTitle;

  /// No description provided for @scannerRationaleBody.
  ///
  /// In zh, this message translates to:
  /// **'扫一扫需要访问您的相机，仅用于识别门店二维码、商品码及本应用专属链接，不会留存或上传拍摄画面。'**
  String get scannerRationaleBody;

  /// No description provided for @scannerRequestPermissionButton.
  ///
  /// In zh, this message translates to:
  /// **'授权并开启扫码'**
  String get scannerRequestPermissionButton;

  /// No description provided for @scannerPermanentDeniedTitle.
  ///
  /// In zh, this message translates to:
  /// **'相机权限已被关闭'**
  String get scannerPermanentDeniedTitle;

  /// No description provided for @scannerPermanentDeniedBody.
  ///
  /// In zh, this message translates to:
  /// **'您已永久拒绝相机权限，请在系统设置中重新开启后再使用扫一扫功能。'**
  String get scannerPermanentDeniedBody;

  /// No description provided for @scannerOpenSettingsButton.
  ///
  /// In zh, this message translates to:
  /// **'前往系统设置'**
  String get scannerOpenSettingsButton;

  /// No description provided for @scannerUnrecognizedCode.
  ///
  /// In zh, this message translates to:
  /// **'未识别的应用二维码，仅支持门店或商品码'**
  String get scannerUnrecognizedCode;

  /// No description provided for @scannerStandaloneRejected.
  ///
  /// In zh, this message translates to:
  /// **'当前为独立品牌应用，不支持切换门店'**
  String get scannerStandaloneRejected;

  /// No description provided for @scannerMallUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前门店未开通商城服务'**
  String get scannerMallUnavailable;

  /// No description provided for @scannerSwitchConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'切换门店确认'**
  String get scannerSwitchConfirmTitle;

  /// No description provided for @scannerSwitchConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'检测到其他门店二维码（编号 {tenantId}）。您当前已登录，切换门店将注销旧会话并清空本地缓存，是否继续？'**
  String scannerSwitchConfirmBody(String tenantId);

  /// No description provided for @scannerSwitchSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已切换至目标门店'**
  String get scannerSwitchSuccess;

  /// No description provided for @aboutTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于我们'**
  String get aboutTitle;

  /// No description provided for @aboutVersionText.
  ///
  /// In zh, this message translates to:
  /// **'v{version} ({buildNumber})'**
  String aboutVersionText(String version, String buildNumber);

  /// No description provided for @aboutSectionFiling.
  ///
  /// In zh, this message translates to:
  /// **'合规备案公示'**
  String get aboutSectionFiling;

  /// No description provided for @aboutFilingQueryHint.
  ///
  /// In zh, this message translates to:
  /// **'点击前往工信部官方备案查询页'**
  String get aboutFilingQueryHint;

  /// No description provided for @aboutOpenFilingFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开官方备案查询链接'**
  String get aboutOpenFilingFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
