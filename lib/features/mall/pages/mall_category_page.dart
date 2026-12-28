/// 两级联动商品分类浏览页面（路由：`/category`，游客与会员共用）。
///
/// 左侧展示启用态一级分类导航栏，右侧联动展示“查看全部商品”及二级分类宫格；
/// 监听 [mallCategoriesProvider] 在切店时自动重拉，支持下拉刷新。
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

/// 商品分类两级联动页面。
class MallCategoryPage extends ConsumerStatefulWidget {
  /// 构造分类浏览页面。
  const MallCategoryPage({super.key});

  @override
  ConsumerState<MallCategoryPage> createState() => _MallCategoryPageState();
}

class _MallCategoryPageState extends ConsumerState<MallCategoryPage> {
  String? _selectedParentId;

  Future<void> _onRefresh() async {
    ref.invalidate(mallCategoriesProvider);
    try {
      await ref.read(mallCategoriesProvider.future);
    } catch (_) {
      // 异常态由 AsyncValue.error 统一渲染。
    }
  }

  void _openProductList(MallPublicCategory category) {
    final location = Uri(
      path: AppRoutes.mallProducts,
      queryParameters: <String, String>{
        'categoryId': category.id,
        if (category.categoryName.isNotEmpty) 'title': category.categoryName,
      },
    ).toString();
    unawaited(context.push(location));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final categoriesAsync = ref.watch(mallCategoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoryTitle)),
      body: SafeArea(
        child: categoriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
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
                    l10n.categoryLoadFailed,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.tonal(
                    onPressed: () => ref.invalidate(mallCategoriesProvider),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (categories) {
            if (categories.isEmpty) {
              return RefreshIndicator(
                onRefresh: _onRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: <Widget>[
                    SizedBox(
                      height: 360,
                      child: Center(
                        child: Text(
                          l10n.categoryEmpty,
                          style: TextStyle(color: tokens.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            final activeCategory = categories.firstWhere(
              (item) => item.id == _selectedParentId,
              orElse: () => categories.first,
            );

            return Row(
              children: <Widget>[
                Container(
                  width: 104,
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    border: Border(right: BorderSide(color: tokens.border)),
                  ),
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final item = categories[index];
                      final selected = item.id == activeCategory.id;
                      return InkWell(
                        key: ValueKey<String>('mall_cat_left_${item.id}'),
                        onTap: () =>
                            setState(() => _selectedParentId = item.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? tokens.primarySoft
                                : Colors.transparent,
                            border: Border(
                              left: BorderSide(
                                width: 3,
                                color: selected
                                    ? tokens.primary
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Text(
                            item.categoryName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? tokens.primary
                                  : tokens.textPrimary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _onRefresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(14),
                      children: <Widget>[
                        Card(
                          child: ListTile(
                            key: ValueKey<String>(
                              'mall_cat_view_all_${activeCategory.id}',
                            ),
                            title: Text(
                              activeCategory.categoryName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              l10n.categoryViewAll,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.primary,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _openProductList(activeCategory),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (activeCategory.children.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Text(
                              l10n.categoryNoChildren,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.textSecondary,
                              ),
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: activeCategory.children.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 10,
                                  mainAxisExtent: 98,
                                ),
                            itemBuilder: (context, index) {
                              final child = activeCategory.children[index];
                              return InkWell(
                                key: ValueKey<String>(
                                  'mall_cat_child_${child.id}',
                                ),
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _openProductList(child),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: child.iconUrl.isNotEmpty
                                          ? SolidNetworkImage(
                                              url: child.iconUrl,
                                              baseUrl: baseUrl,
                                              width: 56,
                                              height: 56,
                                              memCacheWidth: 200,
                                            )
                                          : Container(
                                              width: 56,
                                              height: 56,
                                              color: tokens.primarySoft,
                                              alignment: Alignment.center,
                                              child: Icon(
                                                Icons.grid_view_rounded,
                                                size: 22,
                                                color: tokens.primary,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      child.categoryName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
