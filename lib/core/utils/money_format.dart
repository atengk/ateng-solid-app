/// 纯十进制定点金额格式化与解析工具（零 `double` 浮点计算、严禁科学计数法）。
///
/// 内部全程使用 [BigInt] 与十进制字符位运算处理“分”与“元”，
/// 彻底消除二进制浮点舍入误差（如 `0.1 + 0.2 = 0.30000000000000004`）与大额科学计数法。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 跨端安全定点金额工具类。
final class MoneyFormat {
  const MoneyFormat._();

  static final BigInt _hundred = BigInt.from(100);
  static final BigInt _ten = BigInt.from(10);
  static final BigInt _five = BigInt.from(5);
  static final RegExp _yuanPattern = RegExp(r'^([+-])?(\d+)(?:\.(\d+))?$');

  /// 将整型“分”精确格式化为固定 2 位小数的“元”字符串。
  static String formatCents(
    int cents, {
    bool withSymbol = false,
    String symbol = '¥',
    bool withGrouping = false,
  }) {
    return formatBigCents(
      BigInt.from(cents),
      withSymbol: withSymbol,
      symbol: symbol,
      withGrouping: withGrouping,
    );
  }

  /// 将任意精度 [BigInt] “分”精确格式化为固定 2 位小数字符串（无科学计数法）。
  static String formatBigCents(
    BigInt cents, {
    bool withSymbol = false,
    String symbol = '¥',
    bool withGrouping = false,
  }) {
    final isNegative = cents.isNegative;
    final absCents = isNegative ? -cents : cents;
    final yuanPart = absCents ~/ _hundred;
    final fenPart = absCents % _hundred;

    final intDigits = withGrouping
        ? _applyGrouping(yuanPart.toString())
        : yuanPart.toString();
    final fracDigits = fenPart.toString().padLeft(2, '0');
    final sign = isNegative ? '-' : '';
    final prefix = withSymbol ? symbol : '';
    return '$sign$prefix$intDigits.$fracDigits';
  }

  /// 纯字符串解析十进制“元”金额并格式化为固定 2 位小数（超 2 位执行 `HALF_UP`）。
  ///
  /// 非法输入或含科学计数法（如 `1e5`）安全回落 `'0.00'`。
  static String formatYuanString(
    String raw, {
    bool withSymbol = false,
    String symbol = '¥',
    bool withGrouping = false,
  }) {
    final parsed = parseYuanToCents(raw);
    if (parsed == null) {
      return withSymbol ? '${symbol}0.00' : '0.00';
    }
    return formatBigCents(
      parsed,
      withSymbol: withSymbol,
      symbol: symbol,
      withGrouping: withGrouping,
    );
  }

  /// 纯字符串将十进制“元”金额精确解析为 [BigInt] “分”（超 2 位小数执行 `HALF_UP`）。
  ///
  /// 严格拒绝 `double` 中转与科学计数法；非法输入返回 `null`。
  static BigInt? parseYuanToCents(String raw) {
    final normalized = raw.trim().replaceAll(',', '');
    if (normalized.isEmpty) {
      return null;
    }
    final match = _yuanPattern.firstMatch(normalized);
    if (match == null) {
      return null;
    }

    final signText = match.group(1);
    final intText = match.group(2)!;
    final fracText = match.group(3) ?? '';

    final isNegative = signText == '-';
    final paddedFrac = fracText.length >= 2
        ? fracText.substring(0, 2)
        : fracText.padRight(2, '0');

    var absCents = BigInt.parse(intText) * _hundred + BigInt.parse(paddedFrac);

    // 超过 2 位小数时按十进制第 3 位执行四舍五入（HALF_UP）。
    if (fracText.length > 2) {
      final thirdDigit = int.parse(fracText[2]);
      if (thirdDigit >= 5) {
        absCents += BigInt.one;
      }
    }

    if (absCents == BigInt.zero) {
      return BigInt.zero;
    }
    return isNegative ? -absCents : absCents;
  }

  /// 将两项整型“分”精确相加后格式化为“元”字符串（无二进制浮点误差）。
  static String addCents(
    int a,
    int b, {
    bool withSymbol = false,
    String symbol = '¥',
    bool withGrouping = false,
  }) {
    return formatBigCents(
      BigInt.from(a) + BigInt.from(b),
      withSymbol: withSymbol,
      symbol: symbol,
      withGrouping: withGrouping,
    );
  }

  /// 按指定比例（分子/分母均为整数）执行 `HALF_UP` 缩放，供未来商城算价复用。
  static BigInt scaleHalfUp(BigInt value, int numerator, int denominator) {
    if (denominator == 0) {
      throw ArgumentError.value(denominator, 'denominator', '不能为零');
    }
    final product = value * BigInt.from(numerator);
    final denom = BigInt.from(denominator);
    final isNeg = product.isNegative ^ denom.isNegative;
    final absProduct = product.abs();
    final absDenom = denom.abs();
    final quotient = absProduct ~/ absDenom;
    final remainder = absProduct % absDenom;
    // 余数 * 2 >= 除数 等价于小数部分 >= 0.5
    final rounded = (remainder * _ten) >= (absDenom * _five)
        ? quotient + BigInt.one
        : quotient;
    return isNeg && rounded != BigInt.zero ? -rounded : rounded;
  }

  static String _applyGrouping(String digits) {
    if (digits.length <= 3) {
      return digits;
    }
    final buffer = StringBuffer();
    final len = digits.length;
    for (var i = 0; i < len; i++) {
      buffer.write(digits[i]);
      final remaining = len - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }
}
