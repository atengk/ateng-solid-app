/// 平台能力、配置、存储、网络适配器与跨特征钩子 Riverpod 提供者汇总。
///
/// 全部 I/O 边界均集中于此，离线测试仅需在根 `ProviderScope.overrides` 注入手写 Fake
/// 与纯 Dart [HttpClientAdapter] 桩，即可驱动真实状态机与路由栈。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../config/app_env.dart';
import '../config/brand_config.dart';
import '../hooks/session_hooks.dart';
import 'app_exit_facade.dart';
import 'apple_auth_facade.dart';
import 'biometric_auth_facade.dart';
import 'cache_storage_facade.dart';
import 'external_url_facade.dart';
import 'image_picker_facade.dart';
import 'package_info_facade.dart';
import 'permission_service.dart';
import 'push_bridge.dart';
import 'wechat_auth_facade.dart';
import '../storage/app_preferences.dart';
import '../storage/secure_token_storage.dart';

/// 扫码预览组件构造签名（生产渲染 `MobileScanner`，测试可注入轻量离线桩）。
typedef ScannerCameraBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onDetect,
);

/// 编译期环境配置提供者。
final appEnvProvider = Provider<AppEnv>((ref) => AppEnv.fromEnvironment());

/// 实例品牌配置提供者。
final brandConfigProvider = Provider<BrandConfig>((ref) => BrandConfig.current);

/// 运行平台提供者（测试可覆写验证 Android / iOS 差异行为）。
final targetPlatformProvider = Provider<TargetPlatform>(
  (ref) => defaultTargetPlatform,
);

/// 是否为正式 Release 构建提供者（测试可覆写验证空地址兜底）。
final isReleaseModeProvider = Provider<bool>((ref) => kReleaseMode);

/// 普通偏好底层存储端口提供者。
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => SharedPreferencesStore(),
);

/// 加密安全存储底层端口提供者。
final secureKeyValuePortProvider = Provider<SecureKeyValuePort>(
  (ref) => const FlutterSecureStoragePort(),
);

/// 带品牌命名空间前缀的应用偏好仓储提供者。
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => AppPreferences(
    store: ref.watch(keyValueStoreProvider),
    brand: ref.watch(brandConfigProvider),
  ),
);

/// 具备双端自愈能力的安全令牌存储管理器提供者。
final secureTokenStorageProvider = Provider<SecureTokenStorage>(
  (ref) => SecureTokenStorage(
    secureStore: ref.watch(secureKeyValuePortProvider),
    preferences: ref.watch(appPreferencesProvider),
    brand: ref.watch(brandConfigProvider),
  ),
);

/// 安装包版本信息读取门面提供者。
final packageInfoFacadeProvider = Provider<PackageInfoFacade>(
  (ref) => PluginPackageInfoFacade(),
);

/// 微信开放平台移动应用门面提供者。
final wechatAuthFacadeProvider = Provider<WechatAuthFacade>(
  (ref) => FluwxWechatAuthFacade(),
);

/// Sign in with Apple 原生门面提供者。
final appleAuthFacadeProvider = Provider<AppleAuthFacade>(
  (ref) => const PluginAppleAuthFacade(),
);

/// 头像选图与原生压缩门面提供者。
final imagePickerFacadeProvider = Provider<ImagePickerFacade>(
  (ref) => PluginImagePickerFacade(),
);

/// 本地生物识别与锁屏凭据认证门面提供者。
final biometricAuthFacadeProvider = Provider<BiometricAuthFacade>(
  (ref) => PluginBiometricAuthFacade(),
);

/// 当前时钟函数提供者（便于离线测试精确控制应用锁 30 秒宽限期边界）。
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// 系统外部链接跳转门面提供者。
final externalUrlFacadeProvider = Provider<ExternalUrlFacade>(
  (ref) => const PluginExternalUrlFacade(),
);

/// 缓存统计与安全清理门面提供者。
final cacheStorageFacadeProvider = Provider<CacheStorageFacade>(
  (ref) => const PluginCacheStorageFacade(),
);

/// 统一运行时权限服务提供者。
final permissionServiceProvider = Provider<PermissionService>(
  (ref) => const PluginPermissionService(),
);

/// 扫码实时摄像头预览构造器提供者（bundled 模式 `mobile_scanner`）。
final scannerCameraBuilderProvider = Provider<ScannerCameraBuilder>(
  (ref) =>
      (context, onDetect) => MobileScanner(
        onDetect: (capture) {
          for (final barcode in capture.barcodes) {
            final raw = barcode.rawValue?.trim() ?? '';
            if (raw.isNotEmpty) {
              onDetect(raw);
              break;
            }
          }
        },
      ),
);

/// 应用温和退出门面提供者。
final appExitFacadeProvider = Provider<AppExitFacade>(
  (ref) => const SystemAppExitFacade(),
);

/// 离线消息推送桥接空抽象提供者。
final pushBridgeProvider = Provider<PushBridge>(
  (ref) => const NoopPushBridge(),
);

/// 跨特征无环钩子注册表提供者。
final sessionHooksProvider = Provider<SessionHooksRegistry>(
  (ref) => SessionHooksRegistry(),
);

/// 可选的 `Dio` 底层适配器覆写点（生产为 `null` 使用默认适配器，测试注入离线桩）。
final dioHttpClientAdapterProvider = Provider<HttpClientAdapter?>(
  (ref) => null,
);
