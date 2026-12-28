// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Ateng Solid';

  @override
  String get brandSubtitle => 'Cross-platform native C-end member skeleton';

  @override
  String get shellReadyHint =>
      'Foundation baseline is ready with Light/Dark theme and bilingual support';

  @override
  String get themeLightLabel => 'Light';

  @override
  String get themeDarkLabel => 'Dark';

  @override
  String get themeSystemLabel => 'System';

  @override
  String get languageZhLabel => '简体中文';

  @override
  String get languageEnLabel => 'English';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonBack => 'Back';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonNotConfigured => 'Pending';

  @override
  String get navHome => 'Home';

  @override
  String get navCategory => 'Categories';

  @override
  String get navCart => 'Cart';

  @override
  String get navMine => 'Account';

  @override
  String get privacyGateTitle => 'Privacy & Terms Notice';

  @override
  String privacyGateWelcome(String brandName) {
    return 'Thank you for using $brandName. Before continuing, please review the following agreements and privacy statement:';
  }

  @override
  String get privacyGateSummary =>
      'Before you tap \"Agree & Continue\", we do not read secure storage, do not register third-party SDKs, and do not send any network requests. After consent, information is processed only as minimally required for authentication, store services, and security.';

  @override
  String get privacyGateReadPrompt => 'Please review:';

  @override
  String get privacyGateAgreeButton => 'Agree & Continue';

  @override
  String get privacyGateDisagreeButton => 'Not Now';

  @override
  String get privacyGateRefusedTitle => 'Privacy Policy Not Accepted';

  @override
  String get privacyGateRefusedBody =>
      'Because you have not accepted the privacy policy, the app remains on this offline notice screen. No secure storage was read, no third-party SDK was initialized, and no network request was made. You can still review the legal documents or accept later to continue.';

  @override
  String get privacyGateReagreeButton => 'Review & Agree';

  @override
  String get privacyGateExitButton => 'Exit App';

  @override
  String get legalTermsTitle => 'Terms of Service';

  @override
  String get legalPrivacyTitle => 'Privacy Policy';

  @override
  String get legalSdkListTitle => 'Third-Party SDKs';

  @override
  String get legalOfflineBadge => 'Built-in · Readable Offline';

  @override
  String get legalUpdatedAt => 'Last updated: 2026-12-28';

  @override
  String get legalEntityLabel => 'Operator';

  @override
  String get legalContactLabel => 'Support Email';

  @override
  String get legalIcpLabel => 'ICP Filing';

  @override
  String get legalAppFilingLabel => 'App Filing';

  @override
  String legalSectionPrefix(String index) {
    return 'Section $index';
  }

  @override
  String get bootLoadingText => 'Loading store configuration…';

  @override
  String get bootTenantUnavailableTitle => 'Store Unavailable';

  @override
  String get bootTenantUnavailableBody =>
      'The selected store may be disabled, expired, or not yet open. Please retry or switch to another available store when multi-store mode is enabled.';

  @override
  String get bootServiceUnavailableTitle => 'Service Temporarily Unavailable';

  @override
  String get bootServiceUnavailableBody =>
      'Unable to complete store and client bootstrap. Please check your network connection or try again later.';

  @override
  String get bootConfigMissingTitle => 'Service Endpoint Missing';

  @override
  String get bootConfigMissingBody =>
      'This release build has no API_BASE_URL configured. Please contact the administrator to configure the endpoint and retry.';

  @override
  String get bootReloadButton => 'Reload';

  @override
  String get bootSwitchStoreButton => 'Switch Store';

  @override
  String bootTraceIdLabel(String traceId) {
    return 'Trace ID: $traceId';
  }

  @override
  String get storesTitle => 'Select Store';

  @override
  String get storesSearchHint => 'Search by store name or code';

  @override
  String get storesEmpty => 'No matching stores found';

  @override
  String get storesCurrentTag => 'Current';

  @override
  String get storesLoadFailed =>
      'Failed to load stores. Please try again later.';

  @override
  String get storesStandaloneBlocked =>
      'Store switching is disabled in standalone app mode.';

  @override
  String get storesSwitchConfirmTitle => 'Switch Store & Sign Out';

  @override
  String storesSwitchConfirmBody(String storeName) {
    return 'You are currently signed in. Switching to \"$storeName\" will end your current session, clear local auth state and cart cache, and reset app lock. Continue?';
  }

  @override
  String storesSwitchSuccess(String storeName) {
    return 'Switched to $storeName';
  }

  @override
  String get storesSwitchFailed =>
      'Failed to switch store. Please try again later.';

  @override
  String homeGuestTitle(String brandName) {
    return 'Welcome to $brandName';
  }

  @override
  String get homeGuestSubtitle =>
      'You are browsing in guest mode. Store bootstrap, offline legal docs, and navigation shell are ready.';

  @override
  String get homeCurrentStoreLabel => 'Current Store';

  @override
  String get homeModeLabel => 'Mode';

  @override
  String get homeModePureMember => 'Pure Member';

  @override
  String get homeModeStandalone => 'Standalone App';

  @override
  String get homeModeAggregated => 'Multi-Store Platform';

  @override
  String get homeSwitchStoreAction => 'Switch Store';

  @override
  String get homeViewPrivacyAction => 'Privacy Policy';

  @override
  String get homeViewTermsAction => 'Terms of Service';

  @override
  String get homeViewSdkListAction => 'Third-Party SDKs';

  @override
  String get homeLoginEntryAction => 'Sign In / Sign Up (Coming Soon)';

  @override
  String get homeQuickLinksTitle => 'Legal & Services';

  @override
  String get homeCapabilitiesTitle => 'Ready Capabilities';

  @override
  String get homeCapPrivacy =>
      'Zero-preemptive privacy cold-start gate & offline legal docs';

  @override
  String get homeCapStorage =>
      'Self-healing secure storage (Android decryption fallback / iOS keychain cleanup)';

  @override
  String get homeCapRouter =>
      'Singleton router host & 4/2 Tab static navigation engine';

  @override
  String get mineTitle => 'Account';

  @override
  String get mineGuestName => 'Guest';

  @override
  String get mineGuestHint =>
      'Sign in to manage profile, security settings, and linked identities';

  @override
  String get mineLoginLaterBadge => 'Auth Pending';

  @override
  String get mineSectionServices => 'Services';

  @override
  String get mineSectionCompliance => 'Compliance & Privacy';

  @override
  String get mineSectionPreferences => 'Appearance & Language';

  @override
  String get mineItemStoreSwitch => 'Switch Store';

  @override
  String get mineItemStoreSwitchDesc =>
      'Browse and switch to another available store';

  @override
  String get mineItemTerms => 'Terms of Service';

  @override
  String get mineItemPrivacy => 'Privacy Policy';

  @override
  String get mineItemSdkList => 'Third-Party SDKs';

  @override
  String get mineItemTheme => 'Theme';

  @override
  String get mineItemLanguage => 'Language';

  @override
  String mineCurrentStorePrefix(String storeName) {
    return 'Store: $storeName';
  }

  @override
  String mineEntityFooter(String entity, String email) {
    return '$entity · Support $email';
  }
}
