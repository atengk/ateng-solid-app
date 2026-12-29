/// 真机冷启动首帧引导回归测试（模拟 `main()` -> `runApp()` 在 `SchedulerPhase.idle` 的首次挂载）。
///
/// `testWidgets` 在运行前会由 `TestWidgetsFlutterBinding` 预挂载 `rootElement`，导致首次挂载被推迟到
/// `SchedulerPhase.persistentCallbacks`；而真机冷启动时 `rootElement == null`，`RootWidget.attach`
/// 会在 `SchedulerPhase.idle` 同步进入 `BuildOwner.buildScope`，若 `GlobalOverlayHost` 作为 `Router`
/// 的祖先节点在首帧路由解析期间同步 `setState`，就会触发 `framework.dart` 的 `assert(!_dirty)` 红屏。
/// 本文件须独立于 `testWidgets` 运行，以确保测试启动时 `binding.rootElement == null`。
///
/// 作者：Ateng
/// 日期：2026-12-29
library;

import 'package:ateng_solid_app/app/app.dart';
import 'package:ateng_solid_app/app/mall_wiring.dart';
import 'package:ateng_solid_app/core/platform/platform_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform_facades.dart';

void main() {
  test('真机冷启动在 SchedulerPhase.idle 首次挂载根组件不触发 assert(!_dirty)', () {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    expect(binding.rootElement, isNull);
    expect(SchedulerBinding.instance.schedulerPhase, SchedulerPhase.idle);

    binding.platformDispatcher.localesTestValue = const <Locale>[
      Locale('zh', 'CN'),
    ];
    addTearDown(binding.platformDispatcher.clearLocalesTestValue);

    final capturedErrors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = capturedErrors.add;
    addTearDown(() => FlutterError.onError = previousOnError);

    final app = ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(FakeKeyValueStore()),
        ...buildMallProviderOverrides(),
      ],
      child: const SolidApp(),
    );

    // 1:1 复现 runApp() 首次冷启动：rootElement 为空时同步执行 RootWidget.attach。
    binding.attachRootWidget(binding.wrapWithDefaultView(app));

    expect(
      capturedErrors,
      isEmpty,
      reason: capturedErrors.map((e) => e.exceptionAsString()).join('\n'),
    );
  });
}
