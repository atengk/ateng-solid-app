/// `ateng-solid-app` 应用启动入口。
///
/// 根 `ProviderScope` 显式关闭 Riverpod 3 默认异步失败指数退避重试，
/// 避免与传输层单飞错码状态机叠加造成重复请求。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/mall_wiring.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: buildMallProviderOverrides(),
      child: const SolidApp(),
    ),
  );
}
