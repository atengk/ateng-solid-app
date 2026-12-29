/// `Spec 12C` 跨切片端到端离线整合测试（直接复用生产级 `buildMallProviderOverrides` 装配）。
///
/// 覆盖五项跨模块核心不变量：
/// 1. `4 Tab ⇄ 2 Tab` 动态切换与 `128001` 套餐降级清角标及纯会员首页回落；
/// 2. 游客点击「我的」页订单入口经登录守卫后原路返回 `/mall/orders`；
/// 3. 深链/扫码跨店切店二次确认清态、关应用锁、清购物车并直达目标商品页；
/// 4. 商品原生分享（含 iPad 锚点）与支付宝外跳期间 `runSuspended` 挂起 `45s` 零误锁；
/// 5. 深浅色主题三态与自治 `mall_l10n.dart` 中英文双语实时切换。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/mall_wiring.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/hooks/session_hooks.dart';
import 'package:ateng_solid_app/core/network/app_error_codes.dart';
import 'package:ateng_solid_app/core/platform/permission_service.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/features/mall/platform/alipay_facade.dart';
import 'package:ateng_solid_app/features/mall/platform/mall_platform_providers.dart';
import 'package:ateng_solid_app/features/mall/platform/share_facade.dart';
import 'package:ateng_solid_app/features/mall/providers/cart_provider.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:ateng_solid_app/features/member/providers/preferences_provider.dart';
import 'package:ateng_solid_app/features/member/providers/tenant_boot_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';
import 'support/fake_mall_facades.dart';

const String _sampleSpuId = '1888000000000000001';
const String _sampleOrderNo = 'ORD202612280001';

Map<String, Object?> _bootJson({
  String tenantId = '10001',
  String tenantName = '旗舰测试店',
  bool mallEnabled = true,
}) => <String, Object?>{
  'tenantEnabled': true,
  'effectiveTenantId': tenantId,
  'tenantName': tenantName,
  'clientMode': 'AGGREGATED',
  'wechatMpEnabled': false,
  'wechatAppEnabled': true,
  'appleLoginEnabled': false,
  'smsLoginEnabled': true,
  'mallEnabled': mallEnabled,
  'mockLoginEnabled': true,
  'publicTenantListEnabled': true,
};

Map<String, Object?> _loginJson({String token = 'tok-mall-int'}) =>
    <String, Object?>{
      'tokenName': 'satoken-app',
      'tokenValue': token,
      'expireIn': 3600,
      'memberId': '50001',
      'memberNo': 'M50001',
      'nickname': '商城整合员',
      'phoneBound': false,
      'isNewMember': false,
    };

Map<String, Object?> _profileJson() => const <String, Object?>{
  'memberId': '50001',
  'memberNo': 'M50001',
  'nickname': '商城整合员',
  'gender': 2,
  'phoneBound': false,
  'registerChannel': 'MOCK',
  'createTime': '2026-12-28 12:00:00',
};

Map<String, Object?> _homeJson() => const <String, Object?>{
  'banners': <Map<String, Object?>>[],
  'featuredCategories': <Map<String, Object?>>[
    <String, Object?>{
      'id': '2001',
      'parentId': '0',
      'categoryName': '数码配件',
      'iconUrl': '',
      'sort': 1,
      'children': <Map<String, Object?>>[],
    },
  ],
  'recommendedProducts': <Map<String, Object?>>[
    <String, Object?>{
      'id': _sampleSpuId,
      'spuCode': 'SPU001',
      'spuName': '钴蓝便携充电宝',
      'subtitle': '20W 快充',
      'categoryId': '2001',
      'coverUrl': '',
      'minPrice': '99.00',
      'maxPrice': '129.00',
      'salesCount': 42,
      'isRecommended': 1,
    },
  ],
};

Map<String, Object?> _productDetailJson() => const <String, Object?>{
  'id': _sampleSpuId,
  'spuCode': 'SPU001',
  'spuName': '钴蓝便携充电宝',
  'subtitle': '20W 快充',
  'categoryId': '2001',
  'specMode': 'SINGLE',
  'specSchema': <Map<String, Object?>>[],
  'coverUrl': '',
  'sliderImages': <String>[],
  'detailBlocks': <Map<String, Object?>>[
    <String, Object?>{'type': 'TEXT', 'content': '双口快充安全电芯'},
  ],
  'minPrice': '99.00',
  'maxPrice': '99.00',
  'totalStock': 20,
  'salesCount': 42,
  'skus': <Map<String, Object?>>[
    <String, Object?>{
      'id': '3001',
      'skuCode': 'SKU001',
      'specLabel': '默认规格',
      'specValues': <Map<String, Object?>>[],
      'price': '99.00',
      'stock': 20,
      'soldCount': 42,
      'imageUrl': '',
      'status': 1,
    },
  ],
};

Map<String, Object?> _cartJson({int totalQty = 2}) => <String, Object?>{
  'items': <Map<String, Object?>>[
    <String, Object?>{
      'id': '9001',
      'spuId': _sampleSpuId,
      'skuId': '3001',
      'spuName': '钴蓝便携充电宝',
      'specLabel': '默认规格',
      'imageUrl': '',
      'price': '99.00',
      'stock': 20,
      'qty': totalQty,
      'selected': 1,
      'subtotal': '198.00',
      'invalid': false,
    },
  ],
  'selectedAmount': '198.00',
  'selectedQty': totalQty,
  'totalQty': totalQty,
  'allSelected': true,
};

Map<String, Object?> _orderJson({String status = 'PENDING_PAY'}) =>
    <String, Object?>{
      'id': '8001',
      'orderNo': _sampleOrderNo,
      'status': status,
      'afterSaleStatus': 'NONE',
      'goodsAmount': '198.00',
      'freightAmount': '0.00',
      'payAmount': '198.00',
      'receiverName': '张三',
      'receiverPhone': '13800138000',
      'receiverRegion': '上海市 上海市 浦东新区',
      'receiverAddress': '世纪大道 1 号',
      'expireTime': '2026-12-28 23:59:59',
      'createTime': '2026-12-28 12:00:00',
      'payAvailable': true,
      'mockPayEnabled': true,
      'availablePayChannels': const <String>['WECHAT_PAY', 'ALIPAY', 'MOCK'],
      'items': const <Map<String, Object?>>[
        <String, Object?>{
          'id': '7001',
          'spuId': _sampleSpuId,
          'skuId': '3001',
          'spuName': '钴蓝便携充电宝',
          'specLabel': '默认规格',
          'imageUrl': '',
          'unitPrice': '99.00',
          'qty': 2,
          'subtotal': '198.00',
        },
      ],
    };

Map<String, Object?> _ordersPageJson() => <String, Object?>{
  'records': <Map<String, Object?>>[_orderJson()],
  'total': 1,
  'size': 10,
  'current': 1,
  'pages': 1,
};

final class _LifecycleShareFacade implements ShareFacade {
  _LifecycleShareFacade(this._onInvoke);

  final Future<bool> Function(SharePayload payload) _onInvoke;
  SharePayload? lastPayload;
  int callCount = 0;

  @override
  Future<bool> share(SharePayload payload) async {
    callCount++;
    lastPayload = payload;
    return _onInvoke(payload);
  }
}

final class _LifecycleAlipayFacade implements AlipayFacade {
  _LifecycleAlipayFacade(this._onPay);

  final Future<AlipayResult> Function(String orderString) _onPay;
  int callCount = 0;

  @override
  Future<bool> isInstalled() async => true;

  @override
  Future<AlipayResult> pay({
    required String orderString,
    String? universalLink,
  }) async {
    callCount++;
    return _onPay(orderString);
  }
}

Widget _buildFullMallScope({
  required StubHttpClientAdapter httpAdapter,
  FakeClock? clock,
  FakeBiometricAuthFacade? biometric,
  ShareFacade? shareFacade,
  AlipayFacade? alipayFacade,
  ScannerCameraBuilder? scannerCameraBuilder,
}) {
  final kv = FakeKeyValueStore();
  final secure = FakeSecureKeyValuePort();
  final fakeClock = clock ?? FakeClock();
  final fakeBiometric = biometric ?? FakeBiometricAuthFacade();
  final fakeWechat = FakeWechatAuthFacade();
  final fakeApple = FakeAppleAuthFacade();
  final fakeImagePicker = FakeImagePickerFacade();
  final fakeExternalUrl = FakeExternalUrlFacade();
  final fakeCache = FakeCacheStorageFacade();
  final fakePermission = FakePermissionService(
    cameraStatus: AppPermissionStatus.granted,
  );

  return ProviderScope(
    retry: (count, error) => null,
    overrides: [
      ...buildMallProviderOverrides(),
      appEnvProvider.overrideWithValue(defaultTestEnv),
      brandConfigProvider.overrideWithValue(BrandConfig.current),
      targetPlatformProvider.overrideWithValue(TargetPlatform.android),
      isReleaseModeProvider.overrideWithValue(false),
      keyValueStoreProvider.overrideWithValue(kv),
      secureKeyValuePortProvider.overrideWithValue(secure),
      wechatAuthFacadeProvider.overrideWithValue(fakeWechat),
      appleAuthFacadeProvider.overrideWithValue(fakeApple),
      imagePickerFacadeProvider.overrideWithValue(fakeImagePicker),
      biometricAuthFacadeProvider.overrideWithValue(fakeBiometric),
      clockProvider.overrideWithValue(fakeClock.now),
      externalUrlFacadeProvider.overrideWithValue(fakeExternalUrl),
      cacheStorageFacadeProvider.overrideWithValue(fakeCache),
      permissionServiceProvider.overrideWithValue(fakePermission),
      if (scannerCameraBuilder != null)
        scannerCameraBuilderProvider.overrideWithValue(scannerCameraBuilder),
      packageInfoFacadeProvider.overrideWithValue(
        const FakePackageInfoFacade(),
      ),
      appExitFacadeProvider.overrideWithValue(FakeAppExitFacade()),
      sessionHooksProvider.overrideWithValue(SessionHooksRegistry()),
      dioHttpClientAdapterProvider.overrideWithValue(httpAdapter),
      wechatPayFacadeProvider.overrideWithValue(FakeWechatPayFacade()),
      alipayFacadeProvider.overrideWithValue(
        alipayFacade ?? FakeAlipayFacade(),
      ),
      shareFacadeProvider.overrideWithValue(shareFacade ?? FakeShareFacade()),
      payPollDelayProvider.overrideWithValue((_) async {}),
    ],
    child: const SolidApp(locale: Locale('zh')),
  );
}

Widget _buildDynamicLocaleFullMallScope({
  required StubHttpClientAdapter httpAdapter,
}) {
  final kv = FakeKeyValueStore();
  final secure = FakeSecureKeyValuePort();
  return ProviderScope(
    retry: (count, error) => null,
    overrides: [
      ...buildMallProviderOverrides(),
      appEnvProvider.overrideWithValue(defaultTestEnv),
      brandConfigProvider.overrideWithValue(BrandConfig.current),
      targetPlatformProvider.overrideWithValue(TargetPlatform.android),
      isReleaseModeProvider.overrideWithValue(false),
      keyValueStoreProvider.overrideWithValue(kv),
      secureKeyValuePortProvider.overrideWithValue(secure),
      wechatAuthFacadeProvider.overrideWithValue(FakeWechatAuthFacade()),
      appleAuthFacadeProvider.overrideWithValue(FakeAppleAuthFacade()),
      imagePickerFacadeProvider.overrideWithValue(FakeImagePickerFacade()),
      biometricAuthFacadeProvider.overrideWithValue(FakeBiometricAuthFacade()),
      clockProvider.overrideWithValue(FakeClock().now),
      externalUrlFacadeProvider.overrideWithValue(FakeExternalUrlFacade()),
      cacheStorageFacadeProvider.overrideWithValue(FakeCacheStorageFacade()),
      permissionServiceProvider.overrideWithValue(
        FakePermissionService(cameraStatus: AppPermissionStatus.granted),
      ),
      packageInfoFacadeProvider.overrideWithValue(
        const FakePackageInfoFacade(),
      ),
      appExitFacadeProvider.overrideWithValue(FakeAppExitFacade()),
      sessionHooksProvider.overrideWithValue(SessionHooksRegistry()),
      dioHttpClientAdapterProvider.overrideWithValue(httpAdapter),
      wechatPayFacadeProvider.overrideWithValue(FakeWechatPayFacade()),
      alipayFacadeProvider.overrideWithValue(FakeAlipayFacade()),
      shareFacadeProvider.overrideWithValue(FakeShareFacade()),
      payPollDelayProvider.overrideWithValue((_) async {}),
    ],
    child: const SolidApp(),
  );
}

Future<ProviderContainer> _acceptPrivacyAndGetContainer(
  WidgetTester tester,
) async {
  await tester.pumpAndSettle();
  await tapAfterScroll(
    tester,
    find.byKey(const ValueKey<String>('privacy_gate_agree')),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(SolidApp)));
}

void main() {
  group('Spec 12C 跨切片端到端离线整合验收', () {
    testWidgets('4⇄2 Tab 动态切换与 128001 降级清角标并回落纯会员首页', (tester) async {
      var mallEnabled = true;
      var forceMallDenied = false;
      var bootCount = 0;

      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/auth/boot-config') {
          bootCount++;
          return StubHttpResponse.jsonEnvelope(
            data: _bootJson(mallEnabled: mallEnabled),
          );
        }
        if (request.path == '/app/auth/mock/login') {
          return StubHttpResponse.jsonEnvelope(data: _loginJson());
        }
        if (request.path == '/app/member/profile') {
          return StubHttpResponse.jsonEnvelope(data: _profileJson());
        }
        if (request.path == '/app/mall/public/home') {
          return StubHttpResponse.jsonEnvelope(data: _homeJson());
        }
        if (request.path == '/app/mall/cart') {
          if (forceMallDenied) {
            return StubHttpResponse.jsonEnvelope(
              code: AppErrorCodes.mallPackageNotGranted,
              msg: '门店未开通商城套餐',
            );
          }
          return StubHttpResponse.jsonEnvelope(data: _cartJson(totalQty: 2));
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      await tester.pumpWidget(_buildFullMallScope(httpAdapter: adapter));
      final container = await _acceptPrivacyAndGetContainer(tester);

      // 1. 初始商城开通态展示 4 Tab 与首页商城搜索橱窗。
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, 4);
      expect(
        find.byKey(const ValueKey<String>('mall_home_search_bar')),
        findsOneWidget,
      );

      // 2. 登录自动同步服务端购物车并点亮底栏角标 2。
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await tester.pumpAndSettle();
      expect(container.read(cartProvider).totalQty, 2);
      expect(find.text('2'), findsWidgets);

      // 3. 模拟运行中门店关闭商城套餐并命中 128001：清角标、重拉引导并降级 2 Tab 纯会员首页。
      mallEnabled = false;
      forceMallDenied = true;
      final beforeBoot = bootCount;
      await settleAsyncAction(
        tester,
        container.read(cartProvider.notifier).fetchCart(silentError: true),
      );
      await tester.pumpAndSettle();

      expect(bootCount, greaterThan(beforeBoot));
      expect(container.read(tenantBootProvider).config?.mallEnabled, isFalse);
      expect(container.read(cartProvider).totalQty, 0);
      expect(
        tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .destinations
            .length,
        2,
      );
      expect(
        find.byKey(const ValueKey<String>('mall_home_search_bar')),
        findsNothing,
      );
    });

    testWidgets('游客点击交易入口经登录守卫完成后原路返回 /mall/orders', (tester) async {
      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/auth/boot-config') {
          return StubHttpResponse.jsonEnvelope(data: _bootJson());
        }
        if (request.path == '/app/auth/mock/login') {
          return StubHttpResponse.jsonEnvelope(data: _loginJson());
        }
        if (request.path == '/app/member/profile') {
          return StubHttpResponse.jsonEnvelope(data: _profileJson());
        }
        if (request.path == '/app/mall/public/home') {
          return StubHttpResponse.jsonEnvelope(data: _homeJson());
        }
        if (request.path == '/app/mall/cart') {
          return StubHttpResponse.jsonEnvelope(data: _cartJson(totalQty: 0));
        }
        if (request.path == '/app/mall/orders/page') {
          return StubHttpResponse.jsonEnvelope(data: _ordersPageJson());
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      await tester.pumpWidget(_buildFullMallScope(httpAdapter: adapter));
      final container = await _acceptPrivacyAndGetContainer(tester);
      final router = container.read(appRouterProvider);

      // 切至「我的」Tab 并点击「全部订单」触发登录守卫跳转。
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_mine_orders_all')),
      );
      await tester.pumpAndSettle();

      final loginUri = router.state.uri;
      expect(loginUri.path, AppRoutes.login);
      expect(loginUri.queryParameters['redirect'], AppRoutes.mallOrders);

      // 勾选协议并完成受控 Mock 登录，自动原路回跳 /mall/orders。
      final checkbox = find.byKey(
        const ValueKey<String>('login_agreement_checkbox'),
      );
      await tapAfterScroll(tester, checkbox);
      await tester.pump();
      final mockSubmit = find.byKey(
        const ValueKey<String>('login_mock_submit_button'),
      );
      await tapAfterScroll(tester, mockSubmit);
      await tester.pumpAndSettle();

      expect(router.state.uri.path, AppRoutes.mallOrders);
      expect(
        find.byKey(const ValueKey<String>('order_list_card_$_sampleOrderNo')),
        findsOneWidget,
      );
    });

    testWidgets('深链扫码跨店切店清态、关应用锁并直达商品详情页', (tester) async {
      ValueChanged<String>? emitScan;
      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/auth/boot-config') {
          final tid = request.headers['X-Tenant-Id']?.toString() ?? '10001';
          return StubHttpResponse.jsonEnvelope(
            data: _bootJson(
              tenantId: tid,
              tenantName: tid == '20002' ? '二号门店' : '旗舰测试店',
            ),
          );
        }
        if (request.path == '/app/auth/mock/login') {
          return StubHttpResponse.jsonEnvelope(data: _loginJson());
        }
        if (request.path == '/app/member/profile') {
          return StubHttpResponse.jsonEnvelope(data: _profileJson());
        }
        if (request.path == '/app/mall/public/home') {
          return StubHttpResponse.jsonEnvelope(data: _homeJson());
        }
        if (request.path == '/app/mall/public/products/$_sampleSpuId') {
          return StubHttpResponse.jsonEnvelope(data: _productDetailJson());
        }
        if (request.path == '/app/mall/cart') {
          return StubHttpResponse.jsonEnvelope(data: _cartJson(totalQty: 3));
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      await tester.pumpWidget(
        _buildFullMallScope(
          httpAdapter: adapter,
          scannerCameraBuilder: (context, onDetect) {
            emitScan = onDetect;
            return const SizedBox.expand(child: Text('Scanner Ready'));
          },
        ),
      );
      final container = await _acceptPrivacyAndGetContainer(tester);
      final router = container.read(appRouterProvider);

      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await container
          .read(appLockProvider.notifier)
          .enable(localizedReason: '开启应用锁');
      await tester.pumpAndSettle();
      expect(container.read(cartProvider).totalQty, 3);
      expect(container.read(appLockProvider).enabled, isTrue);

      router.go(AppRoutes.scanner);
      await tester.pumpAndSettle();
      emitScan!(
        '${BrandConfig.current.urlScheme}://open?t=20002&p=$_sampleSpuId',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('scanner_switch_store_confirm')),
      );
      await tester.pumpAndSettle();

      expect(container.read(authSessionProvider).isLoggedIn, isFalse);
      expect(
        await container.read(secureTokenStorageProvider).readToken(),
        isNull,
      );
      expect(container.read(cartProvider).totalQty, 0);
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(
        container.read(tenantBootProvider).config?.effectiveTenantId,
        '20002',
      );
      expect(
        router.state.uri.path,
        AppRoutes.mallProductDetailPath(_sampleSpuId),
      );
    });

    testWidgets('分享与支付宝外跳期间 runSuspended 挂起 45s 零误锁', (tester) async {
      final clock = FakeClock();
      var currentOrderStatus = 'PENDING_PAY';
      late ProviderContainer container;

      final shareFacade = _LifecycleShareFacade((payload) async {
        container.read(appLockProvider.notifier).onAppBackgrounded();
        clock.advance(const Duration(seconds: 45));
        container.read(appLockProvider.notifier).onAppResumed();
        return true;
      });
      final alipayFacade = _LifecycleAlipayFacade((orderString) async {
        container.read(appLockProvider.notifier).onAppBackgrounded();
        clock.advance(const Duration(seconds: 45));
        container.read(appLockProvider.notifier).onAppResumed();
        currentOrderStatus = 'PENDING_SHIP';
        return const AlipayResult(
          outcome: AlipayOutcome.needVerify,
          resultStatus: '9000',
        );
      });

      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/auth/boot-config') {
          return StubHttpResponse.jsonEnvelope(data: _bootJson());
        }
        if (request.path == '/app/auth/mock/login') {
          return StubHttpResponse.jsonEnvelope(data: _loginJson());
        }
        if (request.path == '/app/member/profile') {
          return StubHttpResponse.jsonEnvelope(data: _profileJson());
        }
        if (request.path == '/app/mall/public/home') {
          return StubHttpResponse.jsonEnvelope(data: _homeJson());
        }
        if (request.path == '/app/mall/public/products/$_sampleSpuId') {
          return StubHttpResponse.jsonEnvelope(data: _productDetailJson());
        }
        if (request.path == '/app/mall/cart') {
          return StubHttpResponse.jsonEnvelope(data: _cartJson(totalQty: 1));
        }
        if (request.path == '/app/mall/orders/$_sampleOrderNo') {
          return StubHttpResponse.jsonEnvelope(
            data: _orderJson(status: currentOrderStatus),
          );
        }
        if (request.path == '/app/mall/orders/$_sampleOrderNo/pay') {
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'available': true,
              'payOrderNo': 'PAY202612280001',
              'channel': 'ALIPAY',
              'tradeScene': 'APP',
              'status': 'WAITING',
              'amount': '198.00',
              'orderString': 'alipay_sdk=signed_order',
            },
          );
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      await tester.pumpWidget(
        _buildFullMallScope(
          httpAdapter: adapter,
          clock: clock,
          shareFacade: shareFacade,
          alipayFacade: alipayFacade,
        ),
      );
      container = await _acceptPrivacyAndGetContainer(tester);
      final router = container.read(appRouterProvider);

      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await container
          .read(appLockProvider.notifier)
          .enable(localizedReason: '启用应用锁');
      await tester.pumpAndSettle();

      // 1. 商品详情原生分享外跳 45s 零误锁，且携带 iPad 非空锚点矩形。
      unawaited(router.push(AppRoutes.mallProductDetailPath(_sampleSpuId)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('mall_product_share_button')),
      );
      await tester.pumpAndSettle();
      expect(shareFacade.callCount, 1);
      expect(shareFacade.lastPayload?.sharePositionOrigin, isNotNull);
      expect(container.read(appLockProvider).locked, isFalse);

      // 2. 收银台支付宝外跳 45s 零误锁，返回后轮询收敛为支付成功视图。
      unawaited(router.push(AppRoutes.mallCashierPath(_sampleOrderNo)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_channel_ALIPAY')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_pay_button')),
      );
      await tester.pumpAndSettle();

      expect(alipayFacade.callCount, 1);
      expect(container.read(appLockProvider).locked, isFalse);
      expect(
        find.byKey(const ValueKey<String>('cashier_paid_view')),
        findsOneWidget,
      );
    });

    testWidgets('深浅色主题与 mall_l10n 中英文双语实时热切', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('zh', 'CN');
      tester.platformDispatcher.localesTestValue = const <Locale>[
        Locale('zh', 'CN'),
      ];
      addTearDown(() {
        tester.platformDispatcher.clearLocaleTestValue();
        tester.platformDispatcher.clearLocalesTestValue();
      });
      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/auth/boot-config') {
          return StubHttpResponse.jsonEnvelope(data: _bootJson());
        }
        if (request.path == '/app/mall/public/home') {
          return StubHttpResponse.jsonEnvelope(data: _homeJson());
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      await tester.pumpWidget(
        _buildDynamicLocaleFullMallScope(httpAdapter: adapter),
      );
      final container = await _acceptPrivacyAndGetContainer(tester);

      // 默认中文浅色模式。
      expect(find.text('好物推荐'), findsOneWidget);
      final lightContext = tester.element(
        find.byKey(const ValueKey<String>('mall_home_search_bar')),
      );
      expect(Theme.of(lightContext).brightness, Brightness.light);

      // 实时切换深色与英文：无需重启即更新 brightness 与自治 mall_l10n 文案。
      await container
          .read(preferencesProvider.notifier)
          .setTheme(AppThemePreference.dark);
      await container
          .read(preferencesProvider.notifier)
          .setLocale(AppLocalePreference.en);
      await tester.pumpAndSettle();

      expect(find.text('Recommended'), findsOneWidget);
      final darkContext = tester.element(
        find.byKey(const ValueKey<String>('mall_home_search_bar')),
      );
      expect(Theme.of(darkContext).brightness, Brightness.dark);

      // 切回浅色简体中文恢复干净。
      await container
          .read(preferencesProvider.notifier)
          .setTheme(AppThemePreference.light);
      await container
          .read(preferencesProvider.notifier)
          .setLocale(AppLocalePreference.zh);
      await tester.pumpAndSettle();
      expect(find.text('好物推荐'), findsOneWidget);
    });
  });
}
