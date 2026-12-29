/// 动态收银台、原生双渠道实物支付、订单履约与等宽倒计时离线测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:convert';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/overlays/overlay_slots.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/network/app_error_codes.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/features/mall/data/mall_order_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_pay_models.dart';
import 'package:ateng_solid_app/features/mall/data/mall_trade_models.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_cashier_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_order_detail_page.dart';

import 'support/test_mall_handoff_page.dart';

import 'package:ateng_solid_app/features/mall/pages/mall_order_list_page.dart';
import 'package:ateng_solid_app/features/mall/platform/alipay_facade.dart';
import 'package:ateng_solid_app/features/mall/platform/mall_platform_providers.dart';
import 'package:ateng_solid_app/features/mall/platform/wechat_pay_facade.dart';
import 'package:ateng_solid_app/features/mall/utils/order_countdown.dart';
import 'package:ateng_solid_app/features/mall/utils/order_pay_orchestrator.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';
import 'support/fake_mall_facades.dart';

Map<String, Object?> _bootJson() => const <String, Object?>{
  'tenantEnabled': true,
  'effectiveTenantId': '10001',
  'tenantName': '测试旗舰店',
  'clientMode': 'AGGREGATED',
  'wechatMpEnabled': false,
  'wechatAppEnabled': true,
  'appleLoginEnabled': false,
  'smsLoginEnabled': true,
  'mallEnabled': true,
  'mockLoginEnabled': true,
  'publicTenantListEnabled': true,
};

Map<String, Object?> _orderJson({
  String orderNo = 'ORD202612280001',
  String status = 'PENDING_PAY',
  String afterSaleStatus = 'NONE',
  String expireTime = '2026-12-28 12:10:00',
  bool payAvailable = true,
  bool mockPayEnabled = true,
  List<String> channels = const <String>['WECHAT_PAY', 'ALIPAY', 'MOCK'],
  String shipCompany = '',
  String shipNo = '',
  String closeReason = '',
  Map<String, Object?>? latestAfterSale,
}) => <String, Object?>{
  'id': '8001',
  'orderNo': orderNo,
  'status': status,
  'afterSaleStatus': afterSaleStatus,
  'goodsAmount': '198.00',
  'freightAmount': '0.00',
  'payAmount': '198.00',
  'receiverName': '张三',
  'receiverPhone': '13800138000',
  'receiverRegion': '上海市 上海市 浦东新区',
  'receiverAddress': '世纪大道 1 号',
  'buyerRemark': '请放门卫',
  'expireTime': expireTime,
  'shipCompany': shipCompany,
  'shipNo': shipNo,
  'closeReason': closeReason,
  'createTime': '2026-12-28 11:55:00',
  'payAvailable': payAvailable,
  'mockPayEnabled': mockPayEnabled,
  'availablePayChannels': channels,
  'latestAfterSale': latestAfterSale,
  'items': const <Map<String, Object?>>[
    <String, Object?>{
      'id': '7001',
      'spuId': '1888000000000000001',
      'skuId': '3001',
      'spuName': '钴蓝便携充电宝',
      'specLabel': '钴蓝 / 10000mAh',
      'imageUrl': '/files/p1.png',
      'unitPrice': '99.00',
      'qty': 2,
      'subtotal': '198.00',
    },
  ],
};

MallShellExtension _orderRoutesExtension() => MallShellExtension(
  extraTopRoutes: <RouteBase>[
    GoRoute(
      path: AppRoutes.mallCashier,
      builder: (context, state) =>
          MallCashierPage(orderNo: state.pathParameters['orderNo'] ?? ''),
    ),
    GoRoute(
      path: AppRoutes.mallOrders,
      builder: (context, state) =>
          MallOrderListPage(initialStatus: state.uri.queryParameters['status']),
    ),
    GoRoute(
      path: AppRoutes.mallOrderDetail,
      builder: (context, state) =>
          MallOrderDetailPage(orderNo: state.pathParameters['orderNo'] ?? ''),
    ),
    GoRoute(
      path: AppRoutes.mallAfterSales,
      builder: (context, state) =>
          TestMallHandoffPage(titleBuilder: (l10n) => l10n.afterSaleListTitle),
    ),
    GoRoute(
      path: AppRoutes.mallAfterSaleApply,
      builder: (context, state) => TestMallHandoffPage(
        titleBuilder: (l10n) => l10n.afterSaleApplyTitle,
        referenceNo: state.uri.queryParameters['orderNo'],
      ),
    ),
    GoRoute(
      path: AppRoutes.mallAfterSaleDetail,
      builder: (context, state) => TestMallHandoffPage(
        titleBuilder: (l10n) => l10n.afterSaleDetailTitle,
        referenceNo: state.pathParameters['afterSaleNo'],
      ),
    ),
  ],
);

String _sampleWechatAppParamsJson() => jsonEncode(const <String, String>{
  'appid': 'wx1234567890',
  'partnerid': '1900000109',
  'prepayid': 'wx2026prepay',
  'package': 'Sign=WXPay',
  'noncestr': 'nonce-abc',
  'timestamp': '1766923200',
  'sign': 'SIGN_VALUE',
});

SecureTokenStorage _memoryTokenStorage() {
  final fakeStore = FakeSecureKeyValuePort();
  final kv = FakeKeyValueStore();
  kv.data[BrandConfig.current.storageKey('first_launch_completed')] = true;
  fakeStore.data[BrandConfig.current.storageKey('auth_token')] = 'tok-order';
  return SecureTokenStorage(
    secureStore: fakeStore,
    preferences: AppPreferences(store: kv),
  );
}

void main() {
  group('支付模型、双门控通道解析、倒计时与轮询纯逻辑', () {
    test('PayUnifiedOrderResult 精确解析真实扁平字段且 initiatePay 显式传 APP', () async {
      final recordedBodies = <Object?>[];
      final adapter = StubHttpClientAdapter((request) {
        if (request.path.endsWith('/pay')) {
          recordedBodies.add(request.data);
          return StubHttpResponse.jsonEnvelope(
            data: <String, Object?>{
              'available': true,
              'payOrderNo': 'PAY-001',
              'channel': 'WECHAT_PAY',
              'tradeScene': 'APP',
              'status': 'WAITING',
              'amount': '198.00',
              'orderString': 'wx2026prepay',
              'appParamsJson': _sampleWechatAppParamsJson(),
              'expireTime': '2026-12-28 12:10:00',
            },
          );
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });
      final api = MallOrderApi(
        ApiClient(
          env: defaultTestEnv,
          platform: TargetPlatform.android,
          isReleaseMode: false,
          tokenStorage: _memoryTokenStorage(),
          packageInfoFacade: const FakePackageInfoFacade(),
          tenantIdProvider: () => '10001',
          acceptLanguageProvider: () => 'zh-CN',
          httpClientAdapter: adapter,
        ),
      );

      final result = await api.initiatePay(
        'ORD202612280001',
        channel: PayChannelType.wechatPay,
      );
      expect(result.available, isTrue);
      expect(result.channel, PayChannelType.wechatPay);
      expect(result.tradeScene, 'APP');
      expect(result.appParamsJson, contains('"timestamp":"1766923200"'));

      final wechatReq = WechatPayRequest.fromAppParamsJson(
        result.appParamsJson,
      );
      expect(wechatReq.timestamp, 1766923200);
      expect(wechatReq.packageValue, 'Sign=WXPay');

      final body = recordedBodies.single as Map<String, Object?>;
      expect(body['channel'], 'WECHAT_PAY');
      expect(body['tradeScene'], 'APP');
    });

    test('resolveOrderPayChannels 严格执行顺序与 MOCK 双门控', () {
      final orderWithMockOff = MallOrder.fromJson(
        _orderJson(
          mockPayEnabled: false,
          channels: const <String>['ALIPAY', 'WECHAT_PAY', 'MOCK'],
        ),
      );
      expect(resolveOrderPayChannels(orderWithMockOff), <PayChannelType>[
        PayChannelType.alipay,
        PayChannelType.wechatPay,
      ]);

      final orderWithMockOnly = MallOrder.fromJson(
        _orderJson(
          payAvailable: false,
          mockPayEnabled: true,
          channels: const <String>[],
        ),
      );
      expect(resolveOrderPayChannels(orderWithMockOnly), <PayChannelType>[
        PayChannelType.mock,
      ]);

      final orderClosed = MallOrder.fromJson(_orderJson(status: 'CLOSED'));
      expect(resolveOrderPayChannels(orderClosed), isEmpty);
    });

    test('正则日期解析兼容空格分隔格式并正确计算 >= 24h 与过期', () {
      final now = DateTime(2026, 12, 28, 12, 0, 0);
      final parsed = parseServerDateTime('2026-12-29 14:05:09');
      expect(parsed, DateTime(2026, 12, 29, 14, 5, 9));

      final snap = computeOrderCountdown('2026-12-29 14:05:09', now);
      expect(snap.expired, isFalse);
      expect(snap.formattedText, '26:05:09');

      final expired = computeOrderCountdown('2026-12-28 11:59:59', now);
      expect(expired.expired, isTrue);
      expect(expired.formattedText, '00:00:00');
    });

    test('pollOrderUntilSettled 支持提前收敛与满 6 次确认中', () async {
      var calls = 0;
      final paid = await pollOrderUntilSettled(
        fetchOrder: () async {
          calls++;
          return MallOrder.fromJson(
            _orderJson(status: calls >= 2 ? 'PENDING_SHIP' : 'PENDING_PAY'),
          );
        },
        delay: (_) async {},
      );
      expect(paid.outcome, OrderPollOutcome.paid);
      expect(paid.attempts, 2);

      var pendingCalls = 0;
      final confirming = await pollOrderUntilSettled(
        fetchOrder: () async {
          pendingCalls++;
          return MallOrder.fromJson(_orderJson(status: 'PENDING_PAY'));
        },
        delay: (_) async {},
      );
      expect(confirming.outcome, OrderPollOutcome.confirming);
      expect(confirming.attempts, 6);
      expect(pendingCalls, 6);
    });
  });

  group('动态收银台、原生双渠道支付与 runSuspended 挂起 Widget 闭环', () {
    testWidgets('微信支付/支付宝/Mock 顺序、取消留页、128025 关单与 45s 外跳不误锁', (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 28, 12, 0, 0));
      final wechatPay = FakeWechatPayFacade();
      final alipay = FakeAlipayFacade();
      final callSequence = <String>[];
      var orderStatus = 'PENDING_PAY';
      var pollRemainingBeforePaid = 0;
      var expireOnPay = false;
      var detailFetchCount = 0;

      final harness = TestAppHarness(
        clock: clock,
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        mallExtension: _orderRoutesExtension(),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootJson());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-pay',
                'expireIn': 3600,
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '支付会员',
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
                'nickname': '支付会员',
                'phoneBound': true,
                'registerChannel': 'MOCK',
                'createTime': '2026-12-28 12:00:00',
              },
            );
          }
          if (request.method == 'GET' &&
              request.path == '/app/mall/orders/ORD202612280001') {
            detailFetchCount++;
            if (pollRemainingBeforePaid > 0) {
              pollRemainingBeforePaid--;
              if (pollRemainingBeforePaid == 0) {
                orderStatus = 'PENDING_SHIP';
              }
            }
            return StubHttpResponse.jsonEnvelope(
              data: _orderJson(
                status: orderStatus,
                closeReason: orderStatus == 'CLOSED' ? '超时自动关闭' : '',
              ),
            );
          }
          if (request.path == '/app/mall/orders/ORD202612280001/pay') {
            final body = request.data as Map<String, Object?>;
            callSequence.add('PAY:${body['channel']}:${body['tradeScene']}');
            if (expireOnPay) {
              orderStatus = 'CLOSED';
              return StubHttpResponse.jsonEnvelope(
                code: AppErrorCodes.mallOrderExpired,
                msg: '订单已超时关闭',
              );
            }
            if (body['channel'] == 'WECHAT_PAY') {
              return StubHttpResponse.jsonEnvelope(
                data: <String, Object?>{
                  'available': true,
                  'payOrderNo': 'PAY-WX-1',
                  'channel': 'WECHAT_PAY',
                  'tradeScene': 'APP',
                  'appParamsJson': _sampleWechatAppParamsJson(),
                },
              );
            }
            if (body['channel'] == 'ALIPAY') {
              return StubHttpResponse.jsonEnvelope(
                data: const <String, Object?>{
                  'available': true,
                  'payOrderNo': 'PAY-ALI-1',
                  'channel': 'ALIPAY',
                  'tradeScene': 'APP',
                  'orderString': 'alipay_sdk=raw_signed_str',
                },
              );
            }
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'available': true,
                'payOrderNo': 'PAY-MOCK-1',
                'channel': 'MOCK',
                'tradeScene': 'APP',
              },
            );
          }
          if (request.path == '/app/mall/orders/ORD202612280001/mock-pay') {
            callSequence.add('MOCK_PAY');
            orderStatus = 'PENDING_SHIP';
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'orderNo': 'ORD202612280001',
                'payOrderNo': 'PAY-MOCK-1',
                'confirmed': true,
                'orderStatus': 'PENDING_SHIP',
              },
            );
          }
          return StubHttpResponse.jsonEnvelope(data: null);
        }),
      );

      await tester.pumpWidget(
        harness.wrap(
          const SolidApp(locale: Locale('zh')),
          extraOverrides: [
            wechatPayFacadeProvider.overrideWithValue(wechatPay),
            alipayFacadeProvider.overrideWithValue(alipay),
            payPollDelayProvider.overrideWithValue((_) async {}),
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
      await settleAsyncAction(
        tester,
        container.read(authSessionProvider.notifier).loginByMock(),
      );
      await container
          .read(appLockProvider.notifier)
          .enable(localizedReason: '开启应用锁');
      final router = container.read(appRouterProvider);
      router.go(AppRoutes.mallCashierPath('ORD202612280001'));
      await tester.pumpAndSettle();

      // 1. 微信取消 (-2) 留驻收银台。
      wechatPay.nextResult = const WechatPayResult(
        outcome: WechatPayOutcome.cancelled,
        errCode: -2,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_pay_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('cashier_pending_view')),
        findsOneWidget,
      );
      expect(callSequence.last, 'PAY:WECHAT_PAY:APP');

      // 2. 切支付宝并返回 6001 取消，验证外跳期间挂起应用锁超过 30 秒不锁屏。
      alipay.nextResult = const AlipayResult(
        outcome: AlipayOutcome.cancelled,
        resultStatus: '6001',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_channel_ALIPAY')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_pay_button')),
      );
      clock.advance(const Duration(seconds: 45));
      container.read(appLockProvider.notifier).onAppBackgrounded();
      container.read(appLockProvider.notifier).onAppResumed();
      await tester.pumpAndSettle();
      expect(alipay.lastOrderString, 'alipay_sdk=raw_signed_str');
      expect(container.read(biometricLockedProvider), isFalse);

      // 3. 切 Mock 沙箱严格先调 /pay(MOCK, APP) 再调 /mock-pay 收敛支付成功态。
      callSequence.clear();
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_channel_MOCK')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_pay_button')),
      );
      await tester.pumpAndSettle();
      expect(callSequence, <String>['PAY:MOCK:APP', 'MOCK_PAY']);
      expect(
        find.byKey(const ValueKey<String>('cashier_paid_view')),
        findsOneWidget,
      );

      // 4. 命中 128025 超时关单立即收敛为已关闭视图。
      orderStatus = 'PENDING_PAY';
      expireOnPay = true;
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      router.go(AppRoutes.mallCashierPath('ORD202612280001'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('cashier_pay_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('cashier_closed_view')),
        findsOneWidget,
      );
      expect(detailFetchCount, greaterThan(2));
    });
  });

  group('订单 5 Tab 列表与订单详情履约操作', () {
    testWidgets('Tab 筛选查询、复制物流单号与在途售后禁确认收货门控', (tester) async {
      final copied = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<Object?, Object?>;
              copied.add(args['text']?.toString() ?? '');
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final queriedStatuses = <String>[];
      var detailAfterSaleStatus = 'IN_PROGRESS';

      final harness = TestAppHarness(
        useRealAuthBridge: true,
        mallExtension: _orderRoutesExtension(),
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootJson());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(
              data: const <String, Object?>{
                'tokenName': 'satoken-app',
                'tokenValue': 'tok-ord',
                'expireIn': 3600,
                'memberId': '1',
                'memberNo': 'M1',
                'nickname': '履约会员',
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
                'nickname': '履约会员',
                'phoneBound': true,
                'registerChannel': 'MOCK',
                'createTime': '2026-12-28 12:00:00',
              },
            );
          }
          if (request.path == '/app/mall/orders/page') {
            queriedStatuses.add(
              request.queryParameters['status']?.toString() ?? 'ALL',
            );
            return StubHttpResponse.jsonEnvelope(
              data: <String, Object?>{
                'records': <Map<String, Object?>>[
                  _orderJson(
                    orderNo: 'ORD-SHIP-1',
                    status: 'SHIPPED',
                    afterSaleStatus: detailAfterSaleStatus,
                    shipCompany: '顺丰速运',
                    shipNo: 'SF1234567890',
                  ),
                ],
                'total': 1,
                'size': 10,
                'current': 1,
                'pages': 1,
              },
            );
          }
          if (request.path == '/app/mall/orders/ORD-SHIP-1') {
            return StubHttpResponse.jsonEnvelope(
              data: _orderJson(
                orderNo: 'ORD-SHIP-1',
                status: 'SHIPPED',
                afterSaleStatus: detailAfterSaleStatus,
                shipCompany: '顺丰速运',
                shipNo: 'SF1234567890',
                latestAfterSale: detailAfterSaleStatus == 'IN_PROGRESS'
                    ? const <String, Object?>{
                        'id': '9001',
                        'afterSaleNo': 'AS202612280001',
                        'afterSaleType': 'RETURN_REFUND',
                        'status': 'APPLIED',
                        'refundAmount': '198.00',
                        'createTime': '2026-12-28 12:05:00',
                      }
                    : null,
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
      router.go(AppRoutes.mallOrders);
      await tester.pumpAndSettle();

      // 切换待发货 Tab 并核验查询参数。
      await tester.tap(
        find.byKey(const ValueKey<String>('order_tab_PENDING_SHIP')),
      );
      await tester.pumpAndSettle();
      expect(queriedStatuses, contains('PENDING_SHIP'));

      // 进入订单详情，验证复制物流单号与售后进行中禁止确认收货。
      await tester.tap(
        find.byKey(const ValueKey<String>('order_list_card_ORD-SHIP-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('order_detail_copy_ship_no')),
      );
      await tester.pump();
      expect(copied, <String>['SF1234567890']);
      expect(
        find.byKey(
          const ValueKey<String>('order_detail_confirm_receive_button'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>('order_detail_view_after_sale_button'),
        ),
        findsOneWidget,
      );

      // 无售后时呈现“申请售后”与“确认收货”。
      detailAfterSaleStatus = 'NONE';
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      router.go(AppRoutes.mallOrderDetailPath('ORD-SHIP-1'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>('order_detail_confirm_receive_button'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('order_detail_apply_after_sale_button'),
        ),
        findsOneWidget,
      );
    });
  });
}
