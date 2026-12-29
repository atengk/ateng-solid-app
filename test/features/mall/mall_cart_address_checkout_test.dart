/// 购物车 Tab、我的页商城入口、收货地址三级区划与双路径防跳价结算离线测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:convert';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/hooks/mall_slots.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/network/app_error_codes.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/features/mall/data/mall_trade_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_trade_models.dart';
import 'package:ateng_solid_app/features/mall/data/pca_regions.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_address_edit_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_address_list_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_cart_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_category_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_checkout_page.dart';

import 'support/test_mall_handoff_page.dart';

import 'package:ateng_solid_app/features/mall/providers/cart_provider.dart';
import 'package:ateng_solid_app/features/mall/providers/checkout_session_provider.dart';
import 'package:ateng_solid_app/features/mall/utils/checkout_flow.dart';
import 'package:ateng_solid_app/features/mall/widgets/mall_mine_section.dart';
import 'package:ateng_solid_app/features/member/data/member_models.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:ateng_solid_app/features/member/providers/tenant_boot_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

Map<String, Object?> _bootJson({
  String tenantId = '10001',
  bool mallEnabled = true,
}) => <String, Object?>{
  'tenantEnabled': true,
  'effectiveTenantId': tenantId,
  'tenantName': '测试旗舰店',
  'clientMode': 'AGGREGATED',
  'wechatMpEnabled': false,
  'wechatAppEnabled': false,
  'appleLoginEnabled': false,
  'smsLoginEnabled': true,
  'mallEnabled': mallEnabled,
  'mockLoginEnabled': true,
  'publicTenantListEnabled': true,
};

Map<String, Object?> _cartJson({
  bool includeInvalid = true,
  bool allSelected = true,
  int totalQty = 2,
  int selectedQty = 2,
  String selectedAmount = '198.00',
}) => <String, Object?>{
  'items': <Map<String, Object?>>[
    <String, Object?>{
      'id': '9007199254740993',
      'spuId': '1888000000000000001',
      'skuId': '3001',
      'spuName': '钴蓝便携充电宝',
      'specLabel': '钴蓝 / 10000mAh',
      'imageUrl': '/files/p1.png',
      'price': '99.00',
      'stock': 20,
      'qty': totalQty,
      'selected': allSelected ? 1 : 0,
      'subtotal': selectedAmount,
      'invalid': false,
    },
    if (includeInvalid)
      <String, Object?>{
        'id': '9007199254740994',
        'spuId': '1888000000000000002',
        'skuId': '3002',
        'spuName': '已下架数据线',
        'specLabel': '白色 / 1m',
        'imageUrl': '/files/p2.png',
        'price': '19.00',
        'stock': 0,
        'qty': 1,
        'selected': 0,
        'subtotal': '19.00',
        'invalid': true,
        'invalidReason': '商品已下架',
      },
  ],
  'selectedAmount': selectedAmount,
  'selectedQty': selectedQty,
  'totalQty': totalQty,
  'allSelected': allSelected,
};

Map<String, Object?> _addressJson({
  String id = '5001',
  String receiverName = '张三',
  String receiverPhone = '13800138000',
  int isDefault = 1,
  String provinceCode = '310000',
  String cityCode = '310100',
  String districtCode = '310115',
}) => <String, Object?>{
  'id': id,
  'receiverName': receiverName,
  'receiverPhone': receiverPhone,
  'provinceName': '上海市',
  'provinceCode': provinceCode,
  'cityName': '上海市',
  'cityCode': cityCode,
  'districtName': '浦东新区',
  'districtCode': districtCode,
  'detailAddress': '世纪大道 1 号',
  'isDefault': isDefault,
};

Map<String, Object?> _previewJson({
  String source = 'CART',
  String payAmount = '198.00',
  bool mockPayEnabled = true,
  bool payAvailable = true,
}) => <String, Object?>{
  'source': source,
  'items': <Map<String, Object?>>[
    <String, Object?>{
      'id': '7001',
      'spuId': '1888000000000000001',
      'skuId': '3001',
      'spuName': '钴蓝便携充电宝',
      'specLabel': '钴蓝 / 10000mAh',
      'imageUrl': '/files/p1.png',
      'unitPrice': '99.00',
      'qty': 2,
      'subtotal': payAmount,
    },
  ],
  'goodsAmount': payAmount,
  'freightAmount': '0.00',
  'payAmount': payAmount,
  'totalQty': 2,
  'payAvailable': payAvailable,
  'mockPayEnabled': mockPayEnabled,
  'availablePayChannels': <String>['WECHAT_PAY', 'ALIPAY', 'MOCK'],
};

Map<String, Object?> _orderJson({
  String orderNo = 'ORD202612280001',
  String status = 'PENDING_PAY',
  String payAmount = '198.00',
}) => <String, Object?>{
  'id': '8001',
  'orderNo': orderNo,
  'status': status,
  'afterSaleStatus': 'NONE',
  'goodsAmount': payAmount,
  'freightAmount': '0.00',
  'payAmount': payAmount,
  'receiverName': '张三',
  'receiverPhone': '13800138000',
  'receiverRegion': '上海市 上海市 浦东新区',
  'receiverAddress': '世纪大道 1 号',
  'expireTime': '2026-12-28 23:59:59',
  'createTime': '2026-12-28 12:00:00',
  'payAvailable': true,
  'mockPayEnabled': true,
  'availablePayChannels': <String>['WECHAT_PAY', 'ALIPAY', 'MOCK'],
  'items': _previewJson(payAmount: payAmount)['items'],
};

MallShellExtension _mallShellExtension() => MallShellExtension(
  categoryBranch: StatefulShellBranch(
    navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'testCategoryNav'),
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.category,
        builder: (context, state) => const MallCategoryPage(),
      ),
    ],
  ),
  cartBranch: StatefulShellBranch(
    navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'testCartNav'),
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const MallCartPage(),
      ),
    ],
  ),
  extraTopRoutes: <RouteBase>[
    GoRoute(
      path: AppRoutes.mallAddresses,
      builder: (context, state) => MallAddressListPage(
        selectMode: state.uri.queryParameters['select'] == '1',
        selectedId: state.uri.queryParameters['selectedId'],
      ),
    ),
    GoRoute(
      path: AppRoutes.mallAddressEdit,
      builder: (context, state) => MallAddressEditPage(
        addressId: state.uri.queryParameters['id'],
        selectAfterSave: state.uri.queryParameters['select'] == '1',
      ),
    ),
    GoRoute(
      path: AppRoutes.mallCheckout,
      builder: (context, state) => MallCheckoutPage(
        source: MallOrderSource.fromRaw(state.uri.queryParameters['source']),
        skuId: state.uri.queryParameters['skuId'],
        qty: int.tryParse(state.uri.queryParameters['qty'] ?? ''),
      ),
    ),
    GoRoute(
      path: AppRoutes.mallCashier,
      builder: (context, state) => TestMallHandoffPage(
        titleBuilder: (l10n) => l10n.cashierTitle,
        referenceNo: state.pathParameters['orderNo'],
      ),
    ),
    GoRoute(
      path: AppRoutes.mallOrders,
      builder: (context, state) => TestMallHandoffPage(
        titleBuilder: (l10n) => l10n.mineOrdersTitle,
        referenceNo: state.uri.queryParameters['status'],
      ),
    ),
    GoRoute(
      path: AppRoutes.mallAfterSales,
      builder: (context, state) =>
          TestMallHandoffPage(titleBuilder: (l10n) => l10n.afterSaleListTitle),
    ),
  ],
);

void main() {
  group('11 项交易契约模型、DELETE Body 与纯本地三级区划工具', () {
    test('模型反序列化保留雪花 ID 字符串与可用通道，DELETE 购物车传递 JSON Body skuIds', () async {
      StubHttpRequest? capturedDelete;
      final adapter = StubHttpClientAdapter((request) {
        if (request.method == 'DELETE' &&
            request.path == '/app/mall/cart/items') {
          capturedDelete = request;
          return StubHttpResponse.jsonEnvelope(
            data: _cartJson(includeInvalid: false),
          );
        }
        if (request.path == '/app/mall/orders/preview') {
          return StubHttpResponse.jsonEnvelope(data: _previewJson());
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      final client = ApiClient(
        env: defaultTestEnv,
        platform: TargetPlatform.android,
        isReleaseMode: false,
        tokenStorage: _buildMemoryTokenStorage('tok-1'),
        packageInfoFacade: const FakePackageInfoFacade(),
        tenantIdProvider: () => '10001',
        acceptLanguageProvider: () => 'zh-CN',
        httpClientAdapter: adapter,
      );
      final api = MallTradeApi(client);

      final cart = await api.deleteCartItems(const <String>['3002']);
      expect(cart.validItems.first.id, '9007199254740993');
      expect(cart.validItems.first.selected, isTrue);
      expect(capturedDelete?.method, 'DELETE');
      final body = capturedDelete?.data is String
          ? jsonDecode(capturedDelete!.data as String)
          : capturedDelete?.data;
      expect(body, <String, Object?>{
        'skuIds': <String>['3002'],
      });

      final preview = await api.previewOrder(source: MallOrderSource.directBuy);
      expect(preview.availablePayChannels, <String>[
        'WECHAT_PAY',
        'ALIPAY',
        'MOCK',
      ]);
      expect(preview.mockPayEnabled, isTrue);
      expect(preview.payAvailable, isTrue);

      final addr = MallAddress.fromJson(_addressJson());
      expect(addr.isDefault, isTrue);
      expect(addr.fullRegionText, '上海市 浦东新区');
      expect(
        formatDeduplicatedRegion(province: '浙江省', city: '杭州市', district: '西湖区'),
        '浙江省 杭州市 西湖区',
      );
      expect(formatOrderRegionText('北京市北京市朝阳区'), '北京市朝阳区');
      expect(formatOrderRegionText('北京市 北京市 朝阳区'), '北京市 朝阳区');
      expect(formatOrderRegionText('浙江省杭州市西湖区'), '浙江省杭州市西湖区');
    });

    test('34 省级行政区完整覆盖、名称模糊反查与结算辅助工具校验', () {
      expect(pcaRegions.length, 34);
      final codes = findRegionCodesByNames('广东省', '深圳市', '南山区');
      expect(codes.provinceCode, '440000');
      expect(codes.cityCode, '440300');
      expect(codes.districtCode, '440305');

      final tokenA = generateClientOrderToken();
      final tokenB = generateClientOrderToken();
      expect(tokenA.length, lessThanOrEqualTo(64));
      expect(tokenA, isNot(tokenB));

      expect(isValidChinaMobile('13800138000'), isTrue);
      expect(isValidChinaMobile('12800138000'), isFalse);
      expect(isValidChinaMobile('13800138'), isFalse);

      final a1 = MallAddress.fromJson(_addressJson(id: '1', isDefault: 0));
      final a2 = MallAddress.fromJson(_addressJson(id: '2', isDefault: 1));
      final a3 = MallAddress.fromJson(_addressJson(id: '3', isDefault: 0));
      expect(
        pickDefaultAddress(<MallAddress>[a1, a2, a3], preferredId: '3')?.id,
        '3',
      );
      expect(pickDefaultAddress(<MallAddress>[a1, a2, a3])?.id, '2');
      expect(pickDefaultAddress(<MallAddress>[a1, a3])?.id, '1');
    });
  });

  group('购物车 Tab、我的页商城入口、地址管理与双路径防跳价结算 Widget 闭环', () {
    testWidgets('游客温和引导、登录后 4 时机同步与角标、失效清理、我的页入口及 128001 清零', (tester) async {
      var mallEnabled = true;
      var cartFetchCount = 0;
      var clearInvalidCalled = false;
      var selectAllPassed = false;
      var throw128001OnCart = false;

      final harness = TestAppHarness(
        useRealCartHooks: true,
        useRealAuthBridge: true,
        mallExtension: _mallShellExtension(),
        mallUiSlots: MallUiSlots(
          mineSectionBuilder: (context) => const MallMineSection(),
        ),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(
              data: _bootJson(
                tenantId: request.headers['X-Tenant-Id']?.toString() ?? '10001',
                mallEnabled: mallEnabled,
              ),
            );
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-cart',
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
          if (request.path == '/app/mall/cart' && request.method == 'GET') {
            cartFetchCount++;
            if (throw128001OnCart) {
              mallEnabled = false;
              return StubHttpResponse.jsonEnvelope(
                code: AppErrorCodes.mallPackageNotGranted,
                msg: '门店未开通商城',
              );
            }
            return StubHttpResponse.jsonEnvelope(
              data: _cartJson(includeInvalid: !clearInvalidCalled),
            );
          }
          if (request.path == '/app/mall/cart/items' &&
              request.method == 'PUT') {
            final map = request.data as Map<String, Object?>?;
            if (map?['selectAll'] != null) {
              selectAllPassed = true;
            }
            return StubHttpResponse.jsonEnvelope(
              data: _cartJson(
                includeInvalid: !clearInvalidCalled,
                allSelected: (map?['selectAll'] as bool?) ?? true,
              ),
            );
          }
          if (request.path == '/app/mall/cart/items' &&
              request.method == 'DELETE') {
            clearInvalidCalled = true;
            return StubHttpResponse.jsonEnvelope(
              data: _cartJson(includeInvalid: false),
            );
          }
          return StubHttpResponse.jsonEnvelope(data: null);
        }),
      );

      await tester.pumpWidget(
        harness.wrap(
          const SolidApp(locale: Locale('zh')),
          extraOverrides: [
            mallSessionBootstrapProvider.overrideWith((ref) {
              ref.read(cartProvider.notifier);
            }),
          ],
        ),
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

      // 1. 游客点击「我的」可见订单快捷卡与收货地址入口，点击跳转登录并带 redirect。
      router.go(AppRoutes.mine);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('mall_mine_orders_card')),
        findsOneWidget,
      );
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('mall_mine_addresses_tile')),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.login);
      expect(
        router.state.uri.queryParameters['redirect'],
        AppRoutes.mallAddresses,
      );

      // 2. 游客点击购物车 Tab 温和留驻展示引导卡（严禁强弹离开）。
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('mall_cart_guest_card')),
        findsOneWidget,
      );
      expect(router.state.uri.path, AppRoutes.cart);

      // 3. 登录成功后自动拉取购物车并更新底栏角标。
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await tester.pumpAndSettle();
      expect(cartFetchCount, greaterThanOrEqualTo(1));
      expect(container.read(sessionHooksProvider).cartBadgeListenable.value, 2);
      expect(
        find.byKey(const ValueKey<String>('mall_cart_invalid_section')),
        findsOneWidget,
      );

      // 4. 全选与一键清理失效商品。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_cart_select_all')),
      );
      await tester.pumpAndSettle();
      expect(selectAllPassed, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('mall_cart_clear_invalid')),
      );
      await tester.pumpAndSettle();
      expect(clearInvalidCalled, isTrue);
      expect(
        find.byKey(const ValueKey<String>('mall_cart_invalid_section')),
        findsNothing,
      );

      // 5. 切店触发立即清零购物车缓存与角标。
      await settleAsyncAction(
        tester,
        container
            .read(tenantBootProvider.notifier)
            .switchStore(
              const TenantSummary(
                tenantId: '20002',
                tenantCode: '',
                tenantName: '二店',
              ),
            ),
      );
      await tester.pumpAndSettle();
      expect(container.read(sessionHooksProvider).cartBadgeListenable.value, 0);

      // 6. 命中 128001 后自动降级纯会员态并隐藏「我的」页商城入口。
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await tester.pumpAndSettle();
      throw128001OnCart = true;
      await settleAsyncAction(
        tester,
        container.read(cartProvider.notifier).fetchCart(silentError: true),
      );
      await tester.pumpAndSettle();
      expect(container.read(sessionHooksProvider).cartBadgeListenable.value, 0);
      router.go(AppRoutes.mine);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('mall_mine_orders_card')),
        findsNothing,
      );
    });

    testWidgets('收货地址三级区划联动与单次消费选址回传', (tester) async {
      final addresses = <Map<String, Object?>>[
        _addressJson(id: '5001', receiverName: '张三', isDefault: 1),
      ];
      Map<String, Object?>? savedPayload;

      final harness = TestAppHarness(
        useRealCartHooks: true,
        useRealAuthBridge: true,
        mallExtension: _mallShellExtension(),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootJson());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-addr',
                'expireIn': 3600,
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '地址测试',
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
                'nickname': '地址测试',
                'phoneBound': true,
                'registerChannel': 'MOCK',
                'createTime': '2026-12-28 12:00:00',
              },
            );
          }
          if (request.path == '/app/mall/cart') {
            return StubHttpResponse.jsonEnvelope(
              data: _cartJson(includeInvalid: false),
            );
          }
          if (request.path == '/app/mall/addresses' &&
              request.method == 'GET') {
            return StubHttpResponse.jsonEnvelope(data: addresses);
          }
          if (request.path == '/app/mall/addresses' &&
              request.method == 'POST') {
            savedPayload = request.data as Map<String, Object?>?;
            final created = _addressJson(
              id: '5002',
              receiverName: savedPayload?['receiverName']?.toString() ?? '李四',
              receiverPhone:
                  savedPayload?['receiverPhone']?.toString() ?? '13900139000',
              isDefault: 0,
            );
            addresses.add(created);
            return StubHttpResponse.jsonEnvelope(data: created);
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
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      final router = container.read(appRouterProvider);
      router.go(AppRoutes.mallAddressEdit);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('mall_address_receiver_input')),
        '李四',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('mall_address_phone_input')),
        '13900139000',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_address_region_tile')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('pca_picker_confirm')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('mall_address_detail_input')),
        '东长安街 1 号',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_address_save_button')),
      );
      await tester.pumpAndSettle();
      expect(savedPayload?['provinceCode'], '110000');
      expect(savedPayload?['receiverPhone'], '13900139000');

      // 选址单次消费验证。
      final chosen = MallAddress.fromJson(_addressJson(id: '5001'));
      container
          .read(selectedCheckoutAddressProvider.notifier)
          .setSelected(chosen);
      expect(
        container
            .read(selectedCheckoutAddressProvider.notifier)
            .consumeSelected()
            ?.id,
        '5001',
      );
      expect(
        container
            .read(selectedCheckoutAddressProvider.notifier)
            .consumeSelected(),
        isNull,
      );
    });

    testWidgets('结算确认页双路径与 128023 跳价刷新令牌、128024 防重引导及成功直跳收银台', (tester) async {
      var createStep = 0;
      var previewPrice = '198.00';
      var previewCount = 0;
      final tokens = <String>[];

      final harness = TestAppHarness(
        useRealCartHooks: true,
        useRealAuthBridge: true,
        mallExtension: _mallShellExtension(),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootJson());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-chk',
                'expireIn': 3600,
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '结算会员',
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
                'nickname': '结算会员',
                'phoneBound': true,
                'registerChannel': 'MOCK',
                'createTime': '2026-12-28 12:00:00',
              },
            );
          }
          if (request.path == '/app/mall/cart') {
            return StubHttpResponse.jsonEnvelope(
              data: _cartJson(includeInvalid: false),
            );
          }
          if (request.path == '/app/mall/addresses') {
            return StubHttpResponse.jsonEnvelope(
              data: <Map<String, Object?>>[_addressJson()],
            );
          }
          if (request.path == '/app/mall/orders/preview') {
            previewCount++;
            final body = request.data as Map<String, Object?>?;
            return StubHttpResponse.jsonEnvelope(
              data: _previewJson(
                source: body?['source']?.toString() ?? 'CART',
                payAmount: previewPrice,
              ),
            );
          }
          if (request.path == '/app/mall/orders' && request.method == 'POST') {
            final body = request.data as Map<String, Object?>?;
            final token = body?['clientOrderToken']?.toString() ?? '';
            tokens.add(token);
            createStep++;
            if (createStep == 1) {
              previewPrice = '208.00';
              return StubHttpResponse.jsonEnvelope(
                code: AppErrorCodes.mallOrderPriceChanged,
                msg: '价格变动',
              );
            }
            if (createStep == 2) {
              return StubHttpResponse.jsonEnvelope(
                code: AppErrorCodes.mallOrderDuplicateSubmit,
                msg: '重复提交',
              );
            }
            return StubHttpResponse.jsonEnvelope(
              data: _orderJson(
                orderNo: 'ORD202612289999',
                payAmount: previewPrice,
              ),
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
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      final router = container.read(appRouterProvider);
      router.go('${AppRoutes.mallCheckout}?source=DIRECT_BUY&skuId=3001&qty=2');
      await tester.pumpAndSettle();

      // 1. 首次提交命中 128023：弹窗确认后刷新新令牌并重调 preview。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_checkout_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('checkout_price_changed_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('checkout_price_changed_confirm')),
      );
      await tester.pumpAndSettle();
      expect(previewCount, 2);

      // 2. 二次提交命中 128024：弹窗可引导跳订单列表。
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_checkout_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(tokens.length, 2);
      expect(tokens[0], isNot(tokens[1]));
      expect(
        find.byKey(const ValueKey<String>('checkout_duplicate_submit_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('checkout_go_orders_button')),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.mallOrders);

      // 3. 重新进入 CART 模式正常成单并直跳收银台过渡页。
      router.go('${AppRoutes.mallCheckout}?source=CART');
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_checkout_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(
        router.state.uri.path,
        AppRoutes.mallCashierPath('ORD202612289999'),
      );
      expect(
        find.byKey(const ValueKey<String>('mall_order_handoff_no')),
        findsOneWidget,
      );
    });
  });
}

SecureTokenStorage _buildMemoryTokenStorage(String token) {
  final fakeStore = FakeSecureKeyValuePort();
  final kv = FakeKeyValueStore();
  kv.data[BrandConfig.current.storageKey('first_launch_completed')] = true;
  fakeStore.data[BrandConfig.current.storageKey('auth_token')] = token;
  return SecureTokenStorage(
    secureStore: fakeStore,
    preferences: AppPreferences(store: kv),
  );
}
