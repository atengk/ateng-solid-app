/// 商城首页橱窗组件（通过 `mallUiSlotsProvider` 注入首页主体，保留顶部门店/扫码栏）。
///
/// 包含四个结构区块：
/// 1. 胶囊搜索入口（`mall_home_search_bar`）；
/// 2. 轮播图 `PageView`（服务端降级为 `NONE` 的失效目标禁止跳转）；
/// 3. 精选分类快捷宫格与“全部分类”入口（`mall_home_all_categories`）；
/// 4. 推荐商品双列网格与下拉刷新。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../data/mall_public_models.dart';
import '../l10n/mall_l10n.dart';
import '../providers/mall_browse_providers.dart';
import 'mall_product_card.dart';

/// 首页商城橱窗主体视图。
class MallHomeSection extends ConsumerStatefulWidget {
  /// 构造首页商城橱窗组件。
  const MallHomeSection({super.key});

  @override
  ConsumerState<MallHomeSection> createState() => _MallHomeSectionState();
}

class _MallHomeSectionState extends ConsumerState<MallHomeSection> {
  final PageController _bannerController = PageController();
  int _activeBannerIndex = 0;

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  void _openBanner(MallPublicBanner banner) {
    if (!banner.isNavigable) {
      return;
    }
    final target = banner.linkTarget!.trim();
    switch (banner.linkType) {
      case MallBannerLinkType.product:
        unawaited(context.push(AppRoutes.mallProductDetailPath(target)));
      case MallBannerLinkType.category:
        final location = Uri(
          path: AppRoutes.mallProducts,
          queryParameters: <String, String>{'categoryId': target},
        ).toString();
        unawaited(context.push(location));
      case MallBannerLinkType.none:
        break;
    }
  }

  void _openCategoryProducts(MallPublicCategory category) {
    final location = Uri(
      path: AppRoutes.mallProducts,
      queryParameters: <String, String>{
        'categoryId': category.id,
        if (category.categoryName.isNotEmpty) 'title': category.categoryName,
      },
    ).toString();
    unawaited(context.push(location));
  }

  Future<void> _onRefresh() async {
    ref.invalidate(mallHomeProvider);
    try {
      await ref.read(mallHomeProvider.future);
    } catch (_) {
      // 错误态由 AsyncValue 分支统一呈现，避免 RefreshIndicator 抛未捕获异常。
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final homeAsync = ref.watch(mallHomeProvider);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            sliver: SliverToBoxAdapter(
              child: _SearchCapsule(
                key: const ValueKey<String>('mall_home_search_bar'),
                hint: l10n.homeSearchHint,
                onTap: () => unawaited(context.push(AppRoutes.mallProducts)),
              ),
            ),
          ),
          ...homeAsync.when(
            loading: () => <Widget>[
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, stackTrace) => <Widget>[
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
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
                        const SizedBox(height: 12),
                        Text(
                          l10n.homeLoadFailed,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: tokens.textSecondary),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.tonal(
                          onPressed: () => ref.invalidate(mallHomeProvider),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            data: (home) => _buildContentSlivers(
              context: context,
              home: home,
              baseUrl: baseUrl,
              l10n: l10n,
              tokens: tokens,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  List<Widget> _buildContentSlivers({
    required BuildContext context,
    required MallPublicHome home,
    required String baseUrl,
    required MallL10n l10n,
    required SolidThemeTokens tokens,
  }) {
    final isEmpty =
        home.banners.isEmpty &&
        home.featuredCategories.isEmpty &&
        home.recommendedProducts.isEmpty;
    if (isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.storefront_outlined,
                  size: 40,
                  color: tokens.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.homeEmpty,
                  style: TextStyle(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final safeBannerIndex = home.banners.isEmpty
        ? 0
        : _activeBannerIndex.clamp(0, home.banners.length - 1);

    return <Widget>[
      if (home.banners.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          sliver: SliverToBoxAdapter(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 164,
                child: Stack(
                  children: <Widget>[
                    PageView.builder(
                      key: const ValueKey<String>('mall_home_banner_view'),
                      controller: _bannerController,
                      itemCount: home.banners.length,
                      onPageChanged: (index) =>
                          setState(() => _activeBannerIndex = index),
                      itemBuilder: (context, index) {
                        final banner = home.banners[index];
                        return GestureDetector(
                          key: ValueKey<String>('mall_home_banner_$index'),
                          onTap: banner.isNavigable
                              ? () => _openBanner(banner)
                              : null,
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              SolidNetworkImage(
                                url: banner.imageUrl,
                                baseUrl: baseUrl,
                                fit: BoxFit.cover,
                                memCacheWidth: 960,
                              ),
                              if (banner.title.isNotEmpty)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      16,
                                      12,
                                      10,
                                    ),
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: <Color>[
                                          Colors.transparent,
                                          Color(0x99000000),
                                        ],
                                      ),
                                    ),
                                    child: Text(
                                      banner.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (home.banners.length > 1)
                      Positioned(
                        right: 12,
                        bottom: 10,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (var i = 0; i < home.banners.length; i++)
                              Container(
                                width: i == safeBannerIndex ? 14 : 6,
                                height: 6,
                                margin: const EdgeInsets.only(left: 4),
                                decoration: BoxDecoration(
                                  color: i == safeBannerIndex
                                      ? Colors.white
                                      : const Color(0x80FFFFFF),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      if (home.featuredCategories.isNotEmpty) ...<Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 10, 6),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.homeCategoriesTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey<String>('mall_home_all_categories'),
                  onPressed: () => unawaited(context.push(AppRoutes.category)),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: Text(l10n.homeAllCategories),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 12,
                  children: <Widget>[
                    for (final category in home.featuredCategories.take(8))
                      SizedBox(
                        width: 72,
                        child: InkWell(
                          key: ValueKey<String>('mall_home_cat_${category.id}'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _openCategoryProducts(category),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: category.iconUrl.isNotEmpty
                                      ? SolidNetworkImage(
                                          url: category.iconUrl,
                                          baseUrl: baseUrl,
                                          width: 44,
                                          height: 44,
                                          memCacheWidth: 160,
                                        )
                                      : Container(
                                          width: 44,
                                          height: 44,
                                          color: tokens.primarySoft,
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.category_outlined,
                                            size: 20,
                                            color: tokens.primary,
                                          ),
                                        ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  category.categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
      if (home.recommendedProducts.isNotEmpty) ...<Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          sliver: SliverToBoxAdapter(
            child: Text(
              l10n.homeRecommendedTitle,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 256,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final product = home.recommendedProducts[index];
              return MallProductCard(
                key: ValueKey<String>('mall_home_product_${product.id}'),
                product: product,
                baseUrl: baseUrl,
                onTap: () => unawaited(
                  context.push(AppRoutes.mallProductDetailPath(product.id)),
                ),
              );
            }, childCount: home.recommendedProducts.length),
          ),
        ),
      ],
    ];
  }
}

class _SearchCapsule extends StatelessWidget {
  const _SearchCapsule({super.key, required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Material(
      color: tokens.bgSurface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.search_rounded, size: 20, color: tokens.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, color: tokens.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
