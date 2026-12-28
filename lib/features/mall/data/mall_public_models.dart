/// C 端商城公开浏览只读接口强类型模型（5 项 `/app/mall/public/**`）。
///
/// 契约约束：
/// - 所有雪花主外键 ID 一律以 `String` 接收，杜绝大整数精度丢失；
/// - 所有金额字段以十进制字符串保存，渲染统一经 [MoneyFormat.formatYuanString] 处理；
/// - 列表字段统一防御性兜底空集合，不引入 `json_serializable` / `build_runner`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../../../core/utils/money_format.dart';

/// 轮播图点击跳转目标类型。
enum MallBannerLinkType {
  /// 跳转商品详情。
  product,

  /// 跳转分类筛选商品列表。
  category,

  /// 无跳转（含失效目标服务端自动降级态）。
  none;

  /// 解析服务端枚举值（未知或空值统一安全降级为 [none]）。
  static MallBannerLinkType fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'PRODUCT' => MallBannerLinkType.product,
      'CATEGORY' => MallBannerLinkType.category,
      _ => MallBannerLinkType.none,
    };
  }
}

/// 公开商品列表排序方式枚举。
enum MallProductSort {
  /// 综合默认排序。
  defaultSort('DEFAULT'),

  /// 销量降序。
  salesDesc('SALES_DESC'),

  /// 价格升序。
  priceAsc('PRICE_ASC'),

  /// 价格降序。
  priceDesc('PRICE_DESC');

  const MallProductSort(this.apiValue);

  /// 传给后端的排序查询参数值。
  final String apiValue;
}

/// 商品规格模式枚举。
enum MallSpecMode {
  /// 单规格（无需手动选择维度）。
  single,

  /// 多规格（须选齐全部维度后匹配 SKU）。
  multi;

  /// 解析服务端规格模式。
  static MallSpecMode fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return normalized == 'MULTI' ? MallSpecMode.multi : MallSpecMode.single;
  }
}

/// 结构化详情块类型枚举（严禁 HTML 富文本）。
enum MallDetailBlockType {
  /// 纯文本段落块。
  text,

  /// 高清图片块（点击打开全屏双指缩放画廊）。
  image;

  /// 解析服务端块类型（缺省视为 [text]）。
  static MallDetailBlockType fromRaw(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return normalized == 'IMAGE'
        ? MallDetailBlockType.image
        : MallDetailBlockType.text;
  }
}

/// 通用分页结果模型。
final class MallPageResult<T> {
  /// 构造分页结果。
  const MallPageResult({
    required this.records,
    required this.total,
    required this.size,
    required this.current,
    required this.pages,
  });

  /// 从服务端 JSON 映射反序列化。
  factory MallPageResult.fromJson(
    Object? raw, {
    required T Function(Map<String, Object?> json) itemParser,
    int fallbackCurrent = 1,
    int fallbackSize = 10,
  }) {
    final map = _asMap(raw);
    final rawRecords = _asList(map['records']);
    final records = <T>[
      for (final item in rawRecords)
        if (item is Map) itemParser(_asMap(item)),
    ];
    return MallPageResult<T>(
      records: records,
      total: _asInt(map['total']),
      size: _asInt(map['size'], fallbackSize),
      current: _asInt(map['current'], fallbackCurrent),
      pages: _asInt(map['pages']),
    );
  }

  /// 当前页记录列表。
  final List<T> records;

  /// 总记录数。
  final int total;

  /// 每页条数。
  final int size;

  /// 当前页码（从 1 开始）。
  final int current;

  /// 总页数。
  final int pages;

  /// 是否仍存在下一页。
  bool get hasMore {
    if (pages > 0) {
      return current < pages;
    }
    return current * size < total;
  }
}

/// 首页公开轮播图项。
final class MallPublicBanner {
  /// 构造轮播图模型。
  const MallPublicBanner({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.linkType,
    this.linkTarget,
    this.sort = 0,
  });

  /// 从 JSON 映射解析。
  factory MallPublicBanner.fromJson(Map<String, Object?> json) {
    final rawTarget = _asNullableId(json['linkTarget']);
    return MallPublicBanner(
      id: _asId(json['id']),
      title: _asString(json['title']),
      imageUrl: _asString(json['imageUrl']),
      linkType: MallBannerLinkType.fromRaw(json['linkType']),
      linkTarget: rawTarget,
      sort: _asInt(json['sort']),
    );
  }

  /// 轮播主键 ID（字符串）。
  final String id;

  /// 轮播标题。
  final String title;

  /// 图片相对路径或绝对 HTTPS 地址。
  final String imageUrl;

  /// 点击跳转类型。
  final MallBannerLinkType linkType;

  /// 目标商品或分类 ID（失效或 `NONE` 时为空）。
  final String? linkTarget;

  /// 排序权重。
  final int sort;

  /// 是否具备可点击的有效跳转目标。
  bool get isNavigable =>
      linkType != MallBannerLinkType.none &&
      linkTarget != null &&
      linkTarget!.trim().isNotEmpty;
}

/// 公开两级商品分类树节点。
final class MallPublicCategory {
  /// 构造分类节点。
  const MallPublicCategory({
    required this.id,
    required this.parentId,
    required this.categoryName,
    this.iconUrl = '',
    this.sort = 0,
    this.children = const <MallPublicCategory>[],
  });

  /// 从 JSON 映射递归解析。
  factory MallPublicCategory.fromJson(Map<String, Object?> json) {
    final rawChildren = _asList(json['children']);
    return MallPublicCategory(
      id: _asId(json['id']),
      parentId: _asId(json['parentId'], '0'),
      categoryName: _asString(json['categoryName']),
      iconUrl: _asString(json['iconUrl']),
      sort: _asInt(json['sort']),
      children: <MallPublicCategory>[
        for (final child in rawChildren)
          if (child is Map) MallPublicCategory.fromJson(_asMap(child)),
      ],
    );
  }

  /// 分类 ID。
  final String id;

  /// 父级分类 ID（一级分类为 `'0'`）。
  final String parentId;

  /// 分类名称。
  final String categoryName;

  /// 图标地址。
  final String iconUrl;

  /// 排序权重。
  final int sort;

  /// 子分类列表。
  final List<MallPublicCategory> children;
}

/// 公开商品卡片模型（首页推荐与筛选分页列表共用）。
final class MallPublicProductCard {
  /// 构造商品卡片模型。
  const MallPublicProductCard({
    required this.id,
    required this.spuCode,
    required this.spuName,
    this.subtitle = '',
    required this.categoryId,
    required this.coverUrl,
    required this.minPrice,
    required this.maxPrice,
    this.salesCount = 0,
    this.isRecommended = 0,
  });

  /// 从 JSON 映射解析。
  factory MallPublicProductCard.fromJson(Map<String, Object?> json) {
    return MallPublicProductCard(
      id: _asId(json['id']),
      spuCode: _asString(json['spuCode']),
      spuName: _asString(json['spuName']),
      subtitle: _asString(json['subtitle']),
      categoryId: _asId(json['categoryId']),
      coverUrl: _asString(json['coverUrl']),
      minPrice: _asAmount(json['minPrice']),
      maxPrice: _asAmount(json['maxPrice']),
      salesCount: _asInt(json['salesCount']),
      isRecommended: _asInt(json['isRecommended']),
    );
  }

  /// 商品 SPU ID。
  final String id;

  /// 商品编码。
  final String spuCode;

  /// 商品名称。
  final String spuName;

  /// 商品副标题。
  final String subtitle;

  /// 所属分类 ID。
  final String categoryId;

  /// 封面图路径。
  final String coverUrl;

  /// 最低在售价格（十进制元字符串）。
  final String minPrice;

  /// 最高在售价格（十进制元字符串）。
  final String maxPrice;

  /// 累计销量。
  final int salesCount;

  /// 是否推荐标识（`1` 为推荐）。
  final int isRecommended;
}

/// 公开商城首页聚合模型。
final class MallPublicHome {
  /// 构造首页聚合模型。
  const MallPublicHome({
    this.banners = const <MallPublicBanner>[],
    this.featuredCategories = const <MallPublicCategory>[],
    this.recommendedProducts = const <MallPublicProductCard>[],
  });

  /// 从 JSON 映射解析。
  factory MallPublicHome.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallPublicHome(
      banners: <MallPublicBanner>[
        for (final item in _asList(map['banners']))
          if (item is Map) MallPublicBanner.fromJson(_asMap(item)),
      ],
      featuredCategories: <MallPublicCategory>[
        for (final item in _asList(map['featuredCategories']))
          if (item is Map) MallPublicCategory.fromJson(_asMap(item)),
      ],
      recommendedProducts: <MallPublicProductCard>[
        for (final item in _asList(map['recommendedProducts']))
          if (item is Map) MallPublicProductCard.fromJson(_asMap(item)),
      ],
    );
  }

  /// 轮播图列表。
  final List<MallPublicBanner> banners;

  /// 精选分类入口列表。
  final List<MallPublicCategory> featuredCategories;

  /// 推荐商品卡片列表。
  final List<MallPublicProductCard> recommendedProducts;

  /// 空首页数据兜底常量。
  static const MallPublicHome empty = MallPublicHome();
}

/// 商品规格维度定义（如“颜色”: `["钴蓝", "石板灰"]`）。
final class MallSpecGroup {
  /// 构造规格维度。
  const MallSpecGroup({required this.name, required this.values});

  /// 从 JSON 映射解析。
  factory MallSpecGroup.fromJson(Map<String, Object?> json) {
    return MallSpecGroup(
      name: _asString(json['name']),
      values: <String>[
        for (final value in _asList(json['values']))
          if (value != null && value.toString().trim().isNotEmpty)
            value.toString().trim(),
      ],
    );
  }

  /// 维度名称。
  final String name;

  /// 可选规格值列表。
  final List<String> values;
}

/// 单个 SKU 的规格键值对。
final class MallSpecValue {
  /// 构造规格键值对。
  const MallSpecValue({required this.name, required this.value});

  /// 从 JSON 映射解析。
  factory MallSpecValue.fromJson(Map<String, Object?> json) {
    return MallSpecValue(
      name: _asString(json['name']),
      value: _asString(json['value']),
    );
  }

  /// 维度名称。
  final String name;

  /// 维度取值。
  final String value;
}

/// 商品结构化详情块（严格禁止富文本 HTML 注入）。
final class MallDetailBlock {
  /// 构造详情块。
  const MallDetailBlock({
    required this.type,
    this.content = '',
    this.imageKey = '',
    this.imageUrl = '',
    this.caption = '',
  });

  /// 从 JSON 映射解析。
  factory MallDetailBlock.fromJson(Map<String, Object?> json) {
    return MallDetailBlock(
      type: MallDetailBlockType.fromRaw(json['type']),
      content: _asString(json['content']),
      imageKey: _asString(json['imageKey']),
      imageUrl: _asString(json['imageUrl']),
      caption: _asString(json['caption']),
    );
  }

  /// 块类型（`TEXT` / `IMAGE`）。
  final MallDetailBlockType type;

  /// 文本块正文。
  final String content;

  /// 图片对象存储键。
  final String imageKey;

  /// 图片访问地址或相对路径。
  final String imageUrl;

  /// 图片说明文字。
  final String caption;
}

/// 公开实时 SKU 视图模型（`status == 0` 启用、`status == 1` 停用）。
final class MallPublicSku {
  /// 构造 SKU 模型。
  const MallPublicSku({
    required this.id,
    required this.skuCode,
    required this.specLabel,
    this.specValues = const <MallSpecValue>[],
    required this.price,
    this.marketPrice,
    required this.stock,
    this.soldCount = 0,
    this.imageUrl = '',
    this.status = 0,
  });

  /// 从 JSON 映射解析。
  factory MallPublicSku.fromJson(Map<String, Object?> json) {
    final rawMarket = json['marketPrice'];
    return MallPublicSku(
      id: _asId(json['id']),
      skuCode: _asString(json['skuCode']),
      specLabel: _asString(json['specLabel']),
      specValues: <MallSpecValue>[
        for (final item in _asList(json['specValues']))
          if (item is Map) MallSpecValue.fromJson(_asMap(item)),
      ],
      price: _asAmount(json['price']),
      marketPrice: rawMarket == null ? null : _asAmount(rawMarket),
      stock: _asInt(json['stock']),
      soldCount: _asInt(json['soldCount']),
      imageUrl: _asString(json['imageUrl']),
      status: _asInt(json['status']),
    );
  }

  /// SKU 主键 ID。
  final String id;

  /// SKU 编码。
  final String skuCode;

  /// 规格组合可读标签。
  final String specLabel;

  /// 结构化规格键值对列表。
  final List<MallSpecValue> specValues;

  /// 销售单价（十进制元字符串）。
  final String price;

  /// 可选划线市场价（十进制元字符串）。
  final String? marketPrice;

  /// 实时可售库存。
  final int stock;

  /// 已售数量。
  final int soldCount;

  /// SKU 专属缩略图。
  final String imageUrl;

  /// 启用状态（`0` 正常启用，`1` 停用）。
  final int status;
}

/// 公开商品详情完整模型。
final class MallPublicProductDetail {
  /// 构造商品详情模型。
  const MallPublicProductDetail({
    required this.id,
    required this.spuCode,
    required this.spuName,
    this.subtitle = '',
    required this.categoryId,
    required this.specMode,
    this.specSchema = const <MallSpecGroup>[],
    required this.coverUrl,
    this.sliderImages = const <String>[],
    this.detailBlocks = const <MallDetailBlock>[],
    required this.minPrice,
    required this.maxPrice,
    this.totalStock = 0,
    this.salesCount = 0,
    this.skus = const <MallPublicSku>[],
  });

  /// 从 JSON 映射解析。
  factory MallPublicProductDetail.fromJson(Object? raw) {
    final map = _asMap(raw);
    return MallPublicProductDetail(
      id: _asId(map['id']),
      spuCode: _asString(map['spuCode']),
      spuName: _asString(map['spuName']),
      subtitle: _asString(map['subtitle']),
      categoryId: _asId(map['categoryId']),
      specMode: MallSpecMode.fromRaw(map['specMode']),
      specSchema: <MallSpecGroup>[
        for (final item in _asList(map['specSchema']))
          if (item is Map) MallSpecGroup.fromJson(_asMap(item)),
      ],
      coverUrl: _asString(map['coverUrl']),
      sliderImages: <String>[
        for (final item in _asList(map['sliderImages']))
          if (item != null && item.toString().trim().isNotEmpty)
            item.toString().trim(),
      ],
      detailBlocks: <MallDetailBlock>[
        for (final item in _asList(map['detailBlocks']))
          if (item is Map) MallDetailBlock.fromJson(_asMap(item)),
      ],
      minPrice: _asAmount(map['minPrice']),
      maxPrice: _asAmount(map['maxPrice']),
      totalStock: _asInt(map['totalStock']),
      salesCount: _asInt(map['salesCount']),
      skus: <MallPublicSku>[
        for (final item in _asList(map['skus']))
          if (item is Map) MallPublicSku.fromJson(_asMap(item)),
      ],
    );
  }

  /// 商品 SPU ID。
  final String id;

  /// 商品编码。
  final String spuCode;

  /// 商品名称。
  final String spuName;

  /// 副标题。
  final String subtitle;

  /// 所属分类 ID。
  final String categoryId;

  /// 规格模式。
  final MallSpecMode specMode;

  /// 规格维度定义列表。
  final List<MallSpecGroup> specSchema;

  /// 封面图路径。
  final String coverUrl;

  /// 轮播主图列表。
  final List<String> sliderImages;

  /// 结构化详情图文块列表。
  final List<MallDetailBlock> detailBlocks;

  /// 最低在售价格（十进制元字符串）。
  final String minPrice;

  /// 最高在售价格（十进制元字符串）。
  final String maxPrice;

  /// 总库存。
  final int totalStock;

  /// 累计销量。
  final int salesCount;

  /// 启用态 SKU 列表。
  final List<MallPublicSku> skus;

  /// 返回主图列表（轮播图为空时安全回落封面图）。
  List<String> get galleryImages {
    if (sliderImages.isNotEmpty) {
      return sliderImages;
    }
    if (coverUrl.trim().isNotEmpty) {
      return <String>[coverUrl.trim()];
    }
    return const <String>[];
  }

  /// 使用最新实时 SKU 列表生成更新副本。
  MallPublicProductDetail copyWithSkus(List<MallPublicSku> freshSkus) {
    final total = freshSkus.fold<int>(
      0,
      (sum, item) => sum + (item.stock > 0 ? item.stock : 0),
    );
    return MallPublicProductDetail(
      id: id,
      spuCode: spuCode,
      spuName: spuName,
      subtitle: subtitle,
      categoryId: categoryId,
      specMode: specMode,
      specSchema: specSchema,
      coverUrl: coverUrl,
      sliderImages: sliderImages,
      detailBlocks: detailBlocks,
      minPrice: minPrice,
      maxPrice: maxPrice,
      totalStock: freshSkus.isEmpty ? totalStock : total,
      salesCount: salesCount,
      skus: freshSkus,
    );
  }
}

/// 纯定点格式化商品价格区间（相等时返回单价，区间时返回 `¥低 - ¥高`）。
String formatPriceRange(
  String minPrice,
  String maxPrice, {
  bool withSymbol = true,
  String symbol = '¥',
}) {
  final minFormatted = MoneyFormat.formatYuanString(
    minPrice,
    withSymbol: withSymbol,
    symbol: symbol,
  );
  final maxFormatted = MoneyFormat.formatYuanString(
    maxPrice,
    withSymbol: withSymbol,
    symbol: symbol,
  );
  final minCents = MoneyFormat.parseYuanToCents(minPrice) ?? BigInt.zero;
  final maxCents = MoneyFormat.parseYuanToCents(maxPrice) ?? BigInt.zero;
  if (minCents == maxCents || maxCents < minCents) {
    return minFormatted;
  }
  return '$minFormatted - $maxFormatted';
}

// --- 内部 JSON 防御性解析辅助 ---

Map<String, Object?> _asMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return const <String, Object?>{};
}

List<Object?> _asList(Object? raw) {
  if (raw is List<Object?>) {
    return raw;
  }
  if (raw is List) {
    return raw.cast<Object?>();
  }
  return const <Object?>[];
}

String _asString(Object? raw, [String fallback = '']) {
  if (raw == null) {
    return fallback;
  }
  return raw.toString().trim();
}

String _asId(Object? raw, [String fallback = '']) {
  if (raw == null) {
    return fallback;
  }
  final text = raw.toString().trim();
  return text.isEmpty ? fallback : text;
}

String? _asNullableId(Object? raw) {
  if (raw == null) {
    return null;
  }
  final text = raw.toString().trim();
  return text.isEmpty ? null : text;
}

String _asAmount(Object? raw, [String fallback = '0.00']) {
  if (raw == null) {
    return fallback;
  }
  final text = raw.toString().trim();
  if (text.isEmpty) {
    return fallback;
  }
  return MoneyFormat.formatYuanString(text);
}

int _asInt(Object? raw, [int fallback = 0]) {
  if (raw == null) {
    return fallback;
  }
  if (raw is int) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt();
  }
  return int.tryParse(raw.toString().trim()) ?? fallback;
}
