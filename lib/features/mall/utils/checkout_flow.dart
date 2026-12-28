/// 结算防重令牌、默认地址匹配优先级与收货手机号校验纯函数工具。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:math';

import '../data/mall_trade_models.dart';

final Random _tokenRandom = _createRandom();
final RegExp _chinaMobilePattern = RegExp(r'^1[3-9]\d{9}$');

Random _createRandom() {
  try {
    return Random.secure();
  } catch (_) {
    return Random();
  }
}

/// 生成不超过 64 字符的客户端下单防重令牌（每次跳价重确认后须重新生成）。
String generateClientOrderToken({DateTime? now}) {
  final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch
      .toRadixString(36);
  final buffer = StringBuffer('ord-$timestamp-');
  for (var i = 0; i < 8; i++) {
    buffer.write(_tokenRandom.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  final token = buffer.toString();
  return token.length > 64 ? token.substring(0, 64) : token;
}

/// 按优先级选中结算收货地址：显式指定 ID > 默认地址 > 列表首条。
MallAddress? pickDefaultAddress(
  List<MallAddress> addresses, {
  String? preferredId,
}) {
  if (addresses.isEmpty) {
    return null;
  }
  final cleanPreferred = preferredId?.trim() ?? '';
  if (cleanPreferred.isNotEmpty) {
    for (final item in addresses) {
      if (item.id == cleanPreferred) {
        return item;
      }
    }
  }
  for (final item in addresses) {
    if (item.isDefault) {
      return item;
    }
  }
  return addresses.first;
}

/// 校验中国大陆 11 位收货手机号格式。
bool isValidChinaMobile(String raw) => _chinaMobilePattern.hasMatch(raw.trim());
