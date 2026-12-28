/// 网络请求上下文容器与单例 `ApiClient` 提供者（避免 `core` 反向依赖业务模块）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/platform_providers.dart';
import 'api_client.dart';

/// 可变请求头上下文（仅承载当前生效门店 ID 与协商语言，不含敏感令牌）。
final class ApiRequestContext {
  /// 当前生效门店租户 ID（为空时传输层默认回落 `"0"`）。
  String? effectiveTenantId;

  /// 当前生效 `Accept-Language` 请求头（`zh-CN` 或 `en-US`）。
  String acceptLanguage = 'zh-CN';
}

/// 全应用唯一请求上下文提供者。
final apiRequestContextProvider = Provider<ApiRequestContext>(
  (ref) => ApiRequestContext(),
);

/// 全应用唯一 [ApiClient] 提供者（保持单飞互斥锁跨状态变更不重置）。
final apiClientProvider = Provider<ApiClient>((ref) {
  final env = ref.watch(appEnvProvider);
  final platform = ref.watch(targetPlatformProvider);
  final isReleaseMode = ref.watch(isReleaseModeProvider);
  final tokenStorage = ref.watch(secureTokenStorageProvider);
  final packageInfoFacade = ref.watch(packageInfoFacadeProvider);
  final adapter = ref.watch(dioHttpClientAdapterProvider);
  final requestContext = ref.watch(apiRequestContextProvider);

  return ApiClient(
    env: env,
    platform: platform,
    isReleaseMode: isReleaseMode,
    tokenStorage: tokenStorage,
    packageInfoFacade: packageInfoFacade,
    httpClientAdapter: adapter,
    tenantIdProvider: () => requestContext.effectiveTenantId,
    acceptLanguageProvider: () => requestContext.acceptLanguage,
  );
});
