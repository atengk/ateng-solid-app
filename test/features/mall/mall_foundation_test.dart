/// 工单 `#377` 商城前置底座离线 Unit & Widget 测试（不依赖真机或后端）。
///
/// 覆盖：
/// - `SessionHooksRegistry.cartBadgeListenable` 动态绑定转发；
/// - `HomePage` / `MinePage` 无环商城 UI 槽位双态切换；
/// - `AppRoutes.requiresAuth` 商城受保护路径与游客可达边界；
/// - `AppApiException.data` 与 `AppErrorCodes` 商城/支付错码；
/// - `validateEvidenceImage` 与 `FakeImagePickerFacade.pickEvidenceImages`；
/// - `WechatPayRequest.fromAppParamsJson`、`AlipayResult.fromSdkMap` 与 `SharePayload`；
/// - `SolidImageGalleryPage` 渲染/翻页/双击缩放/关闭交互；
/// - `MallL10n` 双语切换与 `LegalDocType.sdkList` 支付 SDK 披露。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:typed_data';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/mall_wiring.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/hooks/mall_slots.dart';
import 'package:ateng_solid_app/core/hooks/session_hooks.dart';
import 'package:ateng_solid_app/core/network/api_result.dart';
import 'package:ateng_solid_app/core/network/app_error_codes.dart';
import 'package:ateng_solid_app/core/platform/image_picker_facade.dart';
import 'package:ateng_solid_app/features/mall/l10n/mall_l10n.dart';
import 'package:ateng_solid_app/features/mall/platform/alipay_facade.dart';
import 'package:ateng_solid_app/features/mall/platform/share_facade.dart';
import 'package:ateng_solid_app/features/mall/platform/wechat_pay_facade.dart';
import 'package:ateng_solid_app/features/mall/widgets/solid_image_gallery.dart';
import 'package:ateng_solid_app/features/member/providers/legal_docs_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';
import 'support/fake_mall_facades.dart';

void main() {
  group('无环钩子与路由鉴权边界', () {
    test('SessionHooksRegistry.cartBadgeListenable 跟随动态替换即时更新', () {
      final registry = SessionHooksRegistry();
      final emitted = <int>[];
      registry.cartBadgeListenable.addListener(() {
        emitted.add(registry.cartBadgeListenable.value);
      });

      final replaced = FakeCartLifecycleHooks(initialCount: 2);
      registry.registerCartHooks(replaced);
      expect(registry.cartBadgeListenable.value, 2);

      replaced.badgeNotifier.value = 5;
      expect(registry.cartBadgeListenable.value, 5);
      expect(emitted, <int>[2, 5]);
      registry.dispose();
    });

    test('AppRoutes.requiresAuth 精准区分游客可达与受登录保护商城路径', () {
      expect(AppRoutes.requiresAuth(AppRoutes.category), isFalse);
      expect(AppRoutes.requiresAuth(AppRoutes.cart), isFalse);
      expect(AppRoutes.requiresAuth(AppRoutes.mallProducts), isFalse);
      expect(
        AppRoutes.requiresAuth(AppRoutes.mallProductDetailPath('1001')),
        isFalse,
      );

      expect(AppRoutes.requiresAuth(AppRoutes.mallAddresses), isTrue);
      expect(AppRoutes.requiresAuth(AppRoutes.mallAddressEdit), isTrue);
      expect(AppRoutes.requiresAuth(AppRoutes.mallCheckout), isTrue);
      expect(
        AppRoutes.requiresAuth(AppRoutes.mallCashierPath('ORD2026')),
        isTrue,
      );
      expect(AppRoutes.requiresAuth(AppRoutes.mallOrders), isTrue);
      expect(
        AppRoutes.requiresAuth(AppRoutes.mallOrderDetailPath('ORD2026')),
        isTrue,
      );
      expect(AppRoutes.requiresAuth(AppRoutes.mallAfterSales), isTrue);
      expect(AppRoutes.requiresAuth(AppRoutes.mallAfterSaleApply), isTrue);
      expect(
        AppRoutes.requiresAuth(AppRoutes.mallAfterSaleDetailPath('AS2026')),
        isTrue,
      );
    });

    test('DefaultMallNavigationDelegate 正确生成商品详情与分类筛选路径', () {
      const delegate = DefaultMallNavigationDelegate();
      expect(delegate.resolveProductLocation('2002'), '/mall/products/2002');
      expect(
        delegate.resolveCategoryLocation('3003'),
        '/mall/products?categoryId=3003',
      );
      expect(delegate.resolveProductLocation('   '), isNull);
      expect(buildMallProviderOverrides(), isNotEmpty);
    });

    testWidgets('HomePage 与 MinePage 仅在 mallEnabled 为真时渲染商城槽位', (tester) async {
      var mallEnabled = true;
      final harness = TestAppHarness(
        mallUiSlots: MallUiSlots(
          homeSectionBuilder: (_) => const Center(
            key: ValueKey<String>('test_mall_home_slot'),
            child: Text('商城橱窗槽位'),
          ),
          mineSectionBuilder: (_) => const Card(
            key: ValueKey<String>('test_mall_mine_slot'),
            child: Padding(padding: EdgeInsets.all(12), child: Text('我的订单槽位')),
          ),
        ),
        httpAdapter: StubHttpClientAdapter((_) {
          return StubHttpResponse.jsonEnvelope(
            data: <String, Object?>{
              'tenantEnabled': true,
              'effectiveTenantId': '10001',
              'tenantName': '商城测试店',
              'clientMode': 'AGGREGATED',
              'wechatMpEnabled': false,
              'wechatAppEnabled': false,
              'appleLoginEnabled': false,
              'smsLoginEnabled': true,
              'mallEnabled': mallEnabled,
              'mockLoginEnabled': false,
              'publicTenantListEnabled': true,
            },
          );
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

      expect(
        find.byKey(const ValueKey<String>('test_mall_home_slot')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('home_scanner_button')),
        findsOneWidget,
      );

      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('test_mall_mine_slot')),
        findsOneWidget,
      );

      mallEnabled = false;
      final disabledHarness = TestAppHarness(
        mallUiSlots: harness.mallUiSlots,
        httpAdapter: StubHttpClientAdapter((_) {
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'tenantEnabled': true,
              'effectiveTenantId': '10001',
              'tenantName': '纯会员店',
              'clientMode': 'AGGREGATED',
              'wechatMpEnabled': false,
              'wechatAppEnabled': false,
              'appleLoginEnabled': false,
              'smsLoginEnabled': true,
              'mallEnabled': false,
              'mockLoginEnabled': false,
              'publicTenantListEnabled': true,
            },
          );
        }),
      );
      await tester.pumpWidget(
        disabledHarness.wrap(const SolidApp(locale: Locale('zh'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy_gate_agree')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('test_mall_home_slot')),
        findsNothing,
      );
    });
  });

  group('网络错误载荷、错码常量与售后凭证校验', () {
    test('unwrapApiEnvelope 失败时透传 data 载荷并覆盖商城/支付错码', () {
      expect(AppErrorCodes.mallOrderPriceChanged, 128023);
      expect(AppErrorCodes.mallAfterSaleEvidenceInvalid, 128034);
      expect(AppErrorCodes.payOrderAlreadyPaid, 126008);

      AppApiException? captured;
      try {
        unwrapApiEnvelope<Object?>(
          statusCode: 200,
          body: const <String, Object?>{
            'code': 128023,
            'msg': 'price changed',
            'success': false,
            'traceId': 'tr-price',
            'data': <String, Object?>{'latestPayAmount': '99.00'},
          },
          requestTraceId: 'req-tr',
          parser: (data) => data,
        );
      } on AppApiException catch (error) {
        captured = error;
      }

      expect(captured, isNotNull);
      expect(captured?.code, AppErrorCodes.mallOrderPriceChanged);
      expect(captured?.data, const <String, Object?>{
        'latestPayAmount': '99.00',
      });
    });

    test('validateEvidenceImage 拦截空文件、非法格式与超 5MB 文件', () async {
      expect(
        validateEvidenceImage(
          PickedImageFile(
            bytes: Uint8List(0),
            filename: 'empty.jpg',
            contentType: 'image/jpeg',
          ),
        ),
        EvidenceImageValidationError.emptyFile,
      );
      expect(
        validateEvidenceImage(
          PickedImageFile(
            bytes: Uint8List(16),
            filename: 'bad.gif',
            contentType: 'image/gif',
          ),
        ),
        EvidenceImageValidationError.unsupportedFormat,
      );
      expect(
        validateEvidenceImage(
          PickedImageFile(
            bytes: Uint8List(maxEvidenceBytes + 1),
            filename: 'big.jpg',
            contentType: 'image/jpeg',
          ),
        ),
        EvidenceImageValidationError.fileTooLarge,
      );
      expect(
        validateEvidenceImage(
          PickedImageFile(
            bytes: Uint8List(128),
            filename: 'ok.webp',
            contentType: 'image/webp',
          ),
        ),
        isNull,
      );

      final fakePicker = FakeImagePickerFacade(
        nextEvidenceImages: <PickedImageFile>[
          PickedImageFile(
            bytes: Uint8List(64),
            filename: 'e1.jpg',
            contentType: 'image/jpeg',
          ),
          PickedImageFile(
            bytes: Uint8List(64),
            filename: 'e2.png',
            contentType: 'image/png',
          ),
        ],
      );
      final picked = await fakePicker.pickEvidenceImages(
        source: ImageSource.gallery,
        remainingSlots: 1,
      );
      expect(picked.length, 1);
      expect(fakePicker.lastRemainingSlots, 1);
      expect(fakePicker.lastEvidenceSource, ImageSource.gallery);
    });
  });

  group('支付与分享外层门面解析校验', () {
    test('WechatPayRequest 正确反序列化 appParamsJson 并校验 timestamp 为正整数', () {
      final parsed = WechatPayRequest.fromAppParamsJson(
        '{"appid":"wx123","partnerid":"mch456","prepayid":"pre789",'
        '"package":"Sign=WXPay","noncestr":"abc","timestamp":"1760000000","sign":"SIG"}',
      );
      expect(parsed.appId, 'wx123');
      expect(parsed.partnerId, 'mch456');
      expect(parsed.prepayId, 'pre789');
      expect(parsed.packageValue, 'Sign=WXPay');
      expect(parsed.timestamp, 1760000000);

      expect(
        () => WechatPayRequest.fromAppParamsJson(
          '{"appid":"wx123","partnerid":"mch456","prepayid":"pre789",'
          '"package":"Sign=WXPay","noncestr":"abc","timestamp":"bad","sign":"SIG"}',
        ),
        throwsFormatException,
      );
      expect(
        () => WechatPayRequest.fromAppParamsJson('{"appid":"wx123"}'),
        throwsFormatException,
      );
    });

    test('AlipayResult 准确映射 9000/8000/6004/6001/6002/4000 状态码', () {
      expect(
        AlipayResult.fromSdkMap(const <Object?, Object?>{
          'resultStatus': '9000',
        }).outcome,
        AlipayOutcome.needVerify,
      );
      expect(
        AlipayResult.fromSdkMap(const <Object?, Object?>{
          'resultStatus': '8000',
        }).outcome,
        AlipayOutcome.needVerify,
      );
      expect(
        AlipayResult.fromSdkMap(const <Object?, Object?>{
          'resultStatus': '6004',
        }).outcome,
        AlipayOutcome.needVerify,
      );
      expect(
        AlipayResult.fromSdkMap(const <Object?, Object?>{
          'resultStatus': '6001',
        }).outcome,
        AlipayOutcome.cancelled,
      );
      expect(
        AlipayResult.fromSdkMap(const <Object?, Object?>{
          'resultStatus': '6002',
        }).outcome,
        AlipayOutcome.failed,
      );
      expect(
        AlipayResult.fromSdkMap(const <Object?, Object?>{
          'resultStatus': '4000',
        }).outcome,
        AlipayOutcome.failed,
      );
    });

    test('SharePayload 强校验非空矩形，buildProductShareText 零伪造域名', () async {
      expect(
        () => SharePayload(text: 'hi', sharePositionOrigin: Rect.zero),
        throwsArgumentError,
      );

      final httpsText = buildProductShareText(
        spuId: '5001',
        spuName: '精品咖啡豆',
        priceText: '¥68.00',
        tenantId: '10001',
        deepLinkHost: 'app.solid.example',
      );
      expect(
        httpsText,
        contains('https://app.solid.example/product/5001?t=10001'),
      );

      final schemeText = buildProductShareText(
        spuId: '5001',
        spuName: '精品咖啡豆',
        priceText: '¥68.00',
        tenantId: '10001',
        deepLinkHost: '',
      );
      expect(
        schemeText,
        contains('${BrandConfig.current.urlScheme}://product/5001?t=10001'),
      );
      expect(schemeText, isNot(contains('example.com')));

      final shareFake = FakeShareFacade();
      final payload = SharePayload(
        text: httpsText,
        sharePositionOrigin: const Rect.fromLTWH(10, 20, 44, 44),
      );
      expect(await shareFake.share(payload), isTrue);
      expect(shareFake.lastPayload?.sharePositionOrigin.width, 44);
    });
  });

  group('全屏双指画廊、自治双语与 SDK 披露', () {
    testWidgets('SolidImageGalleryPage 渲染等宽页码、支持翻页与关闭', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SolidImageGalleryPage(
            baseUrl: 'https://api.example.com',
            items: <SolidGalleryItem>[
              SolidGalleryItem(url: '', caption: '第一张图'),
              SolidGalleryItem(url: '', caption: '第二张图'),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('第一张图'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey<String>('solid_gallery_page_view')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('第二张图'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('solid_gallery_item_1')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(
        find.byKey(const ValueKey<String>('solid_gallery_item_1')),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.byKey(const ValueKey<String>('solid_gallery_close_button')),
        findsOneWidget,
      );
    });

    test('MallL10n 双语切换与合规 SDK 清单支付披露生效', () {
      expect(MallL10n.fromLocale(const Locale('zh')).payAlipay, '支付宝');
      expect(MallL10n.fromLocale(const Locale('en')).payAlipay, 'Alipay');

      final zhSdk = buildLegalDocument(
        type: LegalDocType.sdkList,
        brand: BrandConfig.current,
        languageCode: 'zh',
      );
      expect(
        zhSdk.sections.any((section) => section.title.contains('tobias')),
        isTrue,
      );
      expect(
        zhSdk.sections.any((section) => section.title.contains('share_plus')),
        isTrue,
      );

      final enSdk = buildLegalDocument(
        type: LegalDocType.sdkList,
        brand: BrandConfig.current,
        languageCode: 'en',
      );
      expect(
        enSdk.sections.any((section) => section.title.contains('Alipay')),
        isTrue,
      );
    });
  });
}
