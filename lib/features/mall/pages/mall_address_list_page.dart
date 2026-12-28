/// 收货地址列表页面（路由：`/mall/addresses`，受登录守卫保护）。
///
/// 支持最多 20 条收货地址增删改查、默认地址互斥切换与结算页选址单次消费回传。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_trade_api.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../providers/checkout_session_provider.dart';

/// 收货地址管理与选择页面。
class MallAddressListPage extends ConsumerStatefulWidget {
  /// 构造收货地址列表页。
  const MallAddressListPage({
    super.key,
    this.selectMode = false,
    this.selectedId,
  });

  /// 是否从结算页进入选址模式。
  final bool selectMode;

  /// 当前结算页高亮的地址 ID。
  final String? selectedId;

  @override
  ConsumerState<MallAddressListPage> createState() =>
      _MallAddressListPageState();
}

class _MallAddressListPageState extends ConsumerState<MallAddressListPage> {
  static const int _maxAddresses = 20;

  List<MallAddress> _addresses = const <MallAddress>[];
  bool _loading = true;
  bool _hasError = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadAddresses());
    });
  }

  Future<void> _loadAddresses() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final list = await ref.read(mallTradeApiProvider).listAddresses();
      if (!mounted) {
        return;
      }
      setState(() {
        _addresses = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  void _showToast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _setDefault(MallAddress address) async {
    if (_busy || address.isDefault) {
      return;
    }
    final l10n = MallL10n.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(mallTradeApiProvider).setDefaultAddress(address.id);
      await _loadAddresses();
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _deleteAddress(MallAddress address) async {
    final l10n = MallL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.addressDeleteConfirmTitle),
        content: Text(l10n.addressDeleteConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(mallTradeApiProvider).deleteAddress(address.id);
      await _loadAddresses();
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openEditor({String? addressId}) async {
    final l10n = MallL10n.of(context);
    if (addressId == null && _addresses.length >= _maxAddresses) {
      _showToast(l10n.addressLimitExceeded);
      return;
    }
    final query = <String, String>{
      if (addressId != null && addressId.isNotEmpty) 'id': addressId,
      if (widget.selectMode && addressId == null) 'select': '1',
    };
    final location = Uri(
      path: AppRoutes.mallAddressEdit,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
    final saved = await context.push<bool>(location);
    if (!mounted) {
      return;
    }
    if (saved == true &&
        widget.selectMode &&
        addressId == null &&
        ref.read(selectedCheckoutAddressProvider) != null) {
      context.pop();
      return;
    }
    await _loadAddresses();
  }

  void _pickForCheckout(MallAddress address) {
    ref.read(selectedCheckoutAddressProvider.notifier).setSelected(address);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      if (previous?.config?.effectiveTenantId !=
              next.config?.effectiveTenantId &&
          next.status == BootStatus.ready) {
        unawaited(_loadAddresses());
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.selectMode ? l10n.addressSelectTitle : l10n.addressListTitle,
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _hasError
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.actionFailed,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: _loadAddresses,
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            : _addresses.isEmpty
            ? Center(
                child: Text(
                  l10n.addressEmpty,
                  style: TextStyle(color: tokens.textSecondary),
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadAddresses,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: _addresses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final address = _addresses[index];
                    final isSelected =
                        widget.selectMode && widget.selectedId == address.id;
                    return Card(
                      key: ValueKey<String>('mall_address_card_${address.id}'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected ? tokens.primary : tokens.border,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: widget.selectMode
                            ? () => _pickForCheckout(address)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 10, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    address.receiverName,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      address.receiverPhone,
                                      style: SolidTheme.tabularFigures(
                                        TextStyle(
                                          fontSize: 14,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (address.isDefault)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.primarySoft,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        l10n.addressDefaultBadge,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                address.fullAddressText,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.45,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Divider(height: 1, color: tokens.border),
                              Row(
                                children: <Widget>[
                                  if (!address.isDefault)
                                    TextButton(
                                      key: ValueKey<String>(
                                        'mall_address_set_default_${address.id}',
                                      ),
                                      onPressed: _busy
                                          ? null
                                          : () =>
                                                unawaited(_setDefault(address)),
                                      child: Text(l10n.addressSetDefault),
                                    ),
                                  const Spacer(),
                                  TextButton(
                                    key: ValueKey<String>(
                                      'mall_address_edit_${address.id}',
                                    ),
                                    onPressed: _busy
                                        ? null
                                        : () => unawaited(
                                            _openEditor(addressId: address.id),
                                          ),
                                    child: Text(l10n.addressEditAction),
                                  ),
                                  TextButton(
                                    key: ValueKey<String>(
                                      'mall_address_delete_${address.id}',
                                    ),
                                    onPressed: _busy
                                        ? null
                                        : () => unawaited(
                                            _deleteAddress(address),
                                          ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: tokens.price,
                                    ),
                                    child: Text(l10n.addressDeleteAction),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const ValueKey<String>('mall_address_add_button'),
            onPressed: _busy ? null : () => unawaited(_openEditor()),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addressAddAction),
          ),
        ),
      ),
    );
  }
}
