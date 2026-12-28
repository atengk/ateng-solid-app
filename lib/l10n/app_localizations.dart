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
