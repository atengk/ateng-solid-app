/// 核心 HTTP 网络传输客户端（封装 `Dio`、8 项请求头注入与单飞错码分发）。
///
/// 通过可注入 [HttpClientAdapter] 保持全仓唯一确定性离线 I/O 测试接缝；
/// 所有业务接口统一经 [unwrapApiEnvelope] 严格校验 HTTP `200` 且业务码 `200`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_env.dart';
import '../platform/package_info_facade.dart';
import '../storage/secure_token_storage.dart';
import 'api_result.dart';
import 'app_error_codes.dart';

/// 全局 API 错码单飞回调签名。
typedef ApiErrorCallback = Future<void> Function(AppApiException exception);

/// 统一网络客户端。
final class ApiClient {
  /// 构造 [ApiClient] 实例。
  ///
  /// [httpClientAdapter] 仅用于离线单测或集成测试替换底层网络通道。
  ApiClient({
    required AppEnv env,
    required TargetPlatform platform,
    required bool isReleaseMode,
    required this._tokenStorage,
    required this._packageInfoFacade,
    required this._tenantIdProvider,
    required this._acceptLanguageProvider,
    HttpClientAdapter? httpClientAdapter,
    this.onAuthInvalid,
    this.onTenantUnavailable,
    this.onBootFatal,
    this.onMallNotGranted,
    Dio? dio,
  }) : _env = env,
       _platform = platform,
       baseUrl = env.resolveEffectiveApiBaseUrl(
         platform: platform,
         isReleaseMode: isReleaseMode,
       ),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: env.resolveEffectiveApiBaseUrl(
                 platform: platform,
                 isReleaseMode: isReleaseMode,
               ),
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 20),
               sendTimeout: const Duration(seconds: 20),
               responseType: ResponseType.json,
               // 统一交由信封解包器校验 HTTP 200 与业务码 200，避免 401/500 分叉处理。
               validateStatus: (_) => true,
             ),
           ) {
    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _attachStandardHeaders),
    );
  }

  /// 当前生效后端入口基础地址（Release 未注入 `API_BASE_URL` 时为空字符串）。
  final String baseUrl;

  final AppEnv _env;
  final TargetPlatform _platform;
  final SecureTokenStorage _tokenStorage;
  final PackageInfoFacade _packageInfoFacade;
  final String? Function() _tenantIdProvider;
  final String Function() _acceptLanguageProvider;
  final Dio _dio;

  /// `401` / `127002` 单飞清态与回跳回调。
  ApiErrorCallback? onAuthInvalid;

  /// `101005` 门店不可用单飞回调（严禁跳转登录死循环）。
  ApiErrorCallback? onTenantUnavailable;

  /// `127005` / `127006` / `127008` / `127023` 客户端/套餐阻断单飞回调。
  ApiErrorCallback? onBootFatal;

  /// `128001` 商城套餐未开通单飞回调（清购物车钩子并重拉引导配置）。
  ApiErrorCallback? onMallNotGranted;

  Future<void>? _authInvalidInFlight;
  Future<void>? _tenantUnavailableInFlight;
  Future<void>? _bootFatalInFlight;
  Future<void>? _mallNotGrantedInFlight;

  static const String _traceExtraKey = 'solid_trace_id';
  static const String _tenantOverrideExtraKey = 'solid_tenant_override';
  static const String _appIdOverrideExtraKey = 'solid_client_app_id_override';
  static const String _includeAuthExtraKey = 'solid_include_auth';
  static final Random _random = _createRandom();

  static Random _createRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random();
    }
  }

  /// 生成 16 位十六进制短 UUID，用于请求头 `X-Trace-Id` 与兜底诊断展示。
  static String generateTraceId() {
    final buffer = StringBuffer();
    for (var i = 0; i < 8; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// 将后端返回的相对媒体路径拼接为完整可访问地址（绝对地址原样返回）。
  static String resolveMediaUrl(String rawUrl, {required String baseUrl}) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('//')) {
      return 'https:$trimmed';
    }
    final normalizedBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalizedBase.isEmpty) {
      return trimmed;
    }
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$normalizedBase$normalizedPath';
  }

  /// 去除预签名查询参数与片段锚点，生成稳定的图片磁盘缓存键。
  static String stableMediaCacheKey(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final queryIndex = trimmed.indexOf('?');
    final fragmentIndex = trimmed.indexOf('#');
    var cutIndex = trimmed.length;
    if (queryIndex >= 0 && queryIndex < cutIndex) {
      cutIndex = queryIndex;
    }
    if (fragmentIndex >= 0 && fragmentIndex < cutIndex) {
      cutIndex = fragmentIndex;
    }
    return trimmed.substring(0, cutIndex);
  }

  /// 发起 GET 请求并按统一信封解包。
  Future<T> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    required T Function(Object? data) parser,
    String? tenantIdOverride,
    String? clientAppIdOverride,
    bool includeAuthToken = true,
    bool dispatchGlobalHandlers = true,
  }) {
    return _send<T>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      parser: parser,
      tenantIdOverride: tenantIdOverride,
      clientAppIdOverride: clientAppIdOverride,
      includeAuthToken: includeAuthToken,
      dispatchGlobalHandlers: dispatchGlobalHandlers,
    );
  }

  /// 发起 POST 请求并按统一信封解包。
  Future<T> post<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    required T Function(Object? data) parser,
    String? tenantIdOverride,
    String? clientAppIdOverride,
    bool includeAuthToken = true,
    bool dispatchGlobalHandlers = true,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      data: data,
      queryParameters: queryParameters,
      parser: parser,
      tenantIdOverride: tenantIdOverride,
      clientAppIdOverride: clientAppIdOverride,
      includeAuthToken: includeAuthToken,
      dispatchGlobalHandlers: dispatchGlobalHandlers,
    );
  }

  /// 发起 PUT 请求并按统一信封解包。
  Future<T> put<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    required T Function(Object? data) parser,
    String? tenantIdOverride,
    String? clientAppIdOverride,
    bool includeAuthToken = true,
    bool dispatchGlobalHandlers = true,
  }) {
    return _send<T>(
      method: 'PUT',
      path: path,
      data: data,
      queryParameters: queryParameters,
      parser: parser,
      tenantIdOverride: tenantIdOverride,
      clientAppIdOverride: clientAppIdOverride,
      includeAuthToken: includeAuthToken,
      dispatchGlobalHandlers: dispatchGlobalHandlers,
    );
  }

  /// 发起 DELETE 请求并按统一信封解包。
  Future<T> delete<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    required T Function(Object? data) parser,
    String? tenantIdOverride,
    String? clientAppIdOverride,
    bool includeAuthToken = true,
    bool dispatchGlobalHandlers = true,
  }) {
    return _send<T>(
      method: 'DELETE',
      path: path,
      data: data,
      queryParameters: queryParameters,
      parser: parser,
      tenantIdOverride: tenantIdOverride,
      clientAppIdOverride: clientAppIdOverride,
      includeAuthToken: includeAuthToken,
      dispatchGlobalHandlers: dispatchGlobalHandlers,
    );
  }

  /// 发起单文件 Multipart POST 上传请求并按统一信封解包。
  ///
  /// 支持可选上传进度回调 [onSendProgress]、附加表单字段 [extraFields]、
  /// 自定义收/发超时及门店覆盖请求头。
  Future<T> postMultipart<T>(
    String path, {
    required String fieldName,
    required Uint8List bytes,
    required String filename,
    required String contentType,
    required T Function(Object? data) parser,
    Map<String, Object?>? extraFields,
    String? tenantIdOverride,
    ProgressCallback? onSendProgress,
    Duration sendTimeout = const Duration(seconds: 60),
    Duration receiveTimeout = const Duration(seconds: 60),
    bool includeAuthToken = true,
    bool dispatchGlobalHandlers = true,
  }) {
    final formData = FormData.fromMap(<String, dynamic>{
      ...?extraFields,
      fieldName: MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(contentType),
      ),
    });
    return _send<T>(
      method: 'POST',
      path: path,
      data: formData,
      parser: parser,
      tenantIdOverride: tenantIdOverride,
      onSendProgress: onSendProgress,
      sendTimeout: sendTimeout,
      receiveTimeout: receiveTimeout,
      includeAuthToken: includeAuthToken,
      dispatchGlobalHandlers: dispatchGlobalHandlers,
    );
  }

  Future<void> _attachStandardHeaders(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final headers = options.headers;
    final includeAuth = options.extra[_includeAuthExtraKey] as bool? ?? true;

    // 1. 裸 satoken-app 请求头（严禁拼接 Bearer 前缀）。
    if (includeAuth) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers['satoken-app'] = token;
      } else {
        headers.remove('satoken-app');
      }
    } else {
      headers.remove('satoken-app');
    }

    // 2. X-Tenant-Id 缺省回落 "0"。
    final overrideTenant =
        (options.extra[_tenantOverrideExtraKey] as String?)?.trim() ?? '';
    final effectiveTenant = overrideTenant.isNotEmpty
        ? overrideTenant
        : (_tenantIdProvider()?.trim() ?? '');
    headers['X-Tenant-Id'] = effectiveTenant.isEmpty ? '0' : effectiveTenant;

    // 3-4. 仅在 X-Client-App-Id 非空时成对注入 X-Client-App-Id 与 X-Client-Channel。
    final overrideAppId =
        (options.extra[_appIdOverrideExtraKey] as String?)?.trim() ?? '';
    final effectiveAppId = overrideAppId.isNotEmpty
        ? overrideAppId
        : _env.clientAppId.trim();
    if (effectiveAppId.isNotEmpty) {
      headers['X-Client-App-Id'] = effectiveAppId;
      headers['X-Client-Channel'] = _env.clientChannel.trim().isEmpty
          ? AppEnv.defaultClientChannel
          : _env.clientChannel.trim();
    } else {
      headers.remove('X-Client-App-Id');
      headers.remove('X-Client-Channel');
    }

    // 5. X-App-Platform（IOS / ANDROID）。
    headers['X-App-Platform'] = _platform == TargetPlatform.iOS
        ? 'IOS'
        : 'ANDROID';

    // 6. X-App-Version（<version>+<buildNumber>）。
    final packageInfo = await _packageInfoFacade.load();
    headers['X-App-Version'] = packageInfo.headerVersion;

    // 7. X-Trace-Id（短 UUID）。
    final existingTrace = (options.extra[_traceExtraKey] as String?)?.trim();
    final traceId = (existingTrace != null && existingTrace.isNotEmpty)
        ? existingTrace
        : generateTraceId();
    options.extra[_traceExtraKey] = traceId;
    headers['X-Trace-Id'] = traceId;

    // 8. Accept-Language（zh-CN / en-US）。
    final lang = _acceptLanguageProvider().trim();
    headers['Accept-Language'] = lang.isEmpty ? 'zh-CN' : lang;

    handler.next(options);
  }

  Future<T> _send<T>({
    required String method,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    required T Function(Object? data) parser,
    String? tenantIdOverride,
    String? clientAppIdOverride,
    ProgressCallback? onSendProgress,
    Duration? sendTimeout,
    Duration? receiveTimeout,
    bool includeAuthToken = true,
    bool dispatchGlobalHandlers = true,
  }) async {
    final traceId = generateTraceId();
    final cleanQuery = queryParameters == null
        ? null
        : <String, dynamic>{
            for (final entry in queryParameters.entries)
              if (entry.value != null) entry.key: entry.value,
          };

    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: cleanQuery,
        onSendProgress: onSendProgress,
        options: Options(
          method: method,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
          extra: <String, Object?>{
            _traceExtraKey: traceId,
            _includeAuthExtraKey: includeAuthToken,
            if (tenantIdOverride != null && tenantIdOverride.trim().isNotEmpty)
              _tenantOverrideExtraKey: tenantIdOverride.trim(),
            if (clientAppIdOverride != null &&
                clientAppIdOverride.trim().isNotEmpty)
              _appIdOverrideExtraKey: clientAppIdOverride.trim(),
          },
        ),
      );
      return unwrapApiEnvelope<T>(
        statusCode: response.statusCode,
        body: response.data,
        requestTraceId: traceId,
        parser: parser,
      );
    } on AppApiException catch (exception) {
      if (dispatchGlobalHandlers) {
        await _dispatchGlobalError(exception);
      }
      rethrow;
    } on DioException catch (error) {
      final message =
          (error.message != null && error.message!.trim().isNotEmpty)
          ? error.message!.trim()
          : '网络连接失败，请稍后重试';
      throw AppApiException(
        code: -1,
        message: message,
        traceId: traceId,
        httpStatus: error.response?.statusCode,
        isNetworkError: true,
      );
    }
  }

  Future<void> _dispatchGlobalError(AppApiException exception) async {
    final code = exception.code;
    if (AppErrorCodes.isSessionInvalidCode(code)) {
      final callback = onAuthInvalid;
      if (callback == null) {
        return;
      }
      final running = _authInvalidInFlight;
      if (running != null) {
        await running;
        return;
      }
      final future = callback(exception);
      _authInvalidInFlight = future;
      try {
        await future;
      } finally {
        _authInvalidInFlight = null;
      }
      return;
    }

    if (code == AppErrorCodes.tenantUnavailable) {
      final callback = onTenantUnavailable;
      if (callback == null) {
        return;
      }
      final running = _tenantUnavailableInFlight;
      if (running != null) {
        await running;
        return;
      }
      final future = callback(exception);
      _tenantUnavailableInFlight = future;
      try {
        await future;
      } finally {
        _tenantUnavailableInFlight = null;
      }
      return;
    }

    if (AppErrorCodes.bootFatalCodes.contains(code)) {
      final callback = onBootFatal;
      if (callback == null) {
        return;
      }
      final running = _bootFatalInFlight;
      if (running != null) {
        await running;
        return;
      }
      final future = callback(exception);
      _bootFatalInFlight = future;
      try {
        await future;
      } finally {
        _bootFatalInFlight = null;
      }
      return;
    }

    if (code == AppErrorCodes.mallPackageNotGranted) {
      final callback = onMallNotGranted;
      if (callback == null) {
        return;
      }
      final running = _mallNotGrantedInFlight;
      if (running != null) {
        await running;
        return;
      }
      final future = callback(exception);
      _mallNotGrantedInFlight = future;
      try {
        await future;
      } finally {
        _mallNotGrantedInFlight = null;
      }
    }
  }
}
