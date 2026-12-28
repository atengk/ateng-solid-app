/// 结算选址跨页回传单次消费临时会话（防脏读）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mall_trade_models.dart';

/// 结算选址回传控制器。
final class SelectedCheckoutAddressNotifier extends Notifier<MallAddress?> {
  @override
  MallAddress? build() => null;

  /// 记录在地址列表或新增页选中的目标收货地址。
  void setSelected(MallAddress address) {
    state = address;
  }

  /// 读取并立即清空待回传地址（严格保证单次消费不产生脏读）。
  MallAddress? consumeSelected() {
    final current = state;
    state = null;
    return current;
  }

  /// 主动清空回传临时态。
  void clear() {
    state = null;
  }
}

/// 结算选址跨页回传提供者。
final selectedCheckoutAddressProvider =
    NotifierProvider<SelectedCheckoutAddressNotifier, MallAddress?>(
      SelectedCheckoutAddressNotifier.new,
    );
