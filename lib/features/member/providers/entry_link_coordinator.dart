/// 原生扫码与系统 Deep Link 统一深链协调器（严禁反向引用商城业务目录）。
///
/// 职责脉络：
/// 1. 在隐私门禁未同意或启动引导尚未 `ready` 前暂存待处理 [EntryTarget]；
/// 2. 引导就绪后由根组件触发重放，与扫码页共享同一套切店与商城路由裁决逻辑；
/// 3. 跨店场景遵守“独立品牌态拒切、聚合态已登录二次确认清态切店”；
/// 4. 商品或分类目标通过无环槽位（`hasMallCapability` + `mallNavigationDelegateProvider`）
///    在切换完成后以“首页栈底 + push 目标页”落地，确保返回键自然回到首页。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../core/hooks/mall_slots.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/routing/entry_link_parser.dart';
import '../../../l10n/app_localizations.dart';
import '../data/member_models.dart';
import 'auth_session_provider.dart';
import 'tenant_boot_provider.dart';

/// 深链或扫码统一分发结果枚举。
enum EntryDispatchOutcome {
  /// 输入未命中任何合法应用入口协议（严禁自动外跳浏览器）。
  unrecognized,

  /// 当前已暂存为待处理目标，等待隐私同意或引导就绪后重放。
  deferred,

  /// 独立品牌 App 态拒绝跨门店切换。
  standaloneRejected,

  /// 已登录会员取消了跨门店二次确认弹窗。
  switchCancelled,

  /// 跨门店切换引导失败。
  switchFailed,

  /// 仅切店或无商城独占目标，已落至首页。
  navigatedHome,

  /// 已跳转至目标商城商品详情或分类筛选列表。
  navigatedMall,

  /// 未安装商城模块或当前门店未开通 `mall` 套餐，已提示并返回首页。
  mallUnavailable,
}

/// 统一深链协调器不可变状态。
final class EntryLinkCoordinatorState {
  /// 构造深链协调器状态。
  const EntryLinkCoordinatorState({
    this.pendingTarget,
    this.isHandling = false,
  });

  /// 暂存的待处理深链目标（隐私未同意或启动未就绪时保留）。
  final EntryTarget? pendingTarget;

  /// 当前是否正在执行切店弹窗或异步跳转流程。
  final bool isHandling;

  /// 复制并更新部分字段。
  EntryLinkCoordinatorState copyWith({
    EntryTarget? pendingTarget,
    bool clearPendingTarget = false,
    bool? isHandling,
  }) {
    return EntryLinkCoordinatorState(
      pendingTarget: clearPendingTarget
          ? null
          : (pendingTarget ?? this.pendingTarget),
      isHandling: isHandling ?? this.isHandling,
    );
  }
}

/// 扫码与系统深链共享协调器。
final class EntryLinkCoordinatorNotifier
    extends Notifier<EntryLinkCoordinatorState> {
  @override
  EntryLinkCoordinatorState build() => const EntryLinkCoordinatorState();

  /// 暂存外部深链解析出的合法目标（若目标为空则忽略）。
  void enqueuePendingTarget(EntryTarget target) {
    if (target.isEmpty) {
      return;
    }
    state = state.copyWith(pendingTarget: target);
  }

  /// 清空暂存的待处理目标。
  void clearPendingTarget() {
    if (state.pendingTarget == null) {
      return;
    }
    state = state.copyWith(clearPendingTarget: true);
  }

  /// 当隐私已同意且门店引导已就绪时消费并重放暂存目标。
  Future<EntryDispatchOutcome?> consumePendingIfReady({
    required BuildContext context,
    required GoRouter router,
  }) async {
    final pending = state.pendingTarget;
    if (pending == null || state.isHandling) {
      return null;
    }
    state = state.copyWith(clearPendingTarget: true);
    return handleTarget(pending, context: context, router: router);
  }

  /// 解析并分发原始二维码或深链文本。
  Future<EntryDispatchOutcome> handleRawInput(
    String rawInput, {
    required BuildContext context,
    required GoRouter router,
  }) async {
    final env = ref.read(appEnvProvider);
    final customScheme = ref.read(brandConfigProvider).urlScheme;
    final parsed = EntryLinkParser.parse(
      rawInput,
      allowedDeepLinkHost: env.deepLinkHost,
      customScheme: customScheme,
    );
    if (!parsed.recognized || parsed.target == null) {
      if (context.mounted) {
        _showMessage(
          context,
          AppLocalizations.of(context).scannerUnrecognizedCode,
        );
      }
      return EntryDispatchOutcome.unrecognized;
    }
    return handleTarget(parsed.target!, context: context, router: router);
  }

  /// 分发结构化 [EntryTarget]（支持跨店确认清态与无环商城路由跳转）。
  Future<EntryDispatchOutcome> handleTarget(
    EntryTarget target, {
    required BuildContext context,
    required GoRouter router,
  }) async {
    if (target.isEmpty) {
      return EntryDispatchOutcome.unrecognized;
    }
    if (state.isHandling) {
      return EntryDispatchOutcome.deferred;
    }

    state = state.copyWith(isHandling: true);
    try {
      final bootConfig = ref.read(tenantBootProvider).config;
      final currentTenantId = bootConfig?.effectiveTenantId ?? '';
      final targetTenantId = target.tenantId?.trim() ?? '';

      // 1. 跨门店跳转裁决：独立品牌态拒绝；聚合态走单活切店（已登录二次确认清态）。
      if (targetTenantId.isNotEmpty && targetTenantId != currentTenantId) {
        if (bootConfig != null && bootConfig.isStandalone) {
          if (context.mounted) {
            _showMessage(
              context,
              AppLocalizations.of(context).scannerStandaloneRejected,
            );
          }
          return EntryDispatchOutcome.standaloneRejected;
        }

        final isLoggedIn = ref.read(authSessionProvider).isLoggedIn;
        if (isLoggedIn) {
          if (!context.mounted) {
            return EntryDispatchOutcome.switchCancelled;
          }
          final l10n = AppLocalizations.of(context);
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              key: const ValueKey<String>('scanner_switch_store_dialog'),
              title: Text(l10n.scannerSwitchConfirmTitle),
              content: Text(l10n.scannerSwitchConfirmBody(targetTenantId)),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  key: const ValueKey<String>('scanner_switch_store_confirm'),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(l10n.commonConfirm),
                ),
              ],
            ),
          );
          if (confirmed != true) {
            return EntryDispatchOutcome.switchCancelled;
          }
        }

        final switched = await ref
            .read(tenantBootProvider.notifier)
            .switchStore(
              TenantSummary(
                tenantId: targetTenantId,
                tenantCode: '',
                tenantName: '',
              ),
            );
        if (!switched) {
          return EntryDispatchOutcome.switchFailed;
        }
        if (context.mounted) {
          _showMessage(
            context,
            AppLocalizations.of(context).scannerSwitchSuccess,
          );
        }
      }

      // 2. 商品或分类目标：依据最新门店 mall 套餐开关与无环槽位能力裁决。
      if (target.hasMallTarget) {
        final mallExtension = ref.read(mallShellExtensionProvider);
        final latestMallEnabled =
            ref.read(tenantBootProvider).config?.mallEnabled ?? false;
        final delegate = ref.read(mallNavigationDelegateProvider);
        final spuId = target.spuId?.trim() ?? '';
        final categoryId = target.categoryId?.trim() ?? '';
        final location = spuId.isNotEmpty
            ? delegate.resolveProductLocation(spuId)
            : (categoryId.isNotEmpty
                  ? delegate.resolveCategoryLocation(categoryId)
                  : null);

        if (!mallExtension.hasMallCapability ||
            !latestMallEnabled ||
            location == null ||
            location.trim().isEmpty) {
          if (context.mounted) {
            _showMessage(
              context,
              AppLocalizations.of(context).scannerMallUnavailable,
            );
          }
          router.go(AppRoutes.home);
          return EntryDispatchOutcome.mallUnavailable;
        }

        // 先落回首页栈底再 push 目标商城页，确保返回键体验一致且不留扫码栈残余。
        router.go(AppRoutes.home);
        unawaited(router.push(location));
        return EntryDispatchOutcome.navigatedMall;
      }

      router.go(AppRoutes.home);
      return EntryDispatchOutcome.navigatedHome;
    } finally {
      state = state.copyWith(isHandling: false);
    }
  }

  void _showMessage(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// 统一深链协调器提供者。
final entryLinkCoordinatorProvider =
    NotifierProvider<EntryLinkCoordinatorNotifier, EntryLinkCoordinatorState>(
      EntryLinkCoordinatorNotifier.new,
    );
