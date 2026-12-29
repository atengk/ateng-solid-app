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

  @override
  String get homeLoginNowAction => 'Sign In / Sign Up';

  @override
  String homeMemberWelcome(String name) {
    return 'Hello, $name';
  }

  @override
  String get homeProfileAction => 'Edit Profile';

  @override
  String get mineTapToLogin => 'Tap to Sign In / Sign Up';

  @override
  String get mineItemProfile => 'Profile';

  @override
  String get mineItemProfileDesc => 'Edit nickname, gender, and avatar';

  @override
  String get mineLogoutButton => 'Sign Out';

  @override
  String get mineLogoutConfirmTitle => 'Sign Out Confirmation';

  @override
  String get mineLogoutConfirmBody =>
      'Signing out will clear your local session token, cart cache, and app lock. Continue?';

  @override
  String get mineLogoutSuccess => 'Signed out';

  @override
  String mineMemberNoPrefix(String memberNo) {
    return 'ID: $memberNo';
  }

  @override
  String get loginTitle => 'Member Sign In';

  @override
  String get loginSubtitle =>
      'Choose a sign-in method to manage your profile and security settings';

  @override
  String get loginReauthBannerTitle => 'Re-authentication Required';

  @override
  String get loginReauthBannerBody =>
      'For account security, please sign in again to return to your previous action.';

  @override
  String get loginSessionExpiredNotice =>
      'Your session has expired. Please sign in again.';

  @override
  String get loginAccountDisabledNotice =>
      'This member account has been disabled. Please contact support.';

  @override
  String get loginAgreementPrefix => 'I have read and agree to';

  @override
  String get loginAgreementAnd => 'and';

  @override
  String get loginAgreementRequiredToast =>
      'Please read and accept the Terms of Service and Privacy Policy first';

  @override
  String get loginPhoneLabel => 'Phone Number';

  @override
  String get loginPhoneHint => 'Enter your phone number';

  @override
  String get loginPhoneInvalid => 'Please enter a valid phone number';

  @override
  String get loginSmsCodeLabel => 'Verification Code';

  @override
  String get loginSmsCodeHint => 'Enter verification code';

  @override
  String get loginSmsCodeRequired => 'Please enter the verification code';

  @override
  String get loginSmsSendButton => 'Send Code';

  @override
  String loginSmsCountdown(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get loginSmsSendSuccess => 'Verification code sent';

  @override
  String get loginSmsSubmitButton => 'Sign In with SMS';

  @override
  String get loginThirdPartySection => 'Other Sign-In Options';

  @override
  String get loginWechatButton => 'Sign In with WeChat';

  @override
  String get loginAppleButton => 'Sign in with Apple';

  @override
  String get loginMockSectionTitle => 'Demo Mock Sign-In';

  @override
  String get loginMockSectionHint =>
      'Server-controlled mock sign-in is enabled in this environment for testing only.';

  @override
  String get loginMockPhoneLabel => 'Mock Phone (Optional)';

  @override
  String get loginMockNicknameLabel => 'Mock Nickname (Optional)';

  @override
  String get loginMockSubmitButton => 'Quick Mock Sign-In';

  @override
  String get loginSuccessToast => 'Signed in successfully';

  @override
  String get loginNoMethodHint =>
      'No sign-in methods are currently enabled for this store.';

  @override
  String get platformWechatMissingConfig =>
      'WeChat Open Platform credentials are not configured';

  @override
  String get platformWechatNotInstalled =>
      'WeChat app is not installed on this device';

  @override
  String get platformWechatCancelled => 'WeChat authorization was cancelled';

  @override
  String get platformAppleCancelled => 'Apple sign-in was cancelled';

  @override
  String get platformAppleUnsupported =>
      'Sign in with Apple is not supported on this device';

  @override
  String get platformGenericFailed =>
      'Third-party authorization failed. Please try again.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileAvatarChange => 'Change Avatar';

  @override
  String get profileAvatarFromGallery => 'Choose from Gallery';

  @override
  String get profileAvatarFromCamera => 'Take Photo';

  @override
  String get profileAvatarTooLarge =>
      'Image size must not exceed 2MB. Please select a smaller image.';

  @override
  String get profileAvatarUploadSuccess => 'Avatar updated';

  @override
  String get profileNicknameLabel => 'Nickname';

  @override
  String get profileNicknameHint => '1 to 64 characters';

  @override
  String get profileNicknameInvalid =>
      'Nickname must be between 1 and 64 characters';

  @override
  String get profileGenderLabel => 'Gender';

  @override
  String get profileGenderMale => 'Male';

  @override
  String get profileGenderFemale => 'Female';

  @override
  String get profileGenderUnknown => 'Unspecified';

  @override
  String get profilePhoneLabel => 'Phone';

  @override
  String get profilePhoneUnbound => 'Not bound';

  @override
  String get profileMemberNoLabel => 'Member No.';

  @override
  String get profileRegisterChannelLabel => 'Channel';

  @override
  String get profileChannelSms => 'SMS';

  @override
  String get profileChannelWechatMp => 'WeChat Mini Program';

  @override
  String get profileChannelWechatApp => 'WeChat App';

  @override
  String get profileChannelApple => 'Sign in with Apple';

  @override
  String get profileChannelMock => 'Demo Mock';

  @override
  String get profileCreateTimeLabel => 'Joined At';

  @override
  String get profileSaveButton => 'Save Changes';

  @override
  String get profileSaveSuccess => 'Profile saved';

  @override
  String get profileLoadFailed => 'Failed to load profile. Please retry.';

  @override
  String get mineItemSecurity => 'Account & Security';

  @override
  String get mineItemSecurityDesc =>
      'Phone, linked accounts, app lock, and deletion';

  @override
  String get securityTitle => 'Account & Security';

  @override
  String get securitySectionPhone => 'Phone Binding';

  @override
  String get securityPhoneBoundLabel => 'Bound Phone';

  @override
  String get securityPhoneBindAction => 'Bind Phone';

  @override
  String get securityPhoneChangeAction => 'Change Phone';

  @override
  String get securityBindPhoneSheetTitle => 'Bind / Change Phone';

  @override
  String get securityBindPhoneSubmit => 'Confirm Binding';

  @override
  String get securityBindPhoneSuccess => 'Phone number updated';

  @override
  String get securityPhoneConflictError =>
      'This phone number is already bound to another account in this store and cannot be merged.';

  @override
  String get securitySectionIdentities => 'Linked Sign-In Methods';

  @override
  String get securityIdentityWechatMp => 'WeChat Mini Program';

  @override
  String get securityIdentityWechatApp => 'WeChat App';

  @override
  String get securityIdentityApple => 'Sign in with Apple';

  @override
  String get securityIdentityBound => 'Linked';

  @override
  String get securityIdentityUnbound => 'Not linked';

  @override
  String get securityIdentityBindAction => 'Link';

  @override
  String get securityIdentityUnbindAction => 'Unlink';

  @override
  String get securityIdentityUnbindConfirmTitle => 'Unlink Sign-In Method';

  @override
  String securityIdentityUnbindConfirmBody(String channel) {
    return 'After unlinking $channel, you will no longer be able to sign in with it. Continue?';
  }

  @override
  String get securityIdentityLastCredentialHint =>
      'Keep at least one available sign-in method';

  @override
  String get securityIdentityBindSuccess => 'Account linked';

  @override
  String get securityIdentityUnbindSuccess => 'Account unlinked';

  @override
  String get securityIdentityConflictError =>
      'This identity is already linked to another account in this store and cannot be merged.';

  @override
  String get securityIdentityLoadFailed =>
      'Failed to load linked identities. Please retry.';

  @override
  String get securityIdentityEmptyHint =>
      'No third-party sign-in methods enabled for this store';

  @override
  String get securitySectionAppLock => 'App Lock';

  @override
  String get securityAppLockTitle => 'Biometric App Lock';

  @override
  String get securityAppLockDesc =>
      'Require biometrics or device passcode on cold start or after 30s in background';

  @override
  String get securityAppLockEnableReason => 'Authenticate to enable app lock';

  @override
  String get securityAppLockDisableReason => 'Authenticate to disable app lock';

  @override
  String get securityAppLockUnlockReason => 'Authenticate to unlock the app';

  @override
  String get securityAppLockUnsupported =>
      'Biometrics or device passcode is not supported on this device';

  @override
  String get securityAppLockNotEnrolled =>
      'Please enroll biometrics or a screen lock passcode in system settings first';

  @override
  String get securityAppLockCancelled => 'Authentication cancelled';

  @override
  String get securityAppLockFailed =>
      'Authentication failed. Please try again.';

  @override
  String get securityAppLockEnabledToast => 'App lock enabled';

  @override
  String get securityAppLockDisabledToast => 'App lock disabled';

  @override
  String get securitySectionDanger => 'Danger Zone';

  @override
  String get securityDeleteAccountTitle => 'Delete Account';

  @override
  String get securityDeleteAccountDesc =>
      'Irreversible action that anonymizes your profile and releases bindings';

  @override
  String get deleteAccountTitle => 'Delete Account';

  @override
  String get deleteAccountRiskTitle =>
      'Please review before proceeding (Irreversible)';

  @override
  String get deleteAccountRiskAnonymize =>
      'Your profile will be anonymized immediately and cannot be recovered.';

  @override
  String get deleteAccountRiskRelease =>
      'Your bound phone number and third-party identities will be released.';

  @override
  String get deleteAccountRiskLogout =>
      'All active device sessions will be terminated immediately.';

  @override
  String get deleteAccountRiskNewAccount =>
      'Signing in again later will create a brand new account.';

  @override
  String get deleteAccountPhoneTrackTitle => 'SMS Verification';

  @override
  String deleteAccountPhoneTrackBody(String phone) {
    return 'A verification code will be sent to your bound phone ($phone).';
  }

  @override
  String get deleteAccountThirdPartyTrackTitle =>
      'Third-Party Account Confirmation';

  @override
  String get deleteAccountThirdPartyTrackBody =>
      'No phone number is bound. Check the box below to submit. If recent sign-in has expired, you will be prompted to re-authenticate.';

  @override
  String get deleteAccountConfirmCheckbox =>
      'I understand the irreversible consequences and confirm immediate account deletion';

  @override
  String get deleteAccountSubmitButton => 'Delete Account Now';

  @override
  String get deleteAccountBlockedTitle => 'Deletion Temporarily Blocked';

  @override
  String get deleteAccountReauthTitle => 'Re-authentication Required';

  @override
  String get deleteAccountReauthBody =>
      'For security, deleting a third-party-only account requires a recent sign-in. Re-authenticate now?';

  @override
  String get deleteAccountReauthButton => 'Re-authenticate';

  @override
  String get deleteAccountSuccessToast =>
      'Account deleted. Returned to guest home.';

  @override
  String get biometricOverlayTitle => 'App Locked';

  @override
  String get biometricOverlayBody =>
      'Authenticate with biometrics or your device passcode to continue.';

  @override
  String get biometricOverlayUnlockButton => 'Unlock Now';

  @override
  String get biometricOverlayEscapeButton => 'Sign Out & Disable App Lock';

  @override
  String get biometricEscapeConfirmTitle => 'Sign Out & Disable App Lock';

  @override
  String get biometricEscapeConfirmBody =>
      'This will clear your local session, disable biometric app lock, and return to guest mode. Continue?';

  @override
  String get homeScannerTooltip => 'Scan';

  @override
  String get mineItemScanner => 'Scan QR';

  @override
  String get mineItemScannerDesc =>
      'Scan store, product, or app deep-link QR codes';

  @override
  String get mineItemSettings => 'Settings';

  @override
  String get mineItemSettingsDesc => 'Appearance, language, cache, and updates';

  @override
  String get mineItemAbout => 'About';

  @override
  String get mineItemAboutDesc => 'Version info and regulatory filings';

  @override
  String get mineUpdateBadgeLabel => 'New';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionCache => 'Storage & Cache';

  @override
  String get settingsCacheSizeLabel => 'Cache Size';

  @override
  String get settingsCacheCalculating => 'Calculating…';

  @override
  String get settingsCacheClearButton => 'Clear Cache';

  @override
  String get settingsCacheClearSuccess => 'Image and temporary cache cleared';

  @override
  String get settingsCacheSafeHint =>
      'Only image disk/memory caches and temp files are cleared. Login tokens, privacy consent, active store, preferences, and app lock remain untouched.';

  @override
  String get settingsSectionUpdate => 'Updates';

  @override
  String get settingsCheckUpdateTitle => 'Check for Updates';

  @override
  String get settingsCheckUpdateChecking => 'Checking…';

  @override
  String settingsCheckUpdateHasNew(String version) {
    return 'New version $version available';
  }

  @override
  String get settingsCheckUpdateUpToDate => 'You are on the latest version';

  @override
  String get settingsCheckUpdateFailed =>
      'Failed to check for updates. Please try again later.';

  @override
  String get settingsSectionPermissions => 'Permission Purposes';

  @override
  String get settingsPermCameraTitle => 'Camera';

  @override
  String get settingsPermCameraDesc =>
      'Requested only when you open the QR scanner';

  @override
  String get settingsPermBiometricTitle => 'Biometrics & Passcode';

  @override
  String get settingsPermBiometricDesc =>
      'Verified strictly on device for app lock; never uploaded';

  @override
  String get settingsPermPhotosTitle => 'System Photo Picker';

  @override
  String get settingsPermPhotosDesc =>
      'Avatar uploads use the system picker without broad library access';

  @override
  String get updateForceTitle => 'Update Required';

  @override
  String get updateOptionalTitle => 'Update Available';

  @override
  String updateVersionBadge(String version) {
    return 'Version $version';
  }

  @override
  String get updateDefaultMessage =>
      'A newer version is available with improved stability and security.';

  @override
  String get updateForceAction => 'Update Now';

  @override
  String get updateOptionalAction => 'Update';

  @override
  String get updateLaterAction => 'Later';

  @override
  String get updateOpenUrlFailed => 'Unable to open the external update link';

  @override
  String get scannerTitle => 'Scan QR Code';

  @override
  String get scannerScanHint =>
      'Align a store, product, or app link QR code inside the frame';

  @override
  String get scannerRationaleTitle => 'Camera Permission Notice';

  @override
  String get scannerRationaleBody =>
      'Camera access is only used to scan store, product, and app deep-link QR codes. No images are stored or uploaded.';

  @override
  String get scannerRequestPermissionButton => 'Allow & Start Scanning';

  @override
  String get scannerPermanentDeniedTitle => 'Camera Access Disabled';

  @override
  String get scannerPermanentDeniedBody =>
      'Camera permission is permanently denied. Please enable it in system settings to use the scanner.';

  @override
  String get scannerOpenSettingsButton => 'Open Settings';

  @override
  String get scannerUnrecognizedCode =>
      'Unrecognized QR code. Only store and product codes are supported.';

  @override
  String get scannerStandaloneRejected =>
      'Store switching is disabled in standalone app mode.';

  @override
  String get scannerMallUnavailable =>
      'Mall service is not enabled for the current store.';

  @override
  String get scannerSwitchConfirmTitle => 'Switch Store Confirmation';

  @override
  String scannerSwitchConfirmBody(String tenantId) {
    return 'Detected another store QR code (ID $tenantId). Switching stores will sign out of your current session and clear local caches. Continue?';
  }

  @override
  String get scannerSwitchSuccess => 'Switched to target store';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersionText(String version, String buildNumber) {
    return 'v$version ($buildNumber)';
  }

  @override
  String get aboutSectionFiling => 'Regulatory Filings';

  @override
  String get aboutFilingQueryHint =>
      'Tap to visit the official MIIT filing portal';

  @override
  String get aboutOpenFilingFailed =>
      'Unable to open the official filing query link';
}
