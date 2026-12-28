/// 纯 Dart `Dio` 离线 `HttpClientAdapter` 测试桩（零第三方 mock 依赖）。
///
/// 仅在最外层网络 I/O 边界拦截请求并记录完整请求头、参数与路径，
/// 供核心传输层单测与根容器离线 Widget 测试复用。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 记录后的单条离线请求快照。
final class StubHttpRequest {
  /// 构造请求快照。
  const StubHttpRequest({
    required this.method,
    required this.path,
    required this.uri,
    required this.headers,
    required this.queryParameters,
    required this.data,
  });

  /// HTTP 方法（大写）。
  final String method;

  /// 请求路径。
  final String path;

  /// 完整 URI。
  final Uri uri;

  /// 请求头副本。
  final Map<String, dynamic> headers;

  /// 查询参数副本。
  final Map<String, dynamic> queryParameters;

  /// 请求体数据。
  final Object? data;
}

/// 离线响应构造器。
final class StubHttpResponse {
  /// 构造通用响应。
  const StubHttpResponse({required this.statusCode, required this.body});

  /// HTTP 状态码。
  final int statusCode;

  /// 响应原始文本。
  final String body;

  /// 构造标准统一信封 JSON 响应。
  factory StubHttpResponse.jsonEnvelope({
    int code = 200,
    Object? data,
    String msg = 'ok',
    int httpStatus = 200,
    bool? success,
    String? traceId,
  }) {
    final payload = <String, Object?>{
      'code': code,
      'msg': msg,
      'data': data,
      'timestamp': 1735344000000,
      'success': success ?? (code == 200),
      'traceId': ?traceId,
    };
    return StubHttpResponse(statusCode: httpStatus, body: jsonEncode(payload));
  }
}

/// 离线请求处理回调签名。
typedef StubHttpHandler = FutureOr<StubHttpResponse> Function(
  StubHttpRequest request,
);

/// 全仓统一纯 Dart `Dio` 离线适配桩。
final class StubHttpClientAdapter implements HttpClientAdapter {
  /// 构造离线适配桩。
  StubHttpClientAdapter(this._handler);

  final StubHttpHandler _handler;

  /// 已捕获的全部请求记录。
  final List<StubHttpRequest> requests = <StubHttpRequest>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final snapshot = StubHttpRequest(
      method: options.method.toUpperCase(),
      path: options.path,
      uri: options.uri,
      headers: Map<String, dynamic>.from(options.headers),
      queryParameters: Map<String, dynamic>.from(options.queryParameters),
      data: options.data,
    );
    requests.add(snapshot);

    final stub = await _handler(snapshot);
    return ResponseBody.fromString(
      stub.body,
      stub.statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
