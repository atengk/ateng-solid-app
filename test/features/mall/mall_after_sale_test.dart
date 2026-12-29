/// 整单售后 3 页、6×5MB 私有凭证上传、对象键清洗与 2h 凭证画廊离线测试。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:typed_data';

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/overlays/overlay_slots.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/network/app_error_codes.dart';
import 'package:ateng_solid_app/core/platform/image_picker_facade.dart';
import 'package:ateng_solid_app/core/platform/permission_service.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/features/mall/data/mall_after_sale_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_after_sale_models.dart';
import 'package:ateng_solid_app/features/mall/data/mall_trade_models.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_after_sale_apply_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_after_sale_detail_page.dart';
import 'package:ateng_solid_app/features/mall/pages/mall_after_sale_list_page.dart';
import 'package:ateng_solid_app/features/mall/utils/after_sale_rules.dart';
import 'package:ateng_solid_app/features/mall/widgets/solid_image_gallery.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_platform_facades.dart';
import '../../support/stub_http_client_adapter.dart';

Map<String, Object?> _bootJson() => const <String, Object?>{
  'tenantEnabled': true,
  'effectiveTenantId': '10001',
  'tenantName': '测试旗舰店',
  'clientMode': 'AGGREGATED',
  'wechatMpEnabled': false,
  'wechatAppEnabled': false,
  'appleLoginEnabled': false,
  'smsLoginEnabled': true,
  'mallEnabled': true,
  'mockLoginEnabled': true,
  'publicTenantListEnabled': true,
};

Map<String, Object?> _orderJson({String status = 'SHIPPED'}) =>
    <String, Object?>{
      'id': '8001',
      'orderNo': 'ORD-AS-001',
      'status': status,
      'afterSaleStatus': 'NONE',
      'goodsAmount': '198.00',
      'freightAmount': '0.00',
      'payAmount': '198.00',
      'receiverName': '张三',
      'receiverPhone': '13800138000',
      'receiverRegion': '上海市 上海市 浦东新区',
      'receiverAddress': '世纪大道 1 号',
      'createTime': '2026-12-28 11:55:00',
      'payAvailable': true,
      'mockPayEnabled': true,
      'availablePayChannels': const <String>['MOCK'],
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

Map<String, Object?> _afterSaleJson({
  String afterSaleNo = 'AS202612280001',
  String afterSaleType = 'RETURN_REFUND',
  String status = 'APPROVED',
  String returnCompany = '',
  String returnNo = '',
}) => <String, Object?>{
  'id': '9001',
  'afterSaleNo': afterSaleNo,
  'orderId': '8001',
  'orderNo': 'ORD-AS-001',
  'afterSaleType': afterSaleType,
  'status': status,
  'refundAmount': '198.00',
  'reason': '商品破损/质量问题',
  'description': '外盒破损且外壳有划痕',
  'evidenceKeys': const <String>['mall/as/10001/ev1.jpg'],
  'evidenceUrls': const <String>[
    'https://oss.example.com/mall/as/10001/ev1.jpg?X-Amz-Signature=sig123',
  ],
  'returnInstructions': '请寄回上海市浦东新区退货仓',
  'returnCompany': returnCompany,
  'returnNo': returnNo,
  'auditRemark': '审核通过，请寄回商品',
  'createTime': '2026-12-28 12:00:00',
  'auditTime': '2026-12-28 12:10:00',
  'items': _orderJson()['items'],
};

MallShellExtension _afterSaleRoutesExtension() => MallShellExtension(
  extraTopRoutes: <RouteBase>[
    GoRoute(
      path: AppRoutes.mallAfterSales,
      builder: (context, state) => MallAfterSaleListPage(
        initialStatus: state.uri.queryParameters['status'],
      ),
    ),
    GoRoute(
      path: AppRoutes.mallAfterSaleApply,
      builder: (context, state) => MallAfterSaleApplyPage(
        orderNo: state.uri.queryParameters['orderNo'] ?? '',
      ),
    ),
    GoRoute(
      path: AppRoutes.mallAfterSaleDetail,
      builder: (context, state) => MallAfterSaleDetailPage(
        afterSaleNo: state.pathParameters['afterSaleNo'] ?? '',
      ),
    ),
  ],
);

SecureTokenStorage _memoryTokenStorage() {
  final fakeStore = FakeSecureKeyValuePort();
  final kv = FakeKeyValueStore();
  kv.data[BrandConfig.current.storageKey('first_launch_completed')] = true;
  fakeStore.data[BrandConfig.current.storageKey('auth_token')] = 'tok-as';
  return SecureTokenStorage(
    secureStore: fakeStore,
    preferences: AppPreferences(store: kv),
  );
}

void main() {
  group('整单售后模型、类型锁定、门控与 evidenceKeys 清洗纯逻辑', () {
    test('模型雪花 ID 字符串、空集合兜底与 Multipart file 上传', () async {
      FormData? capturedForm;
      final adapter = StubHttpClientAdapter((request) {
        if (request.path == '/app/mall/after-sales/evidence/upload') {
          capturedForm = request.data as FormData?;
          return StubHttpResponse.jsonEnvelope(
            data: const <String, Object?>{
              'objectKey': 'mall/as/10001/a.jpg',
              'url': 'https://oss.example.com/a.jpg?sign=tmp',
            },
          );
        }
        return StubHttpResponse.jsonEnvelope(data: null);
      });

      final api = MallAfterSaleApi(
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

      final uploaded = await api.uploadEvidence(
        PickedImageFile(
          bytes: Uint8List.fromList(const <int>[1, 2, 3]),
          filename: 'a.jpg',
          contentType: 'image/jpeg',
        ),
      );
      expect(uploaded.objectKey, 'mall/as/10001/a.jpg');
      expect(capturedForm?.files.single.key, 'file');

      final parsed = MallAfterSale.fromJson(<String, Object?>{
        'id': 9007199254740993,
        'orderId': 9007199254740994,
        'afterSaleNo': 'AS-1',
        'orderNo': 'ORD-1',
        'afterSaleType': 'REFUND_ONLY',
        'status': 'APPLIED',
        'refundAmount': '88.5',
        'evidenceKeys': null,
        'evidenceUrls': null,
        'items': null,
      });
      expect(parsed.id, '9007199254740993');
      expect(parsed.orderId, '9007199254740994');
      expect(parsed.refundAmount, '88.50');
      expect(parsed.evidenceKeys, isEmpty);
      expect(parsed.evidenceUrls, isEmpty);
      expect(parsed.items, isEmpty);
    });

    test('售后类型锁定、evidenceKeys 严格剔除 URL/穿越与操作门控矩阵', () {
      expect(
        resolveLockedAfterSaleType(MallOrderStatus.pendingShip),
        MallAfterSaleType.refundOnly,
      );
      expect(
        resolveLockedAfterSaleType(MallOrderStatus.shipped),
        MallAfterSaleType.returnRefund,
      );
      expect(
        resolveLockedAfterSaleType(MallOrderStatus.completed),
        MallAfterSaleType.returnRefund,
      );
      expect(resolveLockedAfterSaleType(MallOrderStatus.pendingPay), isNull);
      expect(resolveLockedAfterSaleType(MallOrderStatus.closed), isNull);

      final cleaned = sanitizeEvidenceKeys(const <String>[
        'https://oss.example.com/signed.jpg?sig=1',
        'http://evil.example.com/a.jpg',
        '//cdn.example.com/b.jpg',
        'file:///tmp/c.jpg',
        'mall/as/../secret.jpg',
        'mall/as/10001/ok1.jpg?X-Amz=1',
        'mall/as/10001/ok1.jpg',
        'mall/as/10001/ok1.jpg',
        'mall/as/10001/ok2.jpg',
        'mall/as/10001/ok3.jpg',
        'mall/as/10001/ok4.jpg',
        'mall/as/10001/ok5.jpg',
        'mall/as/10001/ok6.jpg',
        'mall/as/10001/ok7.jpg',
      ]);
      expect(cleaned.length, 6);
      expect(cleaned.first, 'mall/as/10001/ok1.jpg');
      expect(cleaned.last, 'mall/as/10001/ok6.jpg');

      final returnApproved = MallAfterSale.fromJson(
        _afterSaleJson(afterSaleType: 'RETURN_REFUND', status: 'APPROVED'),
      );
      expect(canSubmitReturnLogistics(returnApproved), isTrue);
      expect(canCancelAfterSale(returnApproved), isTrue);

      final refundOnlyApproved = MallAfterSale.fromJson(
        _afterSaleJson(afterSaleType: 'REFUND_ONLY', status: 'APPROVED'),
      );
      expect(canSubmitReturnLogistics(refundOnlyApproved), isFalse);
      expect(canCancelAfterSale(refundOnlyApproved), isFalse);

      final applied = MallAfterSale.fromJson(_afterSaleJson(status: 'APPLIED'));
      expect(canSubmitReturnLogistics(applied), isFalse);
      expect(canCancelAfterSale(applied), isTrue);
    });
  });

  group('整单售后 3 页 Widget 闭环', () {
    testWidgets(
      '7 Tab 筛选、类型锁定、6x5MB 校验、相机用途弹窗与 runSuspended、提交仅传 evidenceKeys 及错码',
      (tester) async {
        final clock = FakeClock(DateTime(2026, 12, 28, 12, 0, 0));
        final permission = FakePermissionService(
          cameraStatus: AppPermissionStatus.denied,
          requestResult: AppPermissionStatus.granted,
        );
        final imagePicker = FakeImagePickerFacade(
          nextEvidenceImages: <PickedImageFile>[
            PickedImageFile(
              bytes: Uint8List(5 * 1024 * 1024 + 1),
              filename: 'too_big.jpg',
              contentType: 'image/jpeg',
            ),
            PickedImageFile(
              bytes: Uint8List.fromList(const <int>[1, 2, 3]),
              filename: 'bad.gif',
              contentType: 'image/gif',
            ),
            PickedImageFile(
              bytes: Uint8List.fromList(const <int>[1, 2, 3, 4]),
              filename: 'good.jpg',
              contentType: 'image/jpeg',
            ),
          ],
        );
        final queriedStatuses = <String>[];
        var orderStatus = 'SHIPPED';
        var applyErrorCode = 0;
        Map<String, Object?>? lastApplyBody;
        var detailState = _afterSaleJson();

        final harness = TestAppHarness(
          clock: clock,
          permissionService: permission,
          imagePicker: imagePicker,
          useRealAuthBridge: true,
          useRealAppLockBridge: true,
          mallExtension: _afterSaleRoutesExtension(),
          httpAdapter: StubHttpClientAdapter((request) {
            if (request.path == '/app/auth/boot-config') {
              return StubHttpResponse.jsonEnvelope(data: _bootJson());
            }
            if (request.path == '/app/auth/mock/login') {
              return StubHttpResponse.jsonEnvelope(
                data: const <String, Object?>{
                  'tokenName': 'satoken-app',
                  'tokenValue': 'tok-as',
                  'expireIn': 3600,
                  'memberId': '1',
                  'memberNo': 'M1',
                  'nickname': '售后会员',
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
                  'nickname': '售后会员',
                  'phoneBound': true,
                  'registerChannel': 'MOCK',
                  'createTime': '2026-12-28 12:00:00',
                },
              );
            }
            if (request.path == '/app/mall/orders/ORD-AS-001') {
              return StubHttpResponse.jsonEnvelope(
                data: _orderJson(status: orderStatus),
              );
            }
            if (request.path == '/app/mall/after-sales/page') {
              queriedStatuses.add(
                request.queryParameters['status']?.toString() ?? 'ALL',
              );
              return StubHttpResponse.jsonEnvelope(
                data: <String, Object?>{
                  'records': <Map<String, Object?>>[detailState],
                  'total': 1,
                  'size': 10,
                  'current': 1,
                  'pages': 1,
                },
              );
            }
            if (request.path == '/app/mall/after-sales/evidence/upload') {
              return StubHttpResponse.jsonEnvelope(
                data: const <String, Object?>{
                  'objectKey': 'mall/as/10001/ev1.jpg',
                  'url':
                      'https://oss.example.com/mall/as/10001/ev1.jpg?sign=2h',
                },
              );
            }
            if (request.path == '/app/mall/after-sales' &&
                request.method == 'POST') {
              lastApplyBody = request.data as Map<String, Object?>?;
              if (applyErrorCode != 0) {
                return StubHttpResponse.jsonEnvelope(
                  code: applyErrorCode,
                  msg: '售后异常',
                );
              }
              return StubHttpResponse.jsonEnvelope(data: detailState);
            }
            if (request.path == '/app/mall/after-sales/AS202612280001') {
              return StubHttpResponse.jsonEnvelope(data: detailState);
            }
            if (request.path ==
                '/app/mall/after-sales/AS202612280001/return-logistics') {
              final body = request.data as Map<String, Object?>;
              detailState = _afterSaleJson(
                returnCompany: body['returnCompany']?.toString() ?? '',
                returnNo: body['returnNo']?.toString() ?? '',
              );
              return StubHttpResponse.jsonEnvelope(data: detailState);
            }
            if (request.path == '/app/mall/after-sales/AS202612280001/cancel') {
              detailState = _afterSaleJson(status: 'CANCELED');
              return StubHttpResponse.jsonEnvelope(data: detailState);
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
        await container
            .read(appLockProvider.notifier)
            .enable(localizedReason: '开启应用锁');
        final router = container.read(appRouterProvider);

        // 1. 售后列表 7 Tab 筛选。
        router.go(AppRoutes.mallAfterSales);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('after_sale_tab_REFUNDED')),
        );
        await tester.pumpAndSettle();
        expect(queriedStatuses, contains('REFUNDED'));

        // 2. 申请页已发货锁定退货退款，拍照前弹出相机用途说明且 runSuspended 不误锁。
        router.go('${AppRoutes.mallAfterSaleApply}?orderNo=ORD-AS-001');
        await tester.pumpAndSettle();
        expect(find.text('退货退款'), findsOneWidget);

        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_pick_gallery')),
        );
        await tester.pumpAndSettle();

        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_pick_camera')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('after_sale_camera_rationale_dialog'),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(
            const ValueKey<String>('after_sale_camera_rationale_confirm'),
          ),
        );
        clock.advance(const Duration(seconds: 45));
        container.read(appLockProvider.notifier).onAppBackgrounded();
        container.read(appLockProvider.notifier).onAppResumed();
        await tester.pumpAndSettle();
        expect(container.read(biometricLockedProvider), isFalse);

        // 3. 选择快捷原因并验证 128031 错码保留表单，随后正常提交仅传 evidenceKeys。
        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_reason_chip_0')),
        );
        await tester.pump();
        applyErrorCode = AppErrorCodes.mallAfterSaleDuplicate;
        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('请勿重复提交售后申请'), findsOneWidget);

        applyErrorCode = 0;
        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(lastApplyBody?['evidenceKeys'], <String>[
          'mall/as/10001/ev1.jpg',
        ]);
        expect(
          router.state.uri.path,
          AppRoutes.mallAfterSaleDetailPath('AS202612280001'),
        );

        // 4. 售后详情点击 2h 预签名凭证缩略图打开双指缩放画廊。
        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_evidence_thumb_0')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(SolidImageGalleryPage), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey<String>('solid_gallery_close_button')),
        );
        await tester.pumpAndSettle();

        // 5. RETURN_REFUND && APPROVED 可回填物流与撤销申请。
        await tester.tap(
          find.byKey(const ValueKey<String>('after_sale_express_chip_0')),
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('after_sale_return_no_input')),
          'SF99887766',
        );
        await tapAfterScroll(
          tester,
          find.byKey(
            const ValueKey<String>('after_sale_submit_logistics_button'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('退货物流已更新'), findsOneWidget);

        await tapAfterScroll(
          tester,
          find.byKey(const ValueKey<String>('after_sale_cancel_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('after_sale_cancel_confirm')),
        );
        await tester.pumpAndSettle();
        expect(find.text('已撤销'), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey<String>('after_sale_return_logistics_card'),
          ),
          findsNothing,
        );

        // 6. 验证待发货订单锁定“仅退款”。
        orderStatus = 'PENDING_SHIP';
        router.go('${AppRoutes.mallAfterSaleApply}?orderNo=ORD-AS-001');
        await tester.pumpAndSettle();
        expect(find.text('仅退款'), findsOneWidget);
      },
    );
  });
}
