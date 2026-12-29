/// 商城与受控模拟支付幂等真连后端冒烟测试（默认跳过，随 `EXT:MALL` 裁剪移除）。
///
/// 串联公开浏览、临时地址、购物车 CRUD、直购预览、篡改 `expectedPayAmount` 命中 `128023`、
/// 防重令牌重置成单、受控 `MOCK`（`tradeScene: "APP"`）支付轮询与整单售后申请/撤销闭环。
///
/// 作者：Ateng
/// 日期：2026-12-28
@Tags(<String>['live-backend'])
library;

import 'dart:io';

import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/network/api_client.dart';
import 'package:ateng_solid_app/core/network/api_result.dart';
import 'package:ateng_solid_app/core/network/app_error_codes.dart';
import 'package:ateng_solid_app/core/storage/app_preferences.dart';
import 'package:ateng_solid_app/core/storage/secure_token_storage.dart';
import 'package:ateng_solid_app/core/utils/money_format.dart';
import 'package:ateng_solid_app/features/mall/data/mall_after_sale_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_after_sale_models.dart';
import 'package:ateng_solid_app/features/mall/data/mall_order_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_pay_models.dart';
import 'package:ateng_solid_app/features/mall/data/mall_public_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_public_models.dart';
import 'package:ateng_solid_app/features/mall/data/mall_trade_api.dart';
import 'package:ateng_solid_app/features/mall/data/mall_trade_models.dart';
import 'package:ateng_solid_app/features/mall/utils/checkout_flow.dart';
import 'package:ateng_solid_app/features/mall/utils/order_pay_orchestrator.dart';
import 'package:ateng_solid_app/features/member/data/member_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';

String _readLiveBaseUrl() {
  final raw = Platform.environment['SOLID_LIVE_API_BASE_URL']?.trim() ?? '';
  return raw.isEmpty ? 'http://127.0.0.1:28100' : raw;
}

void main() {
  test('商城公开浏览、防跳价 128023、MOCK(APP) 支付轮询与售后撤销幂等闭环', () async {
    final env = AppEnv(
      apiBaseUrl: _readLiveBaseUrl(),
      clientAppId:
          Platform.environment['SOLID_LIVE_CLIENT_APP_ID']?.trim() ?? '',
      clientChannel: AppEnv.defaultClientChannel,
      wechatAppId: '',
      wechatUniversalLink: '',
      deepLinkHost: '',
    );
    final kv = FakeKeyValueStore();
    final securePort = FakeSecureKeyValuePort();
    final tokenStorage = SecureTokenStorage(
      secureStore: securePort,
      preferences: AppPreferences(store: kv),
    );
    var activeTenantId =
        Platform.environment['SOLID_LIVE_TENANT_ID']?.trim() ?? '0';

    final apiClient = ApiClient(
      env: env,
      platform: TargetPlatform.android,
      isReleaseMode: false,
      tokenStorage: tokenStorage,
      packageInfoFacade: const FakePackageInfoFacade(),
      tenantIdProvider: () => activeTenantId,
      acceptLanguageProvider: () => 'zh-CN',
    );
    final memberApi = MemberApi(apiClient);
    final publicApi = MallPublicApi(apiClient);
    final tradeApi = MallTradeApi(apiClient);
    final orderApi = MallOrderApi(apiClient);
    final afterSaleApi = MallAfterSaleApi(apiClient);

    final boot = await memberApi.getBootConfig();
    expect(boot.mallEnabled, isTrue, reason: '目标测试门店须开通 mall 套餐');
    expect(boot.mockLoginEnabled, isTrue, reason: '目标非生产后端须开启受控模拟登录');
    activeTenantId = boot.effectiveTenantId;

    final login = await memberApi.loginByMock();
    await tokenStorage.writeToken(login.tokenValue);

    String? createdAddressId;
    try {
      // 1. 公开浏览 5 项接口核验，挑选首个具备库存的 SKU。
      await publicApi.getHome();
      await publicApi.getCategoryTree();
      final page = await publicApi.pageProducts(current: 1, size: 10);
      expect(page.records, isNotEmpty, reason: '目标测试门店至少须有一件在售商品');

      MallPublicSku? targetSku;
      for (final card in page.records) {
        final detail = await publicApi.getProductDetail(card.id);
        final skus = await publicApi.listProductSkus(detail.id);
        final available = skus
            .where((item) => item.status == 0 && item.stock >= 2)
            .toList(growable: false);
        if (available.isNotEmpty) {
          targetSku = available.first;
          break;
        }
      }
      expect(targetSku, isNotNull, reason: '测试门店未找到库存 >= 2 的启用 SKU');
      final sku = targetSku!;

      // 2. 创建临时收货地址（finally 中回收，保持测试数据幂等）。
      final address = await tradeApi.createAddress(
        const MallAddressSaveRequest(
          receiverName: '冒烟联调员',
          receiverPhone: '13800138000',
          provinceName: '上海市',
          provinceCode: '310000',
          cityName: '上海市',
          cityCode: '310100',
          districtName: '浦东新区',
          districtCode: '310115',
          detailAddress: '冒烟测试临时地址 1 号',
        ),
      );
      createdAddressId = address.id;

      // 3. 购物车加购、改量与移除闭环。
      await tradeApi.addCartItem(skuId: sku.id, qty: 1);
      await tradeApi.updateCartItems(skuId: sku.id, qty: 2, selected: 1);
      await tradeApi.deleteCartItems(<String>[sku.id]);

      // 4. 直购预览并故意制造 0.01 元偏差验证 128023 防跳价。
      final preview = await tradeApi.previewOrder(
        source: MallOrderSource.directBuy,
        skuId: sku.id,
        qty: 1,
      );
      final payCents = MoneyFormat.parseYuanToCents(preview.payAmount);
      expect(payCents, isNotNull);
      final tamperedAmount = MoneyFormat.formatBigCents(payCents! + BigInt.one);

      AppApiException? priceChangedError;
      try {
        await tradeApi.createOrder(
          MallOrderCreateRequest(
            source: MallOrderSource.directBuy,
            skuId: sku.id,
            qty: 1,
            addressId: address.id,
            expectedPayAmount: tamperedAmount,
            clientOrderToken: generateClientOrderToken(),
          ),
        );
      } on AppApiException catch (error) {
        priceChangedError = error;
      }
      expect(priceChangedError, isNotNull);
      expect(priceChangedError!.code, AppErrorCodes.mallOrderPriceChanged);

      // 5. 重生成防重令牌，按真实预览金额正常成单。
      final createdOrder = await tradeApi.createOrder(
        MallOrderCreateRequest(
          source: MallOrderSource.directBuy,
          skuId: sku.id,
          qty: 1,
          addressId: address.id,
          expectedPayAmount: preview.payAmount,
          clientOrderToken: generateClientOrderToken(),
        ),
      );
      expect(createdOrder.orderNo, isNotEmpty);

      // 6. 非生产模拟支付（显式传 APP 场景）-> 轮询进待发货 -> 仅退款售后申请/查询/撤销。
      if (!preview.mockPayEnabled) {
        return;
      }
      final unifiedPay = await orderApi.initiatePay(
        createdOrder.orderNo,
        channel: PayChannelType.mock,
      );
      expect(unifiedPay.tradeScene, PayTradeScene.app);
      await orderApi.confirmMockPay(
        createdOrder.orderNo,
        reason: 'live-mall-smoke',
      );

      final pollResult = await pollOrderUntilSettled(
        fetchOrder: () => orderApi.getOrderDetail(createdOrder.orderNo),
        interval: const Duration(milliseconds: 500),
      );
      expect(pollResult.order.status, MallOrderStatus.pendingShip);

      final afterSale = await afterSaleApi.applyAfterSale(
        MallAfterSaleApplyRequest(
          orderNo: createdOrder.orderNo,
          afterSaleType: MallAfterSaleType.refundOnly,
          reason: '自动化冒烟联调',
        ),
      );
      final fetchedAfterSale = await afterSaleApi.getAfterSaleDetail(
        afterSale.afterSaleNo,
      );
      expect(fetchedAfterSale.afterSaleNo, afterSale.afterSaleNo);

      final canceledAfterSale = await afterSaleApi.cancelAfterSale(
        afterSale.afterSaleNo,
      );
      expect(canceledAfterSale.status, MallAfterSaleStatus.canceled);
    } finally {
      if (createdAddressId != null && createdAddressId.isNotEmpty) {
        try {
          await tradeApi.deleteAddress(createdAddressId);
        } catch (_) {
          // 清理失败不影响主流程结果输出。
        }
      }
      try {
        await memberApi.logout();
      } catch (_) {
        // 清理失败不影响主流程结果输出。
      }
      await tokenStorage.deleteToken();
    }
  });
}
