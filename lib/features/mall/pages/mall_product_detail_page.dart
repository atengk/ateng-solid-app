/// 商品详情页（路由：`/mall/products/:id`，游客与会员共用）。
///
/// 关键契约：
/// 1. AppBar 系统分享按钮通过 `Builder` 获取按钮局部坐标构造非零 iPad 锚点矩形，
///    外层经 `appLockProvider.notifier.runSuspended` 挂起后台宽限计时；
/// 2. 轮播主图与结构化详情 `IMAGE` 块均接入纯 Flutter 全屏双指缩放画廊；
/// 3. 严禁 HTML / WebView 富文本注入，严格按 `TEXT` / `IMAGE` 结构化块渲染；
/// 4. 每次弹出规格矩阵前必调 `/app/mall/public/products/{id}/skus` 刷新实时价格与库存；
/// 5. 游客态确认加购或直购时自动跳转登录页并携带 `redirect=/mall/products/:id`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../member/providers/app_lock_provider.dart';
import '../../member/providers/auth_session_provider.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_public_api.dart';
import '../data/mall_public_models.dart';
import '../l10n/mall_l10n.dart';
import '../platform/mall_platform_providers.dart';
import '../platform/share_facade.dart';
import '../providers/mall_browse_providers.dart';
import '../utils/mall_sku_matrix.dart';
import '../widgets/solid_image_gallery.dart';

/// 规格弹层提交动作模式。
enum _SkuSheetMode { selectSpec, addToCart, buyNow }

/// 商品详情页。
class MallProductDetailPage extends ConsumerStatefulWidget {
  /// 构造商品详情页。
  const MallProductDetailPage({super.key, required this.productId});

  /// 目标商品 SPU 主键 ID。
  final String productId;

  @override
  ConsumerState<MallProductDetailPage> createState() =>
      _MallProductDetailPageState();
}

class _MallProductDetailPageState extends ConsumerState<MallProductDetailPage> {
  final PageController _sliderController = PageController();
  int _sliderIndex = 0;

  MallPublicProductDetail? _detail;
  bool _loading = true;
  bool _hasError = false;
  bool _refreshingSkus = false;
  int _loadSeq = 0;

  Map<String, String> _selectedSpecs = <String, String>{};
  int _qty = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadDetail());
    });
  }

  @override
  void dispose() {
    _sliderController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final detail = await ref
          .read(mallPublicApiProvider)
          .getProductDetail(widget.productId);
      if (!mounted || seq != _loadSeq) {
        return;
      }
      setState(() {
        _detail = detail;
        _selectedSpecs = <String, String>{};
        _qty = 1;
        _sliderIndex = 0;
        _loading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) {
        return;
      }
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _shareProduct(
    BuildContext anchorContext,
    MallPublicProductDetail detail,
  ) async {
    final l10n = MallL10n.of(context);
    final env = ref.read(appEnvProvider);
    final tenantId =
        ref.read(tenantBootProvider).config?.effectiveTenantId ?? '';
    final origin = resolveShareOrigin(anchorContext);
    final priceText = formatPriceRange(detail.minPrice, detail.maxPrice);
    final shareText = buildProductShareText(
      spuId: detail.id,
      spuName: detail.spuName,
      priceText: priceText,
      tenantId: tenantId,
      deepLinkHost: env.deepLinkHost,
      customScheme: ref.read(brandConfigProvider).urlScheme,
    );

    try {
      await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref
                .read(shareFacadeProvider)
                .share(
                  SharePayload(
                    text: shareText,
                    subject: detail.spuName,
                    sharePositionOrigin: origin,
                  ),
                ),
          );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showToast(l10n.shareFailed);
    }
  }

  Future<void> _openSpecSheet(_SkuSheetMode mode) async {
    final current = _detail;
    if (current == null || _refreshingSkus) {
      return;
    }
    final l10n = MallL10n.of(context);
    setState(() => _refreshingSkus = true);
    MallPublicProductDetail freshDetail;
    try {
      // 每次开启规格弹层前强制刷新实时 SKU 价格与库存，防止展示陈旧可售态。
      final freshSkus = await ref
          .read(mallPublicApiProvider)
          .listProductSkus(widget.productId);
      freshDetail = current.copyWithSkus(freshSkus);
      if (!mounted) {
        return;
      }
      setState(() {
        _detail = freshDetail;
        _refreshingSkus = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _refreshingSkus = false);
      _showToast(l10n.skuRefreshFailed);
      return;
    }

    final baseUrl = ref.read(apiClientProvider).baseUrl;
    final result = await showModalBottomSheet<_SkuConfirmResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _SkuSpecSheet(
        detail: freshDetail,
        baseUrl: baseUrl,
        mode: mode,
        initialSelection: _selectedSpecs,
        initialQty: _qty,
      ),
    );
    if (result == null || !mounted) {
      return;
    }

    setState(() {
      _selectedSpecs = result.selectedSpecs;
      _qty = result.qty;
    });

    // 从“已选规格”行进入仅同步已选规格与数量，不强跳登录或直接结算。
    if (mode == _SkuSheetMode.selectSpec) {
      return;
    }

    // 游客态确认加购或直购时统一引导登录并回跳当前商品详情页。
    final isLoggedIn = ref.read(authSessionProvider).isLoggedIn;
    if (!isLoggedIn) {
      final loginLocation = AppRoutes.buildLoginLocation(
        redirect: AppRoutes.mallProductDetailPath(freshDetail.id),
      );
      unawaited(context.push(loginLocation));
      return;
    }

    final hooks = ref.read(mallProductActionHooksProvider);
    final callback = mode == _SkuSheetMode.addToCart
        ? hooks.onAddToCart
        : hooks.onBuyNow;
    if (callback == null) {
      _showToast(l10n.actionNotReadyHint);
      return;
    }
    await callback(context, freshDetail, result.sku, result.qty);
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      final prevId = previous?.config?.effectiveTenantId;
      final nextId = next.config?.effectiveTenantId;
      if (prevId != nextId && next.status == BootStatus.ready) {
        unawaited(_loadDetail());
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final detail = _detail;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.productDetailTitle),
        actions: <Widget>[
          if (detail != null)
            Builder(
              builder: (buttonContext) => IconButton(
                key: const ValueKey<String>('mall_product_share_button'),
                tooltip: l10n.shareAction,
                onPressed: () =>
                    unawaited(_shareProduct(buttonContext, detail)),
                icon: const Icon(Icons.share_outlined),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_hasError || detail == null)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.cloud_off_outlined,
                        size: 40,
                        color: tokens.textSecondary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.productDetailLoadFailed,
                        style: TextStyle(color: tokens.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonal(
                        onPressed: _loadDetail,
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              )
            : _buildDetailBody(detail, baseUrl, l10n, tokens),
      ),
      bottomNavigationBar: detail == null
          ? null
          : _buildBottomBar(l10n, tokens),
    );
  }

  Widget _buildDetailBody(
    MallPublicProductDetail detail,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final gallery = detail.galleryImages;
    final sliderItems = <SolidGalleryItem>[
      for (final url in gallery) SolidGalleryItem(url: url),
    ];
    final imageBlocks = <MallDetailBlock>[
      for (final block in detail.detailBlocks)
        if (block.type == MallDetailBlockType.image &&
            block.imageUrl.trim().isNotEmpty)
          block,
    ];
    final blockGalleryItems = <SolidGalleryItem>[
      for (final block in imageBlocks)
        SolidGalleryItem(url: block.imageUrl, caption: block.caption),
    ];
    final currentMatrix = computeSpecMatrixState(
      detail.specMode,
      detail.specSchema,
      detail.skus,
      _selectedSpecs,
    );
    final selectedLabel = currentMatrix.matchedSku?.specLabel ?? '';

    final viewport = MediaQuery.sizeOf(context);
    // 竖屏手机严格 1:1 完整展示正方形商品主图；横屏或大屏按视口高度自适应限高并配合 contain 防裁切。
    final heroHeight = math.min(
      viewport.width,
      math.min(420.0, viewport.height * 0.48),
    );

    return ListView(
      children: <Widget>[
        SizedBox(
          height: heroHeight,
          child: gallery.isEmpty
              ? Container(
                  color: tokens.bgCanvas,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_outlined,
                    size: 48,
                    color: tokens.textSecondary,
                  ),
                )
              : Container(
                  color: tokens.bgCanvas,
                  child: Stack(
                    children: <Widget>[
                      PageView.builder(
                        key: const ValueKey<String>('mall_detail_slider'),
                        controller: _sliderController,
                        itemCount: gallery.length,
                        onPageChanged: (index) =>
                            setState(() => _sliderIndex = index),
                        itemBuilder: (context, index) => GestureDetector(
                          key: ValueKey<String>(
                            'mall_detail_slider_item_$index',
                          ),
                          onTap: () => unawaited(
                            showSolidImageGallery(
                              context,
                              items: sliderItems,
                              baseUrl: baseUrl,
                              initialIndex: index,
                            ),
                          ),
                          child: SolidNetworkImage(
                            url: gallery[index],
                            baseUrl: baseUrl,
                            fit: BoxFit.contain,
                            memCacheWidth: 1080,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x99000000),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_sliderIndex.clamp(0, gallery.length - 1) + 1} / ${gallery.length}',
                            style: SolidTheme.tabularFigures(
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              formatPriceRange(
                                detail.minPrice,
                                detail.maxPrice,
                              ),
                              style: SolidTheme.tabularFigures(
                                TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.price,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            l10n.salesText(detail.salesCount),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        detail.spuName,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      if (detail.subtitle.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          detail.subtitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  key: const ValueKey<String>('mall_detail_spec_entry'),
                  title: Text(
                    l10n.specSelectLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    selectedLabel.isNotEmpty
                        ? selectedLabel
                        : l10n.specChoosePlaceholder,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      unawaited(_openSpecSheet(_SkuSheetMode.selectSpec)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.detailSectionTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (detail.detailBlocks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    l10n.detailEmpty,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (
                          var i = 0;
                          i < detail.detailBlocks.length;
                          i++
                        ) ...<Widget>[
                          _buildDetailBlock(
                            block: detail.detailBlocks[i],
                            blockIndex: i,
                            imageBlocks: imageBlocks,
                            blockGalleryItems: blockGalleryItems,
                            baseUrl: baseUrl,
                            tokens: tokens,
                          ),
                          if (i < detail.detailBlocks.length - 1)
                            const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailBlock({
    required MallDetailBlock block,
    required int blockIndex,
    required List<MallDetailBlock> imageBlocks,
    required List<SolidGalleryItem> blockGalleryItems,
    required String baseUrl,
    required SolidThemeTokens tokens,
  }) {
    if (block.type == MallDetailBlockType.text) {
      return Text(
        block.content,
        key: ValueKey<String>('mall_detail_text_block_$blockIndex'),
        style: TextStyle(
          fontSize: 14.5,
          height: 1.65,
          color: tokens.textPrimary,
        ),
      );
    }

    final galleryIndex = imageBlocks.indexOf(block);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GestureDetector(
          key: ValueKey<String>('mall_detail_image_block_$blockIndex'),
          behavior: HitTestBehavior.opaque,
          onTap: galleryIndex < 0
              ? null
              : () => unawaited(
                  showSolidImageGallery(
                    context,
                    items: blockGalleryItems,
                    baseUrl: baseUrl,
                    initialIndex: galleryIndex,
                  ),
                ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: SolidNetworkImage(
              url: block.imageUrl,
              baseUrl: baseUrl,
              fit: BoxFit.fitWidth,
              memCacheWidth: 1080,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        if (block.caption.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            block.caption,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomBar(MallL10n l10n, SolidThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                key: const ValueKey<String>('mall_detail_add_cart_button'),
                onPressed: _refreshingSkus
                    ? null
                    : () => unawaited(_openSpecSheet(_SkuSheetMode.addToCart)),
                child: Text(l10n.addToCartAction),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey<String>('mall_detail_buy_now_button'),
                onPressed: _refreshingSkus
                    ? null
                    : () => unawaited(_openSpecSheet(_SkuSheetMode.buyNow)),
                child: Text(l10n.buyNowAction),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _SkuConfirmResult {
  const _SkuConfirmResult({
    required this.sku,
    required this.qty,
    required this.selectedSpecs,
  });

  final MallPublicSku sku;
  final int qty;
  final Map<String, String> selectedSpecs;
}

class _SkuSpecSheet extends StatefulWidget {
  const _SkuSpecSheet({
    required this.detail,
    required this.baseUrl,
    required this.mode,
    required this.initialSelection,
    required this.initialQty,
  });

  final MallPublicProductDetail detail;
  final String baseUrl;
  final _SkuSheetMode mode;
  final Map<String, String> initialSelection;
  final int initialQty;

  @override
  State<_SkuSpecSheet> createState() => _SkuSpecSheetState();
}

class _SkuSpecSheetState extends State<_SkuSpecSheet> {
  late Map<String, String> _selected;
  late int _qty;

  @override
  void initState() {
    super.initState();
    _selected = Map<String, String>.from(widget.initialSelection);
    final matrix = computeSpecMatrixState(
      widget.detail.specMode,
      widget.detail.specSchema,
      widget.detail.skus,
      _selected,
    );
    _qty = matrix.maxQty > 0
        ? clampPurchaseQty(widget.initialQty, matrix.maxQty)
        : 1;
  }

  void _toggleOption(String groupName, String value) {
    setState(() {
      if (_selected[groupName] == value) {
        _selected.remove(groupName);
      } else {
        _selected[groupName] = value;
      }
      final matrix = computeSpecMatrixState(
        widget.detail.specMode,
        widget.detail.specSchema,
        widget.detail.skus,
        _selected,
      );
      _qty = matrix.maxQty > 0 ? clampPurchaseQty(_qty, matrix.maxQty) : 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final matrix = computeSpecMatrixState(
      widget.detail.specMode,
      widget.detail.specSchema,
      widget.detail.skus,
      _selected,
    );
    final matched = matrix.matchedSku;
    final previewImage = (matched?.imageUrl.trim().isNotEmpty ?? false)
        ? matched!.imageUrl
        : widget.detail.coverUrl;
    final priceLabel = matched != null
        ? MoneyFormat.formatYuanString(matched.price, withSymbol: true)
        : formatPriceRange(widget.detail.minPrice, widget.detail.maxPrice);

    return Padding(
      key: const ValueKey<String>('mall_spec_sheet'),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SolidNetworkImage(
                url: previewImage,
                baseUrl: widget.baseUrl,
                width: 72,
                height: 72,
                memCacheWidth: 240,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      priceLabel,
                      style: SolidTheme.tabularFigures(
                        TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: tokens.price,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      matrix.missingGroupNames.isNotEmpty
                          ? l10n.specMissingPrompt(matrix.missingGroupNames)
                          : (matched != null
                                ? (isSkuSellable(matched)
                                      ? l10n.stockText(matched.stock)
                                      : l10n.soldOutLabel)
                                : l10n.soldOutLabel),
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.detail.specMode == MallSpecMode.multi)
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final group in widget.detail.specSchema) ...<Widget>[
                      Text(
                        group.name,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final value in group.values)
                            ChoiceChip(
                              key: ValueKey<String>(
                                'mall_spec_option_${group.name}_$value',
                              ),
                              label: Text(value),
                              selected: _selected[group.name] == value,
                              onSelected:
                                  (matrix.optionAvailability[group
                                          .name]?[value] ??
                                      false)
                                  ? (_) => _toggleOption(group.name, value)
                                  : null,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          Row(
            children: <Widget>[
              Text(
                l10n.quantityLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                key: const ValueKey<String>('mall_spec_qty_minus'),
                onPressed: (!matrix.canBuy || _qty <= 1)
                    ? null
                    : () => setState(
                        () => _qty = clampPurchaseQty(_qty - 1, matrix.maxQty),
                      ),
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              SizedBox(
                width: 36,
                child: Text(
                  '$_qty',
                  key: const ValueKey<String>('mall_spec_qty_value'),
                  textAlign: TextAlign.center,
                  style: SolidTheme.tabularFigures(
                    TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: matrix.canBuy
                          ? tokens.textPrimary
                          : tokens.textSecondary,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey<String>('mall_spec_qty_plus'),
                onPressed: (!matrix.canBuy || _qty >= matrix.maxQty)
                    ? null
                    : () => setState(
                        () => _qty = clampPurchaseQty(_qty + 1, matrix.maxQty),
                      ),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
          if (matrix.canBuy && matrix.maxQty == maxPurchaseQty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.maxQtyLimitHint,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            key: const ValueKey<String>('mall_spec_confirm_button'),
            onPressed: matrix.canBuy
                ? () => Navigator.of(context).pop(
                    _SkuConfirmResult(
                      sku: matrix.matchedSku!,
                      qty: clampPurchaseQty(_qty, matrix.maxQty),
                      selectedSpecs: Map<String, String>.from(_selected),
                    ),
                  )
                : null,
            child: Text(switch (widget.mode) {
              _SkuSheetMode.selectSpec => l10n.specConfirmSelect,
              _SkuSheetMode.addToCart => l10n.specConfirmAddToCart,
              _SkuSheetMode.buyNow => l10n.specConfirmBuyNow,
            }),
          ),
        ],
      ),
    );
  }
}
