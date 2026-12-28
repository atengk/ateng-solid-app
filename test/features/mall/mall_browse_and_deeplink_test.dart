/// 商城公开浏览 3 页、首页橱窗、系统分享、SKU 矩阵与统一深链协调器离线测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/hooks/mall_slots.dart';
import 'package:ateng_solid_app/core/hooks/session_hooks.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/core/routing/entry_link_parser.dart';
import 'package:ateng_solid_app/features/mall/data/mall_public_models.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_category_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_product_detail_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_product_list_page.dart';
import 'package:ateng_solid_app/features/mall/platform/mall_platform_providers.dart';
import 'package:ateng_solid_app/features/mall/providers/search_history_provider.dart';
import 'package:ateng_solid_app/features/mall/utils/mall_sku_matrix.dart';
import 'package:ateng_solid_app/features/mall/widgets/mall_home_section.dart';
import 'package:ateng_solid_app/features/mall/widgets/solid_image_gallery.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:ateng_solid_app/features/member/providers/entry_link_coordinator.dart';
import 'package:ateng_solid_app/features/member/providers/tenant_boot_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';
import 'support/fake_mall_facades.dart';

Map<String, Object?> _bootJson({
  String tenantId = '10001',
  String tenantName = '测试旗舰店',
  String clientMode = 'AGGREGATED',
  bool mallEnabled = true,
}) => <String, Object?>{
  'tenantEnabled': true,
  'effectiveTenantId': tenantId,
  'tenantName': tenantName,
  'clientMode': clientMode,
  'wechatMpEnabled': false,
  'wechatAppEnabled': false,
  'appleLoginEnabled': false,
  'smsLoginEnabled': true,
  'mallEnabled': mallEnabled,
  'mockLoginEnabled': true,
  'publicTenantListEnabled': clientMode == 'AGGREGATED',
};

Map<String, Object?> _homeJson() => <String, Object?>{
  'banners': <Map<String, Object?>>[
    <String, Object?>{
      'id': 9007199254740993,
      'title': '失效轮播不可跳',
      'imageUrl': '/files/banner-none.png',
      'linkType': 'NONE',
      'linkTarget': null,
      'sort': 1,
    },
    <String, Object?>{
      'id': '9007199254740994',
      'title': '爆款直达',
      'imageUrl': '/files/banner-p.png',
      'linkType': 'PRODUCT',
      'linkTarget': '1888000000000000001',
      'sort': 2,
    },
  ],
  'featuredCategories': <Map<String, Object?>>[
    <String, Object?>{
      'id': '201',
      'parentId': '0',
      'categoryName': '数码配件',
      'iconUrl': '',
      'sort': 1,
      'children': const <Object?>[],
    },
  ],
  'recommendedProducts': <Map<String, Object?>>[
    <String, Object?>{
      'id': '1888000000000000001',
      'spuCode': 'SPU-01',
      'spuName': '钴蓝便携充电宝',
      'categoryId': '201',
      'coverUrl': '/files/p1.png',
      'minPrice': '99.00',
      'maxPrice': '129.00',
      'salesCount': 88,
      'isRecommended': 1,
    },
  ],
};

List<Map<String, Object?>> _categoryTreeJson() => <Map<String, Object?>>[
  <String, Object?>{
    'id': '201',
    'parentId': '0',
    'categoryName': '数码配件',
    'iconUrl': '',
    'sort': 1,
    'children': <Map<String, Object?>>[
      <String, Object?>{
        'id': '2011',
        'parentId': '201',
        'categoryName': '充电器',
        'iconUrl': '',
        'sort': 1,
        'children': const <Object?>[],
      },
    ],
  },
  <String, Object?>{
    'id': '202',
    'parentId': '0',
    'categoryName': '办公外设',
    'iconUrl': '',
    'sort': 2,
    'children': <Map<String, Object?>>[
      <String, Object?>{
        'id': '2021',
        'parentId': '202',
        'categoryName': '机械键盘',
        'iconUrl': '',
        'sort': 1,
        'children': const <Object?>[],
      },
    ],
  },
];

Map<String, Object?> _detailJson({String spuId = '1888000000000000001'}) =>
    <String, Object?>{
      'id': spuId,
      'spuCode': 'SPU-01',
      'spuName': '钴蓝便携充电宝',
      'subtitle': '快充双口，轻薄随行',
      'categoryId': '2011',
      'specMode': 'MULTI',
      'specSchema': <Map<String, Object?>>[
        <String, Object?>{
          'name': '颜色',
          'values': <String>['钴蓝', '石板灰'],
        },
        <String, Object?>{
          'name': '容量',
          'values': <String>['10000mAh', '20000mAh'],
        },
      ],
      'coverUrl': '/files/p1.png',
      'sliderImages': <String>['/files/p1.png', '/files/p1-side.png'],
      'detailBlocks': <Map<String, Object?>>[
        <String, Object?>{'type': 'TEXT', 'content': '支持双向 30W 快充。'},
        <String, Object?>{
          'type': 'IMAGE',
          'imageUrl': '/files/p1-detail.png',
          'caption': '接口尺寸示意',
        },
      ],
      'minPrice': '99.00',
      'maxPrice': '129.00',
      'totalStock': 12,
      'salesCount': 88,
      'skus': <Map<String, Object?>>[
        <String, Object?>{
          'id': '3001',
          'skuCode': 'SKU-1',
          'specLabel': '钴蓝 / 10000mAh',
          'specValues': <Map<String, String>>[
            <String, String>{'name': '颜色', 'value': '钴蓝'},
            <String, String>{'name': '容量', 'value': '10000mAh'},
          ],
          'price': '99.00',
          'stock': 12,
          'soldCount': 50,
          'status': 0,
        },
      ],
    };

MallShellExtension _mallRoutesExtension() => MallShellExtension(
  extraTopRoutes: <RouteBase>[
    GoRoute(
      path: AppRoutes.category,
      builder: (context, state) => const MallCategoryPage(),
    ),
    GoRoute(
      path: AppRoutes.mallProducts,
      builder: (context, state) => MallProductListPage(
        initialKeyword: state.uri.queryParameters['keyword'],
        categoryId: state.uri.queryParameters['categoryId'],
        title: state.uri.queryParameters['title'],
      ),
    ),
    GoRoute(
      path: AppRoutes.mallProductDetail,
      builder: (context, state) =>
          MallProductDetailPage(productId: state.pathParameters['id'] ?? ''),
    ),
  ],
);

final class _TestMallNavDelegate implements MallNavigationDelegate {
  const _TestMallNavDelegate();

  @override
  String? resolveProductLocation(String spuId) =>
      AppRoutes.mallProductDetailPath(spuId);

  @override
  String? resolveCategoryLocation(String categoryId) => Uri(
    path: AppRoutes.mallProducts,
    queryParameters: <String, String>{'categoryId': categoryId},
  ).toString();
}

void main() {
  group('公开模型反序列化与金额区间格式化', () {
    test('雪花 ID 转 String、空列表兜底与失效 NONE 轮播降级', () {
      final home = MallPublicHome.fromJson(_homeJson());
      expect(home.banners.length, 2);
      expect(home.banners.first.linkType, MallBannerLinkType.none);
      expect(home.banners.first.isNavigable, isFalse);
      expect(home.banners.last.linkTarget, '1888000000000000001');
      expect(home.banners.last.isNavigable, isTrue);

      final emptyDetail = MallPublicProductDetail.fromJson(<String, Object?>{
        'id': '123',
        'spuName': '空列表商品',
        'minPrice': '50',
        'maxPrice': '50.00',
        'sliderImages': null,
        'detailBlocks': null,
        'skus': null,
      });
      expect(emptyDetail.sliderImages, isEmpty);
      expect(emptyDetail.detailBlocks, isEmpty);
      expect(emptyDetail.skus, isEmpty);
      expect(formatPriceRange('50', '50.00'), '¥50.00');
      expect(formatPriceRange('99', '129.5'), '¥99.00 - ¥129.50');
    });
  });

  group('SKU 笛卡尔矩阵引擎', () {
    test('校验单/多规格匹配、停用与无库存置灰及数量钳制', () {
      final schema = <MallSpecGroup>[
        const MallSpecGroup(name: '颜色', values: <String>['钴蓝', '石板灰']),
        const MallSpecGroup(
          name: '容量',
          values: <String>['10000mAh', '20000mAh'],
        ),
      ];
      final skus = <MallPublicSku>[
        const MallPublicSku(
          id: '1',
          skuCode: 'A',
          specLabel: '钴蓝/10000mAh',
          specValues: <MallSpecValue>[
            MallSpecValue(name: '颜色', value: '钴蓝'),
            MallSpecValue(name: '容量', value: '10000mAh'),
          ],
          price: '99.00',
          stock: 150,
          status: 0,
        ),
        const MallPublicSku(
          id: '2',
          skuCode: 'B',
          specLabel: '石板灰/10000mAh',
          specValues: <MallSpecValue>[
            MallSpecValue(name: '颜色', value: '石板灰'),
            MallSpecValue(name: '容量', value: '10000mAh'),
          ],
          price: '99.00',
          stock: 0,
          status: 0,
        ),
        const MallPublicSku(
          id: '3',
          skuCode: 'C',
          specLabel: '钴蓝/20000mAh',
          specValues: <MallSpecValue>[
            MallSpecValue(name: '颜色', value: '钴蓝'),
            MallSpecValue(name: '容量', value: '20000mAh'),
          ],
          price: '129.00',
          stock: 5,
          status: 1,
        ),
      ];

      expect(clampPurchaseQty(150, 150), maxPurchaseQty);
      expect(clampPurchaseQty(1, 0), 0);
      expect(isSkuSellable(skus[0]), isTrue);
      expect(isSkuSellable(skus[1]), isFalse);
      expect(isSkuSellable(skus[2]), isFalse);

      final incomplete = computeSpecMatrixState(
        MallSpecMode.multi,
        schema,
        skus,
        const <String, String>{},
      );
      expect(incomplete.isComplete, isFalse);
      expect(incomplete.canBuy, isFalse);
      expect(incomplete.optionAvailability['颜色']?['钴蓝'], isTrue);
      expect(incomplete.optionAvailability['颜色']?['石板灰'], isFalse);
      expect(incomplete.optionAvailability['容量']?['20000mAh'], isFalse);

      final matched = computeSpecMatrixState(
        MallSpecMode.multi,
        schema,
        skus,
        const <String, String>{'颜色': '钴蓝', '容量': '10000mAh'},
      );
      expect(matched.canBuy, isTrue);
      expect(matched.matchedSku?.id, '1');
      expect(matched.maxQty, maxPurchaseQty);
    });
  });

  group('EntryLinkParser 支付回调避让与深链别名识别', () {
    test('精准避让 safepay/alipays/wxPay 且不误伤单段 /category', () {
      expect(
        EntryLinkParser.isPaymentCallbackRaw(
          '${BrandConfig.current.urlScheme}://safepay/?ret=9000',
        ),
        isTrue,
      );
      expect(
        EntryLinkParser.isPaymentCallbackRaw('alipays://platformapi'),
        isTrue,
      );
      expect(
        EntryLinkParser.isPaymentCallbackRaw('wx123456://pay/?ret=0'),
        isTrue,
      );
      expect(
        EntryLinkParser.isExternalEntryUri(Uri.parse('/category')),
        isFalse,
      );
      expect(
        EntryLinkParser.isExternalEntryUri(Uri.parse('/category/201')),
        isTrue,
      );
      final parsed = EntryLinkParser.parseUri(
        Uri.parse('/product/888?t=20002'),
        allowedDeepLinkHost: 'app.example.com',
      );
      expect(parsed.recognized, isTrue);
      expect(parsed.target?.tenantId, '20002');
      expect(parsed.target?.spuId, '888');
    });
  });

  group('搜索历史按门店隔离与去重置顶', () {
    test('最多保留 10 条且切店自动切换存储命名空间', () async {
      final kv = FakeKeyValueStore();
      final secure = FakeSecureKeyValuePort();
      var currentTenant = '10001';
      final adapter = StubHttpClientAdapter(
        (request) => StubHttpResponse.jsonEnvelope(
          data: _bootJson(tenantId: currentTenant),
        ),
      );
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          appEnvProvider.overrideWithValue(defaultTestEnv),
          targetPlatformProvider.overrideWithValue(TargetPlatform.android),
          isReleaseModeProvider.overrideWithValue(false),
          keyValueStoreProvider.overrideWithValue(kv),
          secureKeyValuePortProvider.overrideWithValue(secure),
          packageInfoFacadeProvider.overrideWithValue(
            const FakePackageInfoFacade(),
          ),
          dioHttpClientAdapterProvider.overrideWithValue(adapter),
          sessionHooksProvider.overrideWithValue(
            SessionHooksRegistry(
              cartHooks: FakeCartLifecycleHooks(),
              authBridge: FakeAuthSessionBridge(),
              appLockBridge: FakeAppLockBridge(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(tenantBootProvider.notifier).bootstrap();
      final notifier = container.read(searchHistoryProvider.notifier);
      for (var i = 1; i <= 12; i++) {
        await notifier.addKeyword('词$i');
      }
      await notifier.addKeyword('词5');
      expect(container.read(searchHistoryProvider).length, 10);
      expect(container.read(searchHistoryProvider).first, '词5');

      currentTenant = '20002';
      await container
          .read(tenantBootProvider.notifier)
          .bootstrap(tenantIdOverride: '20002');
      await notifier.reloadForCurrentTenant();
      expect(container.read(searchHistoryProvider), isEmpty);
      await notifier.addKeyword('二店专属');
      expect(container.read(searchHistoryProvider), <String>['二店专属']);

      await notifier.clear();
      expect(container.read(searchHistoryProvider), isEmpty);
      currentTenant = '10001';
      await container
          .read(tenantBootProvider.notifier)
          .bootstrap(tenantIdOverride: '10001');
      await notifier.reloadForCurrentTenant();
      expect(container.read(searchHistoryProvider).first, '词5');
    });
  });

  group('首页橱窗、浏览 3 页、分享与深链协调端到端流程', () {
    testWidgets('首页双态切换、分类联动、排序搜索、实时 SKU 刷新、画廊、分享与游客登录回跳', (tester) async {
      var mallEnabled = true;
      var skuRefreshCount = 0;
      var lastSort = '';
      final shareFacade = FakeShareFacade();

      final harness = TestAppHarness(
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: '',
          wechatUniversalLink: '',
          deepLinkHost: 'app.example.com',
        ),
        mallExtension: _mallRoutesExtension(),
        mallUiSlots: MallUiSlots(
          homeSectionBuilder: (context) => const MallHomeSection(),
        ),
        mallNavigationDelegate: const _TestMallNavDelegate(),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(
              data: _bootJson(
                tenantId: request.headers['X-Tenant-Id']?.toString() ?? '10001',
                mallEnabled: mallEnabled,
              ),
            );
          }
          if (request.path == '/app/mall/public/home') {
            return StubHttpResponse.jsonEnvelope(data: _homeJson());
          }
          if (request.path == '/app/mall/public/categories/tree') {
            return StubHttpResponse.jsonEnvelope(data: _categoryTreeJson());
          }
          if (request.path == '/app/mall/public/products/page') {
            lastSort = request.queryParameters['sort']?.toString() ?? '';
            return StubHttpResponse.jsonEnvelope(
              data: <String, Object?>{
                'records': <Map<String, Object?>>[
                  <String, Object?>{
                    'id': '1888000000000000001',
                    'spuCode': 'SPU-01',
                    'spuName': '钴蓝便携充电宝',
                    'categoryId': '2011',
                    'coverUrl': '/files/p1.png',
                    'minPrice': '99.00',
                    'maxPrice': '129.00',
                    'salesCount': 88,
                    'isRecommended': 1,
                  },
                ],
                'total': 1,
                'size': 10,
                'current': 1,
                'pages': 1,
              },
            );
          }
          if (request.path == '/app/mall/public/products/1888000000000000001') {
            return StubHttpResponse.jsonEnvelope(data: _detailJson());
          }
          if (request.path ==
              '/app/mall/public/products/1888000000000000001/skus') {
            skuRefreshCount++;
            return StubHttpResponse.jsonEnvelope(data: _detailJson()['skus']);
          }
          return StubHttpResponse.jsonEnvelope(data: null);
        }),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [shareFacadeProvider.overrideWithValue(shareFacade)],
          child: harness.wrap(const SolidApp(locale: Locale('zh'))),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 隐私同意前到达深链：暂存不跳；同意后自动重放直达商品详情。
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      container
          .read(entryLinkCoordinatorProvider.notifier)
          .enqueuePendingTarget(
            const EntryTarget(spuId: '1888000000000000001'),
          );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MallProductDetailPage), findsOneWidget);
      expect(find.text('支持双向 30W 快充。'), findsOneWidget);

      // 2. 分享按钮经 runSuspended 挂起应用锁计时并传非零锚点。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_product_share_button')),
      );
      await tester.pumpAndSettle();
      expect(shareFacade.callCount, 1);
      expect(
        shareFacade.lastPayload?.sharePositionOrigin.width,
        greaterThan(0),
      );
      expect(
        shareFacade.lastPayload?.text,
        contains('https://app.example.com/product/1888000000000000001'),
      );
      expect(container.read(appLockProvider).suspensionCount, 0);

      // 3. 点击结构化 IMAGE 块进入全屏双指缩放画廊并可关闭。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_detail_image_block_1')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SolidImageGalleryPage), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('solid_gallery_close_button')),
      );
      await tester.pumpAndSettle();

      // 4. 点加入购物车先刷 /skus 实时库存；游客确认后跳转登录并带 redirect。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_detail_add_cart_button')),
      );
      await tester.pumpAndSettle();
      expect(skuRefreshCount, 1);
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_spec_option_颜色_钴蓝')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_spec_option_容量_10000mAh')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_spec_confirm_button')),
      );
      await tester.pumpAndSettle();
      final router = container.read(appRouterProvider);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.login,
      );
      expect(
        router
            .routerDelegate
            .currentConfiguration
            .uri
            .queryParameters['redirect'],
        AppRoutes.mallProductDetailPath('1888000000000000001'),
      );

      // 5. 返回首页验证橱窗、搜索排序与历史清空。
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(MallHomeSection), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('mall_home_search_bar')),
        findsOneWidget,
      );

      // 失效轮播 NONE 点击保持首页不变。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_home_banner_0')),
      );
      await tester.pumpAndSettle();
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.home,
      );

      // 进入分类页并验证两级联动。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_home_all_categories')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MallCategoryPage), findsOneWidget);
      expect(find.text('充电器'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('mall_cat_left_202')));
      await tester.pumpAndSettle();
      expect(find.text('机械键盘'), findsOneWidget);

      // 进入搜索列表验证 4 态排序与清空历史。
      unawaited(router.push(AppRoutes.mallProducts));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('mall_search_input')),
        '充电宝',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_search_submit')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_sort_PRICE_ASC')),
      );
      await tester.pumpAndSettle();
      expect(lastSort, 'PRICE_ASC');

      await tester.enterText(
        find.byKey(const ValueKey<String>('mall_search_input')),
        '',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_search_submit')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_search_history_clear')),
      );
      await tester.pumpAndSettle();
      expect(container.read(searchHistoryProvider), isEmpty);

      // 6. 关闭商城后回退纯会员首页，且不再挂载 MallHomeSection。
      mallEnabled = false;
      await container.read(tenantBootProvider.notifier).bootstrap();
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(MallHomeSection), findsNothing);
    });

    testWidgets('STANDALONE 拒切与聚合已登录跨店确认清态直达分类', (tester) async {
      var clientMode = 'STANDALONE';
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        mallExtension: _mallRoutesExtension(),
        mallNavigationDelegate: const _TestMallNavDelegate(),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(
              data: _bootJson(
                clientMode: clientMode,
                tenantId: request.headers['X-Tenant-Id']?.toString() ?? '10001',
                mallEnabled: true,
              ),
            );
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-1',
                'expireIn': 3600,
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '测试会员',
                'phoneBound': true,
                'isNewMember': false,
              },
            );
          }
          if (request.path == '/app/member/profile') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '测试会员',
                'phoneBound': true,
                'registerChannel': 'MOCK',
                'createTime': '2026-12-28 12:00:00',
              },
            );
          }
          if (request.path == '/app/mall/public/products/page') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'records': <Object?>[],
                'total': 0,
                'size': 10,
                'current': 1,
                'pages': 0,
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: null);
        }),
      );

      await tester.pumpWidget(
        harness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SolidApp)),
      );
      final router = container.read(appRouterProvider);
      final navContext = router.routerDelegate.navigatorKey.currentContext!;

      // STANDALONE 拒绝跨店。
      final rejected = await container
          .read(entryLinkCoordinatorProvider.notifier)
          .handleTarget(
            const EntryTarget(tenantId: '20002', categoryId: '201'),
            context: navContext,
            router: router,
          );
      expect(rejected, EntryDispatchOutcome.standaloneRejected);

      // AGGREGATED 已登录弹二次确认并清态直达分类列表。
      clientMode = 'AGGREGATED';
      await container.read(tenantBootProvider.notifier).bootstrap();
      await container.read(authSessionProvider.notifier).loginByMock();
      final future = container
          .read(entryLinkCoordinatorProvider.notifier)
          .handleTarget(
            const EntryTarget(tenantId: '20002', categoryId: '201'),
            context: navContext,
            router: router,
          );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('scanner_switch_store_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('scanner_switch_store_confirm')),
      );
      await tester.pumpAndSettle();
      expect(await future, EntryDispatchOutcome.navigatedMall);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.mallProducts,
      );
    });
  });
}
