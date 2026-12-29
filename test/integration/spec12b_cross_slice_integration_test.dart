/// `Spec 12B` 跨切片端到端离线整合测试。
///
/// 覆盖五项跨模块核心不变量：
/// 1. 四级全局覆层并发命中时的严格优先级仲裁（PrivacyGate > BiometricLock > ForceUpdate > BootFallback）及可选更新弱提示；
/// 2. 已登录且开启生物识别应用锁状态下扫码跨店切店联动清态并自动关锁；
/// 3. 即时自助注销成功同时保留隐私同意与外观/语言偏好；
/// 4. 设置页清理缓存零影响登录令牌、隐私同意、门店、外观/语言偏好与应用锁；
/// 5. [MoneyFormat] 纯十进制定点金额边界精度（零浮点误差、零科学计数法）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/overlays/boot_fallback_overlay.dart';
import 'package:ateng_solid_app/app/overlays/overlay_slots.dart';
import 'package:ateng_solid_app/app/router/app_router.dart';
import 'package:ateng_solid_app/app/router/app_routes.dart';
import 'package:ateng_solid_app/core/config/app_env.dart';
import 'package:ateng_solid_app/core/config/brand_config.dart';
import 'package:ateng_solid_app/core/network/api_result.dart';
import 'package:ateng_solid_app/core/platform/permission_service.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:ateng_solid_app/core/utils/money_format.dart';
import 'package:ateng_solid_app/features/member/providers/app_lock_provider.dart';
import 'package:ateng_solid_app/features/member/providers/app_version_provider.dart';
import 'package:ateng_solid_app/features/member/providers/auth_session_provider.dart';
import 'package:ateng_solid_app/features/member/providers/preferences_provider.dart';
import 'package:ateng_solid_app/features/member/providers/tenant_boot_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';
import '../support/stub_http_client_adapter.dart';

Map<String, Object?> _bootConfig({
  String tenantId = '10001',
  String tenantName = '旗舰门店',
}) {
  return <String, Object?>{
    'tenantEnabled': true,
    'effectiveTenantId': tenantId,
    'tenantName': tenantName,
    'clientMode': 'AGGREGATED',
    'wechatMpEnabled': false,
    'wechatAppEnabled': false,
    'appleLoginEnabled': false,
    'smsLoginEnabled': true,
    'mallEnabled': false,
    'mockLoginEnabled': true,
    'publicTenantListEnabled': true,
  };
}

Map<String, Object?> _loginJson({String token = 'tok-integration'}) {
  return <String, Object?>{
    'tokenName': 'satoken-app',
    'tokenValue': token,
    'expireIn': 3600,
    'memberId': '50001',
    'memberNo': 'M50001',
    'nickname': '整合验证员',
    'phoneBound': false,
    'isNewMember': false,
  };
}

Map<String, Object?> _profileJson({bool phoneBound = false}) {
  return <String, Object?>{
    'memberId': '50001',
    'memberNo': 'M50001',
    'nickname': '整合验证员',
    'gender': 2,
    'phoneBound': phoneBound,
    'phoneMasked': phoneBound ? '138****5000' : null,
    'registerChannel': 'MOCK',
    'createTime': '2026-12-28 12:00:00',
  };
}

void main() {
  group('四级全局覆层并发严格优先级仲裁', () {
    testWidgets(
      'PrivacyGate > BiometricLock > ForceUpdate > BootFallback 逐级释放并衔接可选更新',
      (tester) async {
        var versionMode = 'UP_TO_DATE';
        final harness = TestAppHarness(
          useRealAuthBridge: true,
          useRealAppLockBridge: true,
          httpAdapter: StubHttpClientAdapter((request) {
            if (request.path == '/app/auth/boot-config') {
              return StubHttpResponse.jsonEnvelope(data: _bootConfig());
            }
            if (request.path == '/app/auth/app-version/check') {
              return StubHttpResponse.jsonEnvelope(
                data: <String, Object?>{
                  'updateType': versionMode,
                  'latestVersionName': '1.9.0',
                  'latestVersionCode': 90,
                  'updateLog': '常规功能改进',
                  'downloadUrl': 'https://example.com/app',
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

        final container = ProviderScope.containerOf(
          tester.element(find.byType(SolidApp)),
        );

        // 同时触发 P2、P3 与 P4 覆层，但 P1 隐私门禁未同意前必须绝对独占可见。
        container.read(biometricLockedProvider.notifier).lock();
        container
            .read(forceUpdateOverlayStateProvider.notifier)
            .show(
              const ForceUpdateOverlayState(
                latestVersion: '2.0.0',
                message: '紧急安全升级',
                storeUrl: 'https://example.com/force',
              ),
            );
        await container
            .read(tenantBootProvider.notifier)
            .handleTenantUnavailable(
              const AppApiException(
                code: 101005,
                message: 'tenant unavailable',
                traceId: 'trace-matrix-1',
              ),
            );
        await tester.pumpAndSettle();

        expect(find.text('隐私保护与服务协议提示'), findsOneWidget);
        expect(find.text('应用已锁定'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('force_update_overlay')),
          findsNothing,
        );
        expect(find.text('当前门店暂不可用'), findsNothing);

        // 释放 P1（同意隐私）后，P2 生物识别应用锁胜出。
        await tester.tap(
          find.byKey(const ValueKey<String>('privacy_gate_agree')),
        );
        await tester.pumpAndSettle();
        // 注意：privacy_provider 同意后启动 bootstrap 与冷启版本检查会清掉 P3/P4，重新置回 P2/P3/P4 验证并发竞争。
        container
            .read(forceUpdateOverlayStateProvider.notifier)
            .show(
              const ForceUpdateOverlayState(
                latestVersion: '2.0.0',
                message: '紧急安全升级',
                storeUrl: 'https://example.com/force',
              ),
            );
        await container
            .read(tenantBootProvider.notifier)
            .handleTenantUnavailable(
              const AppApiException(
                code: 101005,
                message: 'tenant unavailable',
                traceId: 'trace-matrix-2',
              ),
            );
        container.read(biometricLockedProvider.notifier).lock();
        await tester.pumpAndSettle();

        expect(find.text('应用已锁定'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('force_update_overlay')),
          findsNothing,
        );
        expect(find.text('当前门店暂不可用'), findsNothing);

        // 释放 P2 后，P3 强制版本更新胜出。
        container.read(biometricLockedProvider.notifier).unlock();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('force_update_overlay')),
          findsOneWidget,
        );
        expect(find.text('当前门店暂不可用'), findsNothing);

        // 释放 P3 后，P4 启动兜底胜出；跳转 /stores 时自动让位不遮挡。
        container.read(forceUpdateOverlayStateProvider.notifier).clear();
        await tester.pumpAndSettle();
        expect(find.text('当前门店暂不可用'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(BootFallbackOverlay),
            matching: find.text('切换门店'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          container.read(appRouterProvider).state.uri.path,
          AppRoutes.stores,
        );
        expect(find.text('当前门店暂不可用'), findsNothing);

        // 恢复正常后触发 OPTIONAL 更新展示弱提示卡片。
        await settleAsyncAction(
          tester,
          container.read(tenantBootProvider.notifier).bootstrap(),
        );
        versionMode = 'OPTIONAL';
        await settleAsyncAction(
          tester,
          container.read(appVersionProvider.notifier).check(),
        );
        container.read(appRouterProvider).go(AppRoutes.home);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('optional_update_dialog')),
          findsOneWidget,
        );
      },
    );
  });

  group('跨切片联动清态与偏好隔离', () {
    testWidgets('已登录且开启应用锁时扫码跨店切店自动清态并关闭应用锁', (tester) async {
      final cartHooks = FakeCartLifecycleHooks(initialCount: 4);
      final permission = FakePermissionService(
        cameraStatus: AppPermissionStatus.granted,
      );
      ValueChanged<String>? emitScan;
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        cartHooks: cartHooks,
        permissionService: permission,
        env: const AppEnv(
          apiBaseUrl: 'https://api.example.com',
          clientAppId: 'app_solid_test',
          clientChannel: 'MOBILE_APP',
          wechatAppId: '',
          wechatUniversalLink: '',
          deepLinkHost: 'app.example.com',
        ),
        scannerCameraBuilder: (context, onDetect) {
          emitScan = onDetect;
          return const SizedBox.expand(child: Text('Scanner Ready'));
        },
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            final tid = request.headers['X-Tenant-Id']?.toString() ?? '10001';
            return StubHttpResponse.jsonEnvelope(
              data: _bootConfig(
                tenantId: tid,
                tenantName: tid == '20002' ? '二号门店' : '旗舰门店',
              ),
            );
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(data: _loginJson());
          }
          if (request.path == '/app/member/profile') {
            return StubHttpResponse.jsonEnvelope(data: _profileJson());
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
          .enable(localizedReason: '启用');
      expect(container.read(appLockProvider).enabled, isTrue);

      container.read(appRouterProvider).go(AppRoutes.scanner);
      await tester.pumpAndSettle();
      emitScan!('${BrandConfig.current.urlScheme}://open?t=20002');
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
      expect(cartHooks.clearCallCount, greaterThanOrEqualTo(1));
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(
        await container.read(appPreferencesProvider).isAppLockEnabled(),
        isFalse,
      );
      expect(
        container.read(tenantBootProvider).config?.effectiveTenantId,
        '20002',
      );
    });

    testWidgets('注销保留隐私同意与外观/语言偏好；清缓存零影响令牌、锁态与偏好', (tester) async {
      final cache = FakeCacheStorageFacade(cachedBytes: 8192);
      final harness = TestAppHarness(
        useRealAuthBridge: true,
        useRealAppLockBridge: true,
        cacheStorage: cache,
        httpAdapter: StubHttpClientAdapter((request) {
          if (request.path == '/app/auth/boot-config') {
            return StubHttpResponse.jsonEnvelope(data: _bootConfig());
          }
          if (request.path == '/app/auth/mock/login') {
            return StubHttpResponse.jsonEnvelope(data: _loginJson());
          }
          if (request.path == '/app/member/profile') {
            return StubHttpResponse.jsonEnvelope(data: _profileJson());
          }
          return StubHttpResponse.jsonEnvelope(data: null);
        }),
      );

      await tester.pumpWidget(harness.wrap(const SolidApp()));
      await tester.pumpAndSettle();
      await tapAfterScroll(
        tester,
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
          .enable(localizedReason: '启用');
      await container
          .read(preferencesProvider.notifier)
          .setTheme(AppThemePreference.dark);
      await container
          .read(preferencesProvider.notifier)
          .setLocale(AppLocalePreference.en);

      // 1. 设置页清理缓存零破坏会话、应用锁与外观/语言偏好。
      container.read(appRouterProvider).go(AppRoutes.settings);
      await tester.pumpAndSettle();
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('settings_clear_cache_button')),
      );
      await tester.pumpAndSettle();

      expect(cache.clearCallCount, 1);
      expect(container.read(authSessionProvider).isLoggedIn, isTrue);
      expect(
        await container.read(secureTokenStorageProvider).readToken(),
        'tok-integration',
      );
      expect(container.read(appLockProvider).enabled, isTrue);
      expect(
        await container.read(appPreferencesProvider).isAppLockEnabled(),
        isTrue,
      );

      // 2. 完成即时自助注销后清除令牌与关锁，但完整保留隐私同意、深色与英文偏好。
      // 等待清缓存 SnackBar 自动收起，避免遮挡下一页底部提交按钮。
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go(AppRoutes.memberAccountDelete);
      await tester.pumpAndSettle();
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('delete_account_confirm_checkbox')),
      );
      await tester.pump();
      await tapAfterScroll(
        tester,
        find.byKey(const ValueKey<String>('delete_account_submit_button')),
      );
      await tester.pumpAndSettle();

      final prefs = container.read(appPreferencesProvider);
      expect(container.read(authSessionProvider).isLoggedIn, isFalse);
      expect(
        await container.read(secureTokenStorageProvider).readToken(),
        isNull,
      );
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(await prefs.isPrivacyAccepted(), isTrue);
      expect(await prefs.getThemeMode(), 'dark');
      expect(await prefs.getLocaleCode(), 'en');
    });
  });

  group('MoneyFormat 纯十进制定点精度边界', () {
    test('消除二进制浮点误差与科学计数法，精确处理舍入与分组', () {
      expect(MoneyFormat.formatCents(0), '0.00');
      expect(MoneyFormat.formatCents(1), '0.01');
      expect(MoneyFormat.formatCents(-105, withSymbol: true), '-¥1.05');
      expect(MoneyFormat.addCents(10, 20), '0.30');

      final hugeCents = BigInt.parse('9999999999999999999999');
      final hugeFormatted = MoneyFormat.formatBigCents(hugeCents);
      expect(hugeFormatted, '99999999999999999999.99');
      expect(hugeFormatted.toLowerCase().contains('e'), isFalse);

      expect(MoneyFormat.formatYuanString('00123.4'), '123.40');
      expect(MoneyFormat.formatYuanString('9.995'), '10.00');
      expect(MoneyFormat.formatYuanString('-0.001'), '0.00');
      expect(
        MoneyFormat.formatYuanString(
          '1234567.89',
          withSymbol: true,
          withGrouping: true,
        ),
        '¥1,234,567.89',
      );
      expect(MoneyFormat.formatYuanString('1e5'), '0.00');
      expect(MoneyFormat.parseYuanToCents('1e5'), isNull);
      expect(MoneyFormat.formatYuanString('not-a-number'), '0.00');
      expect(MoneyFormat.scaleHalfUp(BigInt.from(100), 1, 8), BigInt.from(13));
    });
  });
}
