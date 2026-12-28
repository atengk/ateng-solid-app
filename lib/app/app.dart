/// 原生 App 根应用组件（挂载单例 `GoRouter`、两阶段隐私启动与四级全局覆层宿主）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/brand_config.dart';
import '../core/network/api_client_provider.dart';
import '../core/platform/platform_providers.dart';
import '../core/theme/solid_theme.dart';
import '../features/member/providers/app_lock_provider.dart';
import '../features/member/providers/preferences_provider.dart';
import '../features/member/providers/privacy_provider.dart';
import '../l10n/app_localizations.dart';
import 'overlays/global_overlay_host.dart';
import 'router/app_router.dart';

/// 根应用组件。
class SolidApp extends ConsumerStatefulWidget {
  /// 构造根应用实例（支持测试覆写外观模式、语言与品牌单源）。
  const SolidApp({super.key, this.themeMode, this.locale, this.brand});

  /// 可选外观模式覆写（未指定时跟随偏好状态机）。
  final ThemeMode? themeMode;

  /// 可选语言区域覆写（未指定时跟随偏好状态机）。
  final Locale? locale;

  /// 可选品牌配置覆写（未指定时读取 `brandConfigProvider`）。
  final BrandConfig? brand;

  @override
  ConsumerState<SolidApp> createState() => _SolidAppState();
}

class _SolidAppState extends ConsumerState<SolidApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 首帧后仅触发冷启动第一阶段隐私同意标记检查，杜绝未同意前抢跑任何敏感读取或网络请求。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(ref.read(privacyProvider.notifier).loadInitial());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lockNotifier = ref.read(appLockProvider.notifier);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        lockNotifier.onAppBackgrounded();
      case AppLifecycleState.resumed:
        lockNotifier.onAppResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final preferences = ref.watch(preferencesProvider);
    final watchedBrand = ref.watch(brandConfigProvider);
    final brand = widget.brand ?? watchedBrand;
    final requestContext = ref.read(apiRequestContextProvider);
    final effectiveThemeMode =
        widget.themeMode ?? preferences.theme.toThemeMode();
    final effectiveLocale = widget.locale ?? preferences.locale.toLocale();

    return MaterialApp.router(
      routerConfig: router,
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: effectiveThemeMode,
      theme: SolidTheme.light(brand: brand),
      darkTheme: SolidTheme.dark(brand: brand),
      locale: effectiveLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        var resolved = const Locale('zh');
        if (deviceLocale != null) {
          for (final item in supportedLocales) {
            if (item.languageCode == deviceLocale.languageCode) {
              resolved = item;
              break;
            }
          }
        }
        requestContext.acceptLanguage = resolved.languageCode == 'en'
            ? 'en-US'
            : 'zh-CN';
        return resolved;
      },
      builder: (context, child) => GlobalOverlayHost(
        router: router,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
