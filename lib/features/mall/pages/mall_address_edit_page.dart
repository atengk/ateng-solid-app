/// 收货地址新增/编辑页面（路由：`/mall/addresses/edit`，受登录守卫保护）。
///
/// 集成纯本地静态三级行政区划底部联动选择器与名称模糊反查编码回显，
/// 并强校验中国大陆 11 位手机号格式与 `128019` 上限错码。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../data/mall_trade_api.dart';
import '../data/mall_trade_models.dart';
import '../data/pca_regions.dart';
import '../l10n/mall_l10n.dart';
import '../providers/checkout_session_provider.dart';
import '../utils/checkout_flow.dart';
import '../widgets/pca_region_picker_sheet.dart';

/// 收货地址新增或编辑页面。
class MallAddressEditPage extends ConsumerStatefulWidget {
  /// 构造地址编辑页面。
  const MallAddressEditPage({
    super.key,
    this.addressId,
    this.selectAfterSave = false,
  });

  /// 待编辑地址 ID（为空表示新增）。
  final String? addressId;

  /// 保存成功后是否写入结算页选址单次会话。
  final bool selectAfterSave;

  @override
  ConsumerState<MallAddressEditPage> createState() =>
      _MallAddressEditPageState();
}

class _MallAddressEditPageState extends ConsumerState<MallAddressEditPage> {
  final TextEditingController _receiverController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _detailController = TextEditingController();

  PcaRegionSelection? _region;
  bool _isDefault = false;
  bool _loading = false;
  bool _saving = false;

  bool get _isEditing => (widget.addressId?.trim().isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(_loadExisting());
      });
    }
  }

  @override
  void dispose() {
    _receiverController.dispose();
    _phoneController.dispose();
    _detailController.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    try {
      final list = await ref.read(mallTradeApiProvider).listAddresses();
      final target = list.where((item) => item.id == widget.addressId?.trim());
      if (!mounted) {
        return;
      }
      if (target.isEmpty) {
        setState(() => _loading = false);
        return;
      }
      final existing = target.first;
      _receiverController.text = existing.receiverName;
      _phoneController.text = existing.receiverPhone;
      _detailController.text = existing.detailAddress;
      _isDefault = existing.isDefault;

      // 编码缺失时自动经纯本地静态行政区划表模糊反查补齐。
      final matchedCodes = findRegionCodesByNames(
        existing.provinceName,
        existing.cityName,
        existing.districtName,
      );
      _region = PcaRegionSelection(
        provinceCode: existing.provinceCode.isNotEmpty
            ? existing.provinceCode
            : matchedCodes.provinceCode,
        provinceName: existing.provinceName,
        cityCode: existing.cityCode.isNotEmpty
            ? existing.cityCode
            : matchedCodes.cityCode,
        cityName: existing.cityName,
        districtCode: existing.districtCode.isNotEmpty
            ? existing.districtCode
            : matchedCodes.districtCode,
        districtName: existing.districtName,
      );
      setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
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

  Future<void> _pickRegion() async {
    final selected = await showPcaRegionPicker(
      context,
      initialProvinceCode: _region?.provinceCode,
      initialCityCode: _region?.cityCode,
      initialDistrictCode: _region?.districtCode,
    );
    if (selected == null || !mounted) {
      return;
    }
    setState(() => _region = selected);
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final l10n = MallL10n.of(context);
    final receiver = _receiverController.text.trim();
    final phone = _phoneController.text.trim();
    final detail = _detailController.text.trim();
    final region = _region;

    if (receiver.isEmpty) {
      _showToast(l10n.addressReceiverRequired);
      return;
    }
    if (!isValidChinaMobile(phone)) {
      _showToast(l10n.addressPhoneInvalid);
      return;
    }
    if (region == null ||
        region.provinceName.isEmpty ||
        region.cityName.isEmpty ||
        region.districtName.isEmpty) {
      _showToast(l10n.addressRegionRequired);
      return;
    }
    if (detail.isEmpty) {
      _showToast(l10n.addressDetailRequired);
      return;
    }

    final payload = MallAddressSaveRequest(
      receiverName: receiver,
      receiverPhone: phone,
      provinceName: region.provinceName,
      provinceCode: region.provinceCode,
      cityName: region.cityName,
      cityCode: region.cityCode,
      districtName: region.districtName,
      districtCode: region.districtCode,
      detailAddress: detail,
      isDefault: _isDefault,
    );

    setState(() => _saving = true);
    try {
      final api = ref.read(mallTradeApiProvider);
      final saved = _isEditing
          ? await api.updateAddress(widget.addressId!.trim(), payload)
          : await api.createAddress(payload);
      if (!mounted) {
        return;
      }
      if (widget.selectAfterSave) {
        ref.read(selectedCheckoutAddressProvider.notifier).setSelected(saved);
      }
      context.pop(true);
    } on AppApiException catch (error) {
      if (error.code == AppErrorCodes.mallAddressLimitExceeded) {
        _showToast(l10n.addressLimitExceeded);
      } else {
        _showToast(
          error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
        );
      }
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final regionText = _region?.displayText ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? l10n.addressEditTitle : l10n.addressCreateTitle,
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: <Widget>[
                          TextField(
                            key: const ValueKey<String>(
                              'mall_address_receiver_input',
                            ),
                            controller: _receiverController,
                            maxLength: 64,
                            decoration: InputDecoration(
                              labelText: l10n.addressReceiverLabel,
                              hintText: l10n.addressReceiverHint,
                              counterText: '',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const ValueKey<String>(
                              'mall_address_phone_input',
                            ),
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            maxLength: 11,
                            decoration: InputDecoration(
                              labelText: l10n.addressPhoneLabel,
                              hintText: l10n.addressPhoneHint,
                              counterText: '',
                            ),
                          ),
                          const SizedBox(height: 8),
                          ListTile(
                            key: const ValueKey<String>(
                              'mall_address_region_tile',
                            ),
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              l10n.addressRegionLabel,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.textSecondary,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                regionText.isNotEmpty
                                    ? regionText
                                    : l10n.addressRegionHint,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: regionText.isNotEmpty
                                      ? tokens.textPrimary
                                      : tokens.textSecondary,
                                ),
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => unawaited(_pickRegion()),
                          ),
                          Divider(height: 1, color: tokens.border),
                          const SizedBox(height: 8),
                          TextField(
                            key: const ValueKey<String>(
                              'mall_address_detail_input',
                            ),
                            controller: _detailController,
                            maxLines: 2,
                            maxLength: 255,
                            decoration: InputDecoration(
                              labelText: l10n.addressDetailLabel,
                              hintText: l10n.addressDetailHint,
                              counterText: '',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: SwitchListTile(
                      key: const ValueKey<String>(
                        'mall_address_default_switch',
                      ),
                      title: Text(l10n.addressDefaultSwitchLabel),
                      value: _isDefault,
                      onChanged: (value) => setState(() => _isDefault = value),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const ValueKey<String>('mall_address_save_button'),
                    onPressed: _saving ? null : () => unawaited(_save()),
                    child: Text(l10n.addressSaveAction),
                  ),
                ],
              ),
      ),
    );
  }
}
