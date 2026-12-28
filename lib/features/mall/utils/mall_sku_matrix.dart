/// 单/多规格笛卡尔可售矩阵引擎（1:1 对齐小程序 `src/utils/sku.ts`）。
///
/// 对齐后端 `CommonStatusEnum`：`status == 0` 为正常启用，`status == 1` 为停用；
/// 单次购买数量严格钳制于 `1 ~ min(stock, 99)`，无库存时返回 `0`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:math' as math;

import '../data/mall_public_models.dart';

/// 启用态 SKU 状态码。
const int skuStatusNormal = 0;

/// 单次加购/直购最大件数上限。
const int maxPurchaseQty = 99;

/// 规格矩阵计算快照（直接驱动规格弹层置灰、缺项提示与提交按钮可用性）。
final class SpecMatrixState {
  /// 构造规格矩阵快照。
  const SpecMatrixState({
    required this.matchedSku,
    required this.isComplete,
    required this.maxQty,
    required this.canBuy,
    required this.optionAvailability,
    required this.missingGroupNames,
  });

  /// 当前匹配到的 SKU（多规格未选齐或无对应组合时为 `null`）。
  final MallPublicSku? matchedSku;

  /// 是否已选齐全部规格维度。
  final bool isComplete;

  /// 当前匹配 SKU 允许购买的最大数量（无库存或未选齐时为 `0`）。
  final int maxQty;

  /// 是否允许提交加购或直购。
  final bool canBuy;

  /// 各规格维度候选项的可选状态表（维度名 -> 选项值 -> 是否存在可售 SKU）。
  final Map<String, Map<String, bool>> optionAvailability;

  /// 尚未选择的规格维度名称列表。
  final List<String> missingGroupNames;
}

/// 判断单个 SKU 是否可售（启用态且库存大于 0）。
bool isSkuSellable(MallPublicSku sku) =>
    sku.status == skuStatusNormal && sku.stock > 0;

/// 将购买数量钳制至 `1 ~ min(stock, 99)`；无库存时返回 `0`。
int clampPurchaseQty(int qty, int stock) {
  final safeStock = math.max(0, stock);
  if (safeStock <= 0) {
    return 0;
  }
  final maxQty = math.min(safeStock, maxPurchaseQty);
  return qty.clamp(1, maxQty);
}

bool _skuMatchesSelections(MallPublicSku sku, Map<String, String> selections) {
  final specMap = <String, String>{
    for (final pair in sku.specValues) pair.name: pair.value,
  };
  for (final entry in selections.entries) {
    if (entry.value.isEmpty) {
      continue;
    }
    if (specMap[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

/// 根据规格模式与当前已选值查找匹配 SKU。
///
/// - `SINGLE` 自动返回首个可售 SKU（全售罄时兜底首个启用 SKU，再兜底首条）；
/// - `MULTI` 须选齐全部维度后精确匹配。
MallPublicSku? findMatchedSku(
  MallSpecMode specMode,
  List<MallSpecGroup> specSchema,
  List<MallPublicSku> skus,
  Map<String, String> selectedSpecs,
) {
  if (skus.isEmpty) {
    return null;
  }
  if (specMode == MallSpecMode.single || specSchema.isEmpty) {
    for (final sku in skus) {
      if (isSkuSellable(sku)) {
        return sku;
      }
    }
    for (final sku in skus) {
      if (sku.status == skuStatusNormal) {
        return sku;
      }
    }
    return skus.first;
  }

  final allSelected = specSchema.every(
    (group) => (selectedSpecs[group.name] ?? '').isNotEmpty,
  );
  if (!allSelected) {
    return null;
  }
  final exactSelection = <String, String>{
    for (final group in specSchema) group.name: selectedSpecs[group.name]!,
  };
  for (final sku in skus) {
    if (_skuMatchesSelections(sku, exactSelection)) {
      return sku;
    }
  }
  return null;
}

/// 判断候选规格值在其余已选维度约束下是否存在至少一条可售 SKU。
bool isSpecOptionAvailable(
  List<MallSpecGroup> specSchema,
  List<MallPublicSku> skus,
  Map<String, String> selectedSpecs,
  String groupName,
  String optionValue,
) {
  final candidate = <String, String>{...selectedSpecs, groupName: optionValue};
  return skus.any(
    (sku) => isSkuSellable(sku) && _skuMatchesSelections(sku, candidate),
  );
}

/// 计算完整规格矩阵态，供详情页规格弹层驱动置灰、缺项提示与数量步进上限。
SpecMatrixState computeSpecMatrixState(
  MallSpecMode specMode,
  List<MallSpecGroup> specSchema,
  List<MallPublicSku> skus,
  Map<String, String> selectedSpecs,
) {
  final missingGroupNames = specMode == MallSpecMode.multi
      ? <String>[
          for (final group in specSchema)
            if ((selectedSpecs[group.name] ?? '').isEmpty) group.name,
        ]
      : const <String>[];
  final isComplete = missingGroupNames.isEmpty;
  final matchedSku = findMatchedSku(specMode, specSchema, skus, selectedSpecs);
  final maxQty = (matchedSku != null && isSkuSellable(matchedSku))
      ? math.min(matchedSku.stock, maxPurchaseQty)
      : 0;

  final optionAvailability = <String, Map<String, bool>>{};
  if (specMode == MallSpecMode.multi) {
    for (final group in specSchema) {
      optionAvailability[group.name] = <String, bool>{
        for (final value in group.values)
          value: isSpecOptionAvailable(
            specSchema,
            skus,
            selectedSpecs,
            group.name,
            value,
          ),
      };
    }
  }

  return SpecMatrixState(
    matchedSku: matchedSku,
    isComplete: isComplete,
    maxQty: maxQty,
    canBuy: isComplete && matchedSku != null && isSkuSellable(matchedSku),
    optionAvailability: optionAvailability,
    missingGroupNames: missingGroupNames,
  );
}
