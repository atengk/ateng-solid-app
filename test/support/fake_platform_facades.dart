/// 离线测试手写原生门面与本地存储 Fake 集合。
///
/// 仅桩化最外层存储、微信、退出、版本与跨特征钩子边界，
/// 驱动真实的 Riverpod 状态机、`ApiClient`、`GoRouter` 与页面组件。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/hooks/mall_slots.dart';
import 'package:ateng_solid_app/core/hooks/session_hooks.dart';
import 'package:ateng_solid_app/core/platform/app_exit_facade.dart';
import 'package:ateng_solid_app/core/platform/apple_auth_facade.dart';
import 'package:ateng_solid_app/core/platform/biometric_auth_facade.dart';
import 'package:ateng_solid_app/core/platform/cache_storage_facade.dart';
import 'package:ateng_solid_app/core/platform/external_url_facade.dart';
import 'package:ateng_solid_app/core/platform/image_picker_facade.dart';
import 'package:ateng_solid_app/core/platform/package_info_facade.dart';
import 'package:ateng_solid_app/core/platform/permission_service.dart';
import 'package:ateng_solid_app/core/platform/platform_exceptions.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/core/platform/wechat_auth_facade.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluwx/fluwx.dart';
import 'package:image_picker/image_picker.dart';

import 'stub_http_client_adapter.dart';

/// 内存普通偏好存储 Fake。
final class FakeKeyValueStore implements KeyValueStore {
  /// 存储内容字典。
  final Map<String, Object?> data = <String, Object?>{};

  @override
  Future<bool?> getBool(String key) async => data[key] as bool?;

  @override
  Future<void> setBool(String key, bool value) async {
    data[key] = value;
  }

  @override
  Future<String?> getString(String key) async => data[key] as String?;

  @override
  Future<void> setString(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }
}

/// 内存加密安全存储 Fake（支持计数与模拟 Android KeyStore 解密异常）。
final class FakeSecureKeyValuePort implements SecureKeyValuePort {
  /// 存储内容字典。
  final Map<String, String> data = <String, String>{};

  /// 读取调用次数。
  int readCount = 0;

  /// 写入调用次数。
  int writeCount = 0;

  /// 删除调用次数。
  int deleteCount = 0;

  /// 设为 `true` 时读取将抛出异常（模拟 Android 解密失败）。
  bool throwOnRead = false;

  @override
  Future<String?> read(String key) async {
    readCount++;
    if (throwOnRead) {
      throw StateError('Simulated Android KeyStore decryption failure');
    }
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    writeCount++;
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    deleteCount++;
    data.remove(key);
  }
}

/// 微信原生门面 Fake。
final class FakeWechatAuthFacade implements WechatAuthFacade {
  /// 构造微信门面 Fake。
  FakeWechatAuthFacade({
    this.throwMissing = false,
    this.authCode = 'wx-auth-code-mock',
    this.authErrorReason,
  });

  /// 注册调用次数。
  int registerCallCount = 0;

  /// 请求授权码调用次数。
  int requestAuthCodeCallCount = 0;

  /// 是否强制模拟缺配置异常。
  bool throwMissing;

  /// 授权成功时返回的临时授权码。
  String authCode;

  /// 非空时在调用 [requestAuthCode] 抛出指定原因异常。
  PlatformUnavailableReason? authErrorReason;

  bool _registered = false;

  @override
  bool get isRegistered => _registered;

  @override
  Fluwx? get sharedClient => null;

  @override
  Future<bool> registerIfConfigured({required AppEnv env}) async {
    registerCallCount++;
    if (throwMissing || !env.hasWechatConfig) {
      throw const PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: PlatformUnavailableReason.missingConfig,
      );
    }
    _registered = true;
    return true;
  }

  @override
  Future<String> requestAuthCode({required AppEnv env}) async {
    requestAuthCodeCallCount++;
    final errorReason = authErrorReason;
    if (errorReason != null) {
      throw PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: errorReason,
      );
    }
    if (throwMissing || !env.hasWechatConfig) {
      throw const PlatformUnavailableException(
        feature: 'wechat_sdk',
        reason: PlatformUnavailableReason.missingConfig,
      );
    }
    _registered = true;
    return authCode;
  }
}

/// Sign in with Apple 门面 Fake。
final class FakeAppleAuthFacade implements AppleAuthFacade {
  /// 构造 Apple 门面 Fake。
  FakeAppleAuthFacade({this.credential, this.errorReason});

  /// 请求凭据调用次数。
  int requestCredentialCallCount = 0;

  /// 预设返回的 Apple 凭据。
  AppleAuthCredential? credential;

  /// 非空时抛出指定不可用原因。
  PlatformUnavailableReason? errorReason;

  @override
  bool isAvailable(TargetPlatform platform) => platform == TargetPlatform.iOS;

  @override
  Future<AppleAuthCredential> requestCredential({
    required TargetPlatform platform,
  }) async {
    requestCredentialCallCount++;
    if (!isAvailable(platform)) {
      throw const PlatformUnavailableException(
        feature: 'apple_auth',
        reason: PlatformUnavailableReason.unsupportedPlatform,
      );
    }
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(feature: 'apple_auth', reason: reason);
    }
    return credential ??
        AppleAuthCredential(
          identityToken: 'apple-id-token-mock',
          authorizationCode: 'apple-auth-code-mock',
          rawNonce: 'raw-nonce-mock',
          nonce: sha256Hex('raw-nonce-mock'),
          nickname: 'Zhang San',
        );
  }
}

/// 选图门面 Fake（覆盖头像单选与售后凭证多选）。
final class FakeImagePickerFacade implements ImagePickerFacade {
  /// 构造选图门面 Fake。
  FakeImagePickerFacade({
    this.nextImage,
    this.nextEvidenceImages = const <PickedImageFile>[],
    this.errorReason,
  });

  /// 单选头像调用次数。
  int pickCallCount = 0;

  /// 最近一次单选头像来源。
  ImageSource? lastSource;

  /// 凭证多选调用次数。
  int pickEvidenceCallCount = 0;

  /// 最近一次凭证选图来源。
  ImageSource? lastEvidenceSource;

  /// 最近一次凭证选图剩余槽位数。
  int? lastRemainingSlots;

  /// 预设返回的头像图片载荷（为 `null` 模拟用户取消）。
  PickedAvatarImage? nextImage;

  /// 预设返回的售后凭证图片列表。
  List<PickedImageFile> nextEvidenceImages;

  /// 非空时抛出指定不可用原因。
  PlatformUnavailableReason? errorReason;

  @override
  Future<PickedAvatarImage?> pickAvatar({required ImageSource source}) async {
    pickCallCount++;
    lastSource = source;
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(
        feature: 'image_picker',
        reason: reason,
      );
    }
    return nextImage;
  }

  @override
  Future<List<PickedImageFile>> pickEvidenceImages({
    required ImageSource source,
    required int remainingSlots,
  }) async {
    pickEvidenceCallCount++;
    lastEvidenceSource = source;
    lastRemainingSlots = remainingSlots;
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(
        feature: 'image_picker',
        reason: reason,
      );
    }
    if (remainingSlots <= 0) {
      return const <PickedImageFile>[];
    }
    return nextEvidenceImages.take(remainingSlots).toList(growable: false);
  }
}

/// 版本读取门面 Fake。
final class FakePackageInfoFacade implements PackageInfoFacade {
  /// 构造版本门面 Fake。
  const FakePackageInfoFacade({this.overrideInfo});

  /// 可选覆写的版本信息（为 `null` 时动态读取 `BrandConfig.current`）。
  final AppPackageInfo? overrideInfo;

  /// 当前生效的版本信息。
  AppPackageInfo get info =>
      overrideInfo ??
      AppPackageInfo(
        appName: BrandConfig.current.appTitle,
        packageName: BrandConfig.current.defaultPackageName,
        version: '1.2.3',
        buildNumber: '45',
      );

  @override
  Future<AppPackageInfo> load() async => info;
}

/// 应用退出门面 Fake。
final class FakeAppExitFacade implements AppExitFacade {
  /// 温和退出调用次数。
  int exitCallCount = 0;

  @override
  bool canExit(TargetPlatform platform) => platform == TargetPlatform.android;

  @override
  Future<void> exitGracefully(TargetPlatform platform) async {
    if (canExit(platform)) {
      exitCallCount++;
    }
  }
}

/// 可观测购物车钩子 Fake。
final class FakeCartLifecycleHooks implements CartLifecycleHooks {
  /// 构造购物车钩子 Fake。
  FakeCartLifecycleHooks({int initialCount = 0})
    : badgeNotifier = ValueNotifier<int>(initialCount);

  /// 角标响应源。
  final ValueNotifier<int> badgeNotifier;

  /// 清理调用次数。
  int clearCallCount = 0;

  /// 刷新调用次数。
  int refreshCallCount = 0;

  @override
  ValueListenable<int> get badgeCount => badgeNotifier;

  @override
  Future<void> clearLocalCart() async {
    clearCallCount++;
    badgeNotifier.value = 0;
  }

  @override
  Future<void> refreshIfAuthenticated() async {
    refreshCallCount++;
  }
}

/// 可观测认证桥接 Fake。
final class FakeAuthSessionBridge implements AuthSessionBridge {
  /// 构造认证桥接 Fake。
  FakeAuthSessionBridge({this.loggedIn = false});

  /// 当前模拟登录状态。
  bool loggedIn;

  /// 主动注销调用次数。
  int logoutCallCount = 0;

  /// 失效处理调用次数。
  int unauthorizedCallCount = 0;

  @override
  bool get isLoggedIn => loggedIn;

  @override
  Future<void> logoutAndClearLocal() async {
    logoutCallCount++;
    loggedIn = false;
  }

  @override
  Future<void> handleUnauthorizedOrDisabled({int? code}) async {
    unauthorizedCallCount++;
    loggedIn = false;
  }
}

/// 可观测应用锁桥接 Fake。
final class FakeAppLockBridge implements AppLockBridge {
  /// 重置调用次数。
  int resetCallCount = 0;

  @override
  Future<void> resetOnLogoutOrStoreSwitch() async {
    resetCallCount++;
  }
}

/// 可控生物识别门面 Fake。
final class FakeBiometricAuthFacade implements BiometricAuthFacade {
  /// 构造生物识别 Fake。
  FakeBiometricAuthFacade({
    this.supported = true,
    this.shouldSucceed = true,
    this.errorReason,
  });

  /// 设备是否支持生物识别或锁屏凭据。
  bool supported;

  /// 核验默认返回值。
  bool shouldSucceed;

  /// 非空时抛出指定不可用原因。
  PlatformUnavailableReason? errorReason;

  /// 核验调用次数。
  int authenticateCallCount = 0;

  /// 最近一次调用的 `biometricOnly` 参数（用于验证回退锁屏密码策略）。
  bool? lastBiometricOnly;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
  }) async {
    authenticateCallCount++;
    lastBiometricOnly = biometricOnly;
    final reason = errorReason;
    if (reason != null) {
      throw PlatformUnavailableException(feature: 'biometric', reason: reason);
    }
    return shouldSucceed;
  }
}

/// 可控测试时钟（用于精确校验 29s/30s 宽限期边界）。
final class FakeClock {
  /// 构造测试时钟。
  FakeClock([DateTime? initial])
    : current = initial ?? DateTime.utc(2026, 12, 28, 12, 0, 0);

  /// 当前模拟时刻。
  DateTime current;

  /// 读取当前时刻。
  DateTime now() => current;

  /// 向前推进指定时长。
  void advance(Duration duration) {
    current = current.add(duration);
  }
}

/// 可控系统外链跳转门面 Fake。
final class FakeExternalUrlFacade implements ExternalUrlFacade {
  /// 构造外链跳转 Fake。
  FakeExternalUrlFacade({this.shouldSucceed = true});

  /// 模拟打开结果。
  bool shouldSucceed;

  /// 已记录的外部链接列表。
  final List<String> openedUrls = <String>[];

  @override
  Future<bool> openExternalUrl(String rawUrl) async {
    openedUrls.add(rawUrl);
    return shouldSucceed;
  }
}

/// 可控缓存统计与安全清理门面 Fake。
final class FakeCacheStorageFacade implements CacheStorageFacade {
  /// 构造缓存门面 Fake。
  FakeCacheStorageFacade({this.cachedBytes = 4096});

  /// 当前模拟缓存字节数。
  int cachedBytes;

  /// 清理调用次数。
  int clearCallCount = 0;

  @override
  Future<int> calculateCacheBytes() async => cachedBytes;

  @override
  Future<void> clearCache() async {
    clearCallCount++;
    cachedBytes = 0;
  }
}

/// 可控运行时权限服务 Fake。
final class FakePermissionService implements PermissionService {
  /// 构造权限服务 Fake。
  FakePermissionService({
    this.cameraStatus = AppPermissionStatus.denied,
    this.requestResult = AppPermissionStatus.granted,
  });

  /// 当前相机权限状态。
  AppPermissionStatus cameraStatus;

  /// 点击申请权限后返回的状态。
  AppPermissionStatus requestResult;

  /// 申请权限调用次数。
  int requestCallCount = 0;

  /// 打开系统设置调用次数。
  int openSettingsCallCount = 0;

  @override
  Future<AppPermissionStatus> checkCameraStatus() async => cameraStatus;

  @override
  Future<AppPermissionStatus> requestCameraPermission() async {
    requestCallCount++;
    cameraStatus = requestResult;
    return cameraStatus;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCallCount++;
    return true;
  }
}

/// 默认测试环境配置。
const AppEnv defaultTestEnv = AppEnv(
  apiBaseUrl: 'https://api.example.com',
  clientAppId: 'app_solid_test',
  clientChannel: 'MOBILE_APP',
  wechatAppId: '',
  wechatUniversalLink: '',
  deepLinkHost: 'example.com',
);

/// 离线测试脚手架聚合句柄。
final class TestAppHarness {
  /// 构造测试脚手架。
  TestAppHarness({
    AppEnv? env,
    BrandConfig? brand,
    TargetPlatform? platform,
    this.isReleaseMode = false,
    FakeKeyValueStore? keyValueStore,
    FakeSecureKeyValuePort? secureStore,
    FakeWechatAuthFacade? wechat,
    FakeAppleAuthFacade? apple,
    FakeImagePickerFacade? imagePicker,
    FakeBiometricAuthFacade? biometric,
    FakeClock? clock,
    FakeExternalUrlFacade? externalUrl,
    FakeCacheStorageFacade? cacheStorage,
    FakePermissionService? permissionService,
    this.scannerCameraBuilder,
    FakePackageInfoFacade? packageInfo,
    FakeAppExitFacade? exitFacade,
    FakeCartLifecycleHooks? cartHooks,
    FakeAuthSessionBridge? authBridge,
    FakeAppLockBridge? appLockBridge,
    this.useRealCartHooks = false,
    this.useRealAuthBridge = false,
    this.useRealAppLockBridge = false,
    StubHttpClientAdapter? httpAdapter,
    MallShellExtension? mallExtension,
    MallUiSlots? mallUiSlots,
    MallNavigationDelegate? mallNavigationDelegate,
  }) : env = env ?? defaultTestEnv,
       brand = brand ?? BrandConfig.current,
       platform = platform ?? TargetPlatform.android,
       keyValueStore = keyValueStore ?? FakeKeyValueStore(),
       secureStore = secureStore ?? FakeSecureKeyValuePort(),
       wechat = wechat ?? FakeWechatAuthFacade(),
       apple = apple ?? FakeAppleAuthFacade(),
       imagePicker = imagePicker ?? FakeImagePickerFacade(),
       biometric = biometric ?? FakeBiometricAuthFacade(),
       clock = clock ?? FakeClock(),
       externalUrl = externalUrl ?? FakeExternalUrlFacade(),
       cacheStorage = cacheStorage ?? FakeCacheStorageFacade(),
       permissionService = permissionService ?? FakePermissionService(),
       packageInfo = packageInfo ?? const FakePackageInfoFacade(),
       exitFacade = exitFacade ?? FakeAppExitFacade(),
       cartHooks = cartHooks ?? FakeCartLifecycleHooks(),
       authBridge = authBridge ?? FakeAuthSessionBridge(),
       appLockBridge = appLockBridge ?? FakeAppLockBridge(),
       httpAdapter =
           httpAdapter ??
           StubHttpClientAdapter(
             (request) => StubHttpResponse.jsonEnvelope(
               data: const <String, Object?>{
                 'tenantEnabled': true,
                 'effectiveTenantId': '10001',
                 'tenantName': '测试旗舰店',
                 'clientMode': 'AGGREGATED',
                 'wechatMpEnabled': false,
                 'wechatAppEnabled': false,
                 'appleLoginEnabled': false,
                 'smsLoginEnabled': true,
                 'mallEnabled': false,
                 'mockLoginEnabled': false,
                 'publicTenantListEnabled': true,
               },
             ),
           ),
       mallExtension = mallExtension ?? MallShellExtension.empty,
       mallUiSlots = mallUiSlots ?? MallUiSlots.empty,
       mallNavigationDelegate =
           mallNavigationDelegate ?? const NoopMallNavigationDelegate();

  /// 编译期环境。
  final AppEnv env;

  /// 品牌配置。
  final BrandConfig brand;

  /// 运行平台。
  final TargetPlatform platform;

  /// 是否模拟正式 Release 构建。
  final bool isReleaseMode;

  /// 普通偏好 Fake。
  final FakeKeyValueStore keyValueStore;

  /// 安全存储 Fake。
  final FakeSecureKeyValuePort secureStore;

  /// 微信门面 Fake。
  final FakeWechatAuthFacade wechat;

  /// Apple 授权门面 Fake。
  final FakeAppleAuthFacade apple;

  /// 头像选图门面 Fake。
  final FakeImagePickerFacade imagePicker;

  /// 生物识别门面 Fake。
  final FakeBiometricAuthFacade biometric;

  /// 可控测试时钟。
  final FakeClock clock;

  /// 系统外链跳转 Fake。
  final FakeExternalUrlFacade externalUrl;

  /// 缓存统计与清理 Fake。
  final FakeCacheStorageFacade cacheStorage;

  /// 权限服务 Fake。
  final FakePermissionService permissionService;

  /// 可选扫码预览组件构造器。
  final ScannerCameraBuilder? scannerCameraBuilder;

  /// 为 `true` 时不注入 [cartHooks]，由真实 `CartNotifier` 接管购物车生命周期钩子。
  final bool useRealCartHooks;

  /// 为 `true` 时不注入 [authBridge]，由真实 `AuthSessionNotifier` 接管会话桥接。
  final bool useRealAuthBridge;

  /// 为 `true` 时不注入 [appLockBridge]，由真实 `AppLockNotifier` 接管应用锁桥接。
  final bool useRealAppLockBridge;

  /// 版本门面 Fake。
  final FakePackageInfoFacade packageInfo;

  /// 退出门面 Fake。
  final FakeAppExitFacade exitFacade;

  /// 购物车钩子 Fake。
  final FakeCartLifecycleHooks cartHooks;

  /// 认证桥接 Fake。
  final FakeAuthSessionBridge authBridge;

  /// 应用锁桥接 Fake。
  final FakeAppLockBridge appLockBridge;

  /// 网络离线桩。
  final StubHttpClientAdapter httpAdapter;

  /// 可选商城路由分支扩展。
  final MallShellExtension mallExtension;

  /// 可选商城 UI 槽位覆写。
  final MallUiSlots mallUiSlots;

  /// 可选商城路由解析委托覆写。
  final MallNavigationDelegate mallNavigationDelegate;

  /// 用完整 Fake 覆写包裹根 [ProviderScope]。
  Widget wrap(
    Widget child, {
    List<Override> extraOverrides = const <Override>[],
  }) {
    final hooks = SessionHooksRegistry(
      cartHooks: useRealCartHooks ? null : cartHooks,
      authBridge: useRealAuthBridge ? null : authBridge,
      appLockBridge: useRealAppLockBridge ? null : appLockBridge,
    );
    return ProviderScope(
      key: ObjectKey(this),
      retry: (count, error) => null,
      overrides: [
        appEnvProvider.overrideWithValue(env),
        brandConfigProvider.overrideWithValue(brand),
        targetPlatformProvider.overrideWithValue(platform),
        isReleaseModeProvider.overrideWithValue(isReleaseMode),
        keyValueStoreProvider.overrideWithValue(keyValueStore),
        secureKeyValuePortProvider.overrideWithValue(secureStore),
        wechatAuthFacadeProvider.overrideWithValue(wechat),
        appleAuthFacadeProvider.overrideWithValue(apple),
        imagePickerFacadeProvider.overrideWithValue(imagePicker),
        biometricAuthFacadeProvider.overrideWithValue(biometric),
        clockProvider.overrideWithValue(clock.now),
        externalUrlFacadeProvider.overrideWithValue(externalUrl),
        cacheStorageFacadeProvider.overrideWithValue(cacheStorage),
        permissionServiceProvider.overrideWithValue(permissionService),
        if (scannerCameraBuilder != null)
          scannerCameraBuilderProvider.overrideWithValue(scannerCameraBuilder!),
        packageInfoFacadeProvider.overrideWithValue(packageInfo),
        appExitFacadeProvider.overrideWithValue(exitFacade),
        sessionHooksProvider.overrideWithValue(hooks),
        dioHttpClientAdapterProvider.overrideWithValue(httpAdapter),
        mallShellExtensionProvider.overrideWithValue(mallExtension),
        mallUiSlotsProvider.overrideWithValue(mallUiSlots),
        mallNavigationDelegateProvider.overrideWithValue(
          mallNavigationDelegate,
        ),
        ...extraOverrides,
      ],
      child: child,
    );
  }
}

/// 在 Flutter `FakeAsync` 测试区安全推进时钟等待依赖 `Dio`（`Timer.run`）的异步动作完成。
Future<T> settleAsyncAction<T>(
  WidgetTester tester,
  Future<T> future, {
  int maxPumps = 200,
}) async {
  var done = false;
  T? value;
  Object? caughtError;
  StackTrace? caughtStack;
  unawaited(
    future.then(
      (result) {
        value = result;
        done = true;
      },
      onError: (Object error, StackTrace stack) {
        caughtError = error;
        caughtStack = stack;
        done = true;
      },
    ),
  );
  for (var i = 0; i < maxPumps && !done; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  if (!done) {
    throw StateError('settleAsyncAction timed out waiting for async action');
  }
  if (caughtError != null) {
    Error.throwWithStackTrace(caughtError!, caughtStack!);
  }
  return value as T;
}

/// 确保可滚动容器内的目标组件可见并垂直居中（兼容向下与向上回滚，避免被顶/底栏遮挡）。
Future<void> scrollToVisible(
  WidgetTester tester,
  Finder finder, {
  double delta = 200,
}) async {
  if (finder.evaluate().isEmpty) {
    final scrollables = find.byType(Scrollable);
    if (scrollables.evaluate().isNotEmpty) {
      try {
        await tester.scrollUntilVisible(
          finder,
          delta,
          scrollable: scrollables.first,
        );
      } on StateError {
        await tester.scrollUntilVisible(
          finder,
          -delta,
          scrollable: scrollables.first,
        );
      }
    }
  }
  await Scrollable.ensureVisible(finder.evaluate().single, alignment: 0.5);
  await tester.pump();
}

/// 滚动至视口居中可见后点击目标组件。
Future<void> tapAfterScroll(
  WidgetTester tester,
  Finder finder, {
  double delta = 200,
}) async {
  await scrollToVisible(tester, finder, delta: delta);
  await tester.tap(finder);
}
