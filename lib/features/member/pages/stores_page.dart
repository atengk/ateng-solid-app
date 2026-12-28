/// 平台聚合门店切换器页面（独立品牌 App 态严格阻断，单活会话切店二次确认清态）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_result.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../data/member_api.dart';
import '../data/member_models.dart';
import '../providers/tenant_boot_provider.dart';

/// 门店搜索与切换页面。
class StoresPage extends ConsumerStatefulWidget {
  /// 构造门店切换页面。
  const StoresPage({super.key});

  @override
  ConsumerState<StoresPage> createState() => _StoresPageState();
}

class _StoresPageState extends ConsumerState<StoresPage> {
  final TextEditingController _searchController = TextEditingController();
  List<TenantSummary> _stores = const <TenantSummary>[];
  bool _loading = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final isStandalone =
          ref.read(tenantBootProvider).config?.isStandalone ?? false;
      if (!isStandalone) {
        unawaited(_loadStores());
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStores({String? keyword}) async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final result = await ref
          .read(memberApiProvider)
          .listPublicTenants(keyword: keyword);
      if (!mounted) {
        return;
      }
      setState(() {
        _stores = result;
        _loading = false;
      });
    } on AppApiException catch (exception) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _errorText = exception.message;
      });
    }
  }

  Future<void> _handleSelectStore(TenantSummary target) async {
    final l10n = AppLocalizations.of(context);
    final currentTenantId =
        ref.read(tenantBootProvider).config?.effectiveTenantId ?? '';
    final isCurrent =
        currentTenantId.isNotEmpty && currentTenantId == target.tenantId;
    if (isCurrent) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
      return;
    }

    // 单活会话约束：若当前存在已登录会员会话，切店前必须经用户二次确认。
    final isLoggedIn = ref.read(sessionHooksProvider).auth.isLoggedIn;
    if (isLoggedIn) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.storesSwitchConfirmTitle),
          content: Text(l10n.storesSwitchConfirmBody(target.tenantName)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('stores_confirm_switch_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }
    }

    final switched = await ref
        .read(tenantBootProvider.notifier)
        .switchStore(target);
    if (!mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    if (switched) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.storesSwitchSuccess(target.tenantName))),
      );
      context.go(AppRoutes.home);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.storesSwitchFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final bootState = ref.watch(tenantBootProvider);
    final isStandalone = bootState.config?.isStandalone ?? false;

    if (isStandalone) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.storesTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.storesStandaloneBlocked,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: tokens.textSecondary),
            ),
          ),
        ),
      );
    }

    final currentTenantId = bootState.config?.effectiveTenantId ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.storesTitle)),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const ValueKey<String>('stores_search_input'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) => unawaited(_loadStores(keyword: value)),
                decoration: InputDecoration(
                  hintText: l10n.storesSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: l10n.commonConfirm,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    onPressed: () =>
                        unawaited(_loadStores(keyword: _searchController.text)),
                  ),
                  filled: true,
                  fillColor: tokens.bgSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: tokens.border),
                  ),
                ),
              ),
            ),
            if (bootState.isSwitchingStore)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(child: _buildBody(context, l10n, tokens, currentTenantId)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    SolidThemeTokens tokens,
    String currentTenantId,
  ) {
    if (_loading) {
      return Center(child: Text(l10n.commonLoading));
    }
    if (_errorText != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.storesLoadFailed,
                style: TextStyle(color: tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    unawaited(_loadStores(keyword: _searchController.text)),
                child: Text(l10n.commonRetry),
              ),
            ],
          ),
        ),
      );
    }
    if (_stores.isEmpty) {
      return Center(
        child: Text(
          l10n.storesEmpty,
          style: TextStyle(color: tokens.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: _stores.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = _stores[index];
        final isCurrent =
            currentTenantId.isNotEmpty && currentTenantId == item.tenantId;
        return Card(
          child: ListTile(
            key: ValueKey<String>('store_item_${item.tenantId}'),
            leading: Icon(
              Icons.storefront_outlined,
              color: isCurrent ? tokens.primary : tokens.textSecondary,
            ),
            title: Text(
              item.tenantName,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
            subtitle: Text(
              item.tenantCode,
              style: SolidTheme.tabularFigures(
                TextStyle(fontSize: 12.5, color: tokens.textSecondary),
              ),
            ),
            trailing: isCurrent
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.primarySoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n.storesCurrentTag,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.primary,
                      ),
                    ),
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: () => unawaited(_handleSelectStore(item)),
          ),
        );
      },
    );
  }
}
