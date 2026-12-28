/// 原生扫码与 Deep Link / Universal Link 统一纯 Dart 解析器。
///
/// 统一识别三类合规入口格式：
/// 1. 紧凑 `scene` 短码（`t=<tenantId>&p=<spuId>&c=<categoryId>`，支持一/二次 URL 解码）；
/// 2. 自定义 Scheme `<scheme>://`（`open?t=...` 及 `/store/:t`、`/product/:p`、`/category/:c`）；
/// 3. 编译期白名单 HTTPS/HTTP 链接（严格匹配 `DEEP_LINK_HOST`，大小写不敏感）。
///
/// 非白名单外链与纯文本一律判为未识别，严禁上层自动外跳浏览器防钓鱼。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../config/brand_config.dart';

/// 解析后的目标业务上下文。
final class EntryTarget {
  /// 构造入口目标。
  const EntryTarget({this.tenantId, this.spuId, this.categoryId});

  /// 目标门店租户 ID（雪花 ID 字符串）。
  final String? tenantId;

  /// 目标商品 SPU ID（雪花 ID 字符串）。
  final String? spuId;

  /// 目标商品分类 ID（雪花 ID 字符串）。
  final String? categoryId;

  /// 是否未提取出任何有效字段。
  bool get isEmpty =>
      (tenantId == null || tenantId!.isEmpty) &&
      (spuId == null || spuId!.isEmpty) &&
      (categoryId == null || categoryId!.isEmpty);

  /// 是否包含商城独占跳转目标（商品或分类）。
  bool get hasMallTarget =>
      (spuId != null && spuId!.isNotEmpty) ||
      (categoryId != null && categoryId!.isNotEmpty);
}

/// 入口链接解析结果。
final class EntryLinkParseResult {
  /// 构造解析结果。
  const EntryLinkParseResult({
    required this.recognized,
    required this.rawInput,
    this.target,
  });

  /// 未识别结果构造工厂。
  const EntryLinkParseResult.unrecognized(String raw)
    : recognized = false,
      rawInput = raw,
      target = null;

  /// 是否命中合法受信任的应用入口协议。
  final bool recognized;

  /// 原始输入字符串。
  final String rawInput;

  /// 解析后的结构化目标（未识别时为 `null`）。
  final EntryTarget? target;
}

/// 统一入口链接与二维码解析器。
final class EntryLinkParser {
  const EntryLinkParser._();

  static const Set<String> _knownKeys = <String>{
    't',
    'p',
    'c',
    'tenantid',
    'spuid',
    'categoryid',
  };

  static const Set<String> _pathAliasPrefixes = <String>{
    'store',
    'tenant',
    'product',
    'spu',
    'category',
    'cat',
  };

  static String _resolveCustomScheme(String? customScheme) =>
      (customScheme ?? BrandConfig.current.urlScheme).trim().toLowerCase();

  /// 判断原始字符串是否为第三方支付 SDK 回跳地址（须由路由层避让，严禁吞并或误报）。
  static bool isPaymentCallbackRaw(String raw, {String? customScheme}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      return false;
    }
    return isPaymentCallbackUri(uri, customScheme: customScheme);
  }

  /// 判断 [Uri] 是否为微信或支付宝原生支付回调。
  ///
  /// 识别规则：
  /// - `alipay://`、`alipays://`；
  /// - 自定义 Scheme 下的 `safepay` 主机或 `/safepay` 路径（如 `<scheme>://safepay`）；
  /// - 微信移动应用回调 `wx<appId>://pay` 或 `/pay/...`。
  static bool isPaymentCallbackUri(Uri uri, {String? customScheme}) {
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    final normalizedCustom = _resolveCustomScheme(customScheme);

    if (scheme == 'alipay' || scheme == 'alipays') {
      return true;
    }
    if (scheme == normalizedCustom &&
        (host == 'safepay' ||
            path == '/safepay' ||
            path.startsWith('/safepay/'))) {
      return true;
    }
    if (scheme.startsWith('wx') &&
        scheme.length > 2 &&
        (host == 'pay' ||
            host == 'safepay' ||
            path == '/pay' ||
            path.startsWith('/pay/'))) {
      return true;
    }
    return false;
  }

  /// 判断路由层收到的 [Uri] 是否属于外部深链入口（用于统一交由深链协调器托管）。
  ///
  /// 严格避让支付回调；注意单段 `/category` 是站内分类列表路由而非深链别名，
  /// 仅 2 段及以上的 `/store/:t`、`/product/:p`、`/category/:c` 等别名或带参数 `/open` 视为深链。
  static bool isExternalEntryUri(Uri uri, {String? customScheme}) {
    if (isPaymentCallbackUri(uri, customScheme: customScheme)) {
      return false;
    }
    final scheme = uri.scheme.toLowerCase();
    final normalizedCustom = _resolveCustomScheme(customScheme);
    if (uri.hasScheme && scheme == normalizedCustom) {
      return true;
    }
    final segments = uri.pathSegments
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    if (segments.length == 1 &&
        segments.first.toLowerCase() == 'open' &&
        uri.queryParameters.isNotEmpty) {
      return true;
    }
    if (segments.length >= 2 &&
        _pathAliasPrefixes.contains(segments.first.toLowerCase())) {
      return true;
    }
    return false;
  }

  /// 解析路由层接收的 [Uri]（兼容带 Scheme 的系统深链与剥离 Scheme 后的相对深链别名）。
  static EntryLinkParseResult parseUri(
    Uri uri, {
    required String allowedDeepLinkHost,
    String? customScheme,
  }) {
    if (isPaymentCallbackUri(uri, customScheme: customScheme)) {
      return EntryLinkParseResult.unrecognized(uri.toString());
    }
    if (uri.hasScheme) {
      return parse(
        uri.toString(),
        allowedDeepLinkHost: allowedDeepLinkHost,
        customScheme: customScheme,
      );
    }
    final target = _extractFromUri(uri, isCustomScheme: false);
    if (target == null || target.isEmpty) {
      return EntryLinkParseResult.unrecognized(uri.toString());
    }
    return EntryLinkParseResult(
      recognized: true,
      rawInput: uri.toString(),
      target: target,
    );
  }

  /// 解析二维码文本或系统深链字符串。
  static EntryLinkParseResult parse(
    String raw, {
    required String allowedDeepLinkHost,
    String? customScheme,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return EntryLinkParseResult.unrecognized(raw);
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      if (isPaymentCallbackUri(uri, customScheme: customScheme)) {
        return EntryLinkParseResult.unrecognized(raw);
      }
      final scheme = uri.scheme.toLowerCase();
      final normalizedCustomScheme = _resolveCustomScheme(customScheme);

      if (scheme == normalizedCustomScheme) {
        final target = _extractFromUri(uri, isCustomScheme: true);
        if (target == null || target.isEmpty) {
          return EntryLinkParseResult.unrecognized(raw);
        }
        return EntryLinkParseResult(
          recognized: true,
          rawInput: raw,
          target: target,
        );
      }

      if (scheme == 'https' || scheme == 'http') {
        final allowedHost = allowedDeepLinkHost.trim().toLowerCase();
        if (allowedHost.isEmpty || uri.host.toLowerCase() != allowedHost) {
          // 非白名单外部 URL 一律拒认，防钓鱼与开放重定向。
          return EntryLinkParseResult.unrecognized(raw);
        }
        final target = _extractFromUri(uri, isCustomScheme: false);
        if (target == null || target.isEmpty) {
          return EntryLinkParseResult.unrecognized(raw);
        }
        return EntryLinkParseResult(
          recognized: true,
          rawInput: raw,
          target: target,
        );
      }

      // 其他未知 Scheme（如 javascript:、tel:、file:）统一拒认。
      return EntryLinkParseResult.unrecognized(raw);
    }

    // 紧凑 scene 串（支持一次与二次 URL 编码，如 t%253D1001%2526p%253D2002）。
    final decodedCandidates = _expandSceneCandidates(trimmed);
    for (final candidate in decodedCandidates) {
      final target = _parseCompactScene(candidate);
      if (target != null && !target.isEmpty) {
        return EntryLinkParseResult(
          recognized: true,
          rawInput: raw,
          target: target,
        );
      }
    }

    return EntryLinkParseResult.unrecognized(raw);
  }

  static EntryTarget? _extractFromUri(Uri uri, {required bool isCustomScheme}) {
    String? tenantId;
    String? spuId;
    String? categoryId;

    // 1. 提取查询参数。
    for (final entry in uri.queryParameters.entries) {
      final key = entry.key.trim().toLowerCase();
      final value = _nonEmptyOrNull(entry.value);
      if (value == null) {
        continue;
      }
      if (key == 't' || key == 'tenantid') {
        tenantId ??= value;
      } else if (key == 'p' || key == 'spuid') {
        spuId ??= value;
      } else if (key == 'c' || key == 'categoryid') {
        categoryId ??= value;
      }
    }

    // 2. 提取路径别名（如 /store/:t、/product/:p、/category/:c）。
    final segments = <String>[
      if (isCustomScheme &&
          uri.host.isNotEmpty &&
          uri.host.toLowerCase() != 'open')
        uri.host,
      ...uri.pathSegments.where((s) => s.trim().isNotEmpty),
    ];
    for (var i = 0; i + 1 < segments.length; i += 2) {
      final key = segments[i].trim().toLowerCase();
      final value = _nonEmptyOrNull(segments[i + 1]);
      if (value == null) {
        continue;
      }
      if (key == 'store' || key == 'tenant') {
        tenantId ??= value;
      } else if (key == 'product' || key == 'spu') {
        spuId ??= value;
      } else if (key == 'category' || key == 'cat') {
        categoryId ??= value;
      }
    }

    return EntryTarget(
      tenantId: tenantId,
      spuId: spuId,
      categoryId: categoryId,
    );
  }

  static List<String> _expandSceneCandidates(String raw) {
    final results = <String>[raw];
    final once = _safeDecode(raw);
    if (once != null && once != raw) {
      results.add(once);
      final twice = _safeDecode(once);
      if (twice != null && twice != once) {
        results.add(twice);
      }
    }
    return results;
  }

  static String? _safeDecode(String input) {
    try {
      return Uri.decodeComponent(input);
    } catch (_) {
      return null;
    }
  }

  static EntryTarget? _parseCompactScene(String candidate) {
    final normalized = candidate.startsWith('?')
        ? candidate.substring(1)
        : candidate;
    if (!normalized.contains('=')) {
      return null;
    }
    final parts = normalized.split('&');
    String? tenantId;
    String? spuId;
    String? categoryId;

    for (final part in parts) {
      final eqIndex = part.indexOf('=');
      if (eqIndex <= 0) {
        return null;
      }
      final rawKey = part.substring(0, eqIndex).trim().toLowerCase();
      if (!_knownKeys.contains(rawKey)) {
        return null;
      }
      final rawValue = _nonEmptyOrNull(part.substring(eqIndex + 1));
      if (rawValue == null) {
        continue;
      }
      if (rawKey == 't' || rawKey == 'tenantid') {
        tenantId = rawValue;
      } else if (rawKey == 'p' || rawKey == 'spuid') {
        spuId = rawValue;
      } else if (rawKey == 'c' || rawKey == 'categoryid') {
        categoryId = rawValue;
      }
    }

    return EntryTarget(
      tenantId: tenantId,
      spuId: spuId,
      categoryId: categoryId,
    );
  }

  static String? _nonEmptyOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
