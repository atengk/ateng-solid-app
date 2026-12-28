/// 跨端统一 API 信封解包与强类型业务异常模型。
///
/// 严格仅在 HTTP 状态码为 `200` 且 JSON 信封 `code == 200`（且 `success` 不为 `false`）时解包数据；
/// 任何其他响应均抛出携带错误码与追踪编号的 [AppApiException]。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// API 业务或传输异常。
final class AppApiException implements Exception {
  /// 构造 API 异常实例。
  const AppApiException({
    required this.code,
    required this.message,
    required this.traceId,
    this.httpStatus,
    this.isNetworkError = false,
    this.data,
  });

  /// 后端业务错误码或 HTTP 兜底状态码（网络异常时为 `-1`）。
  final int code;

  /// 可直接呈现或用于日志诊断的错误消息。
  final String message;

  /// 端到端链路追踪编号（优先取后端返回 `traceId`）。
  final String traceId;

  /// 原始 HTTP 状态码（断网或超时时为 `null`）。
  final int? httpStatus;

  /// 是否属于断网、超时或连接中断等传输层错误。
  final bool isNetworkError;

  /// 失败信封中可选的附加业务数据载荷（如跳价最新金额或冲突明细）。
  final Object? data;

  @override
  String toString() {
    final statusPart = httpStatus == null ? '' : ', http=$httpStatus';
    return 'AppApiException(code=$code$statusPart, traceId=$traceId, message=$message)';
  }
}

/// 解包统一 `Result<T>` 响应信封。
///
/// 信封结构：`{ code, msg, data, timestamp, success, traceId? }`。
T unwrapApiEnvelope<T>({
  required int? statusCode,
  required Object? body,
  required String requestTraceId,
  required T Function(Object? data) parser,
}) {
  if (body is Map<String, dynamic>) {
    final rawCode = body['code'];
    final parsedCode = rawCode is num
        ? rawCode.toInt()
        : int.tryParse('${rawCode ?? ''}');
    final rawMessage = body['msg']?.toString().trim();
    final rawTrace = body['traceId']?.toString().trim();
    final traceId = (rawTrace != null && rawTrace.isNotEmpty)
        ? rawTrace
        : requestTraceId;
    final rawSuccess = body['success'];
    final isSuccessFlag = rawSuccess is! bool || rawSuccess;

    if (statusCode == 200 && parsedCode == 200 && isSuccessFlag) {
      return parser(body['data']);
    }

    throw AppApiException(
      code: parsedCode ?? statusCode ?? -1,
      message: (rawMessage != null && rawMessage.isNotEmpty)
          ? rawMessage
          : 'HTTP ${statusCode ?? 'unknown'}',
      traceId: traceId,
      httpStatus: statusCode,
      data: body['data'],
    );
  }

  throw AppApiException(
    code: statusCode ?? -1,
    message: statusCode == 200 ? '响应信封格式无效' : 'HTTP ${statusCode ?? 'unknown'}',
    traceId: requestTraceId,
    httpStatus: statusCode,
  );
}
