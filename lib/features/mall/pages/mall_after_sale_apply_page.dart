/// 整单售后申请页（路由：`/mall/after-sales/apply`，受登录守卫保护）。
///
/// 关键约束：
/// 1. 严格按关联订单主状态自动锁定售后类型（`PENDING_SHIP` -> 仅退款，
///    `SHIPPED`/`COMPLETED` -> 退货退款）；
/// 2. 凭证最多 6 张、单张 <= 5MB、仅 JPG/JPEG/PNG/WEBP（相册零宽泛权限，拍照前先弹用途说明）；
/// 3. 相册/相机/权限申请全部外跳动作包裹 `appLockProvider.notifier.runSuspended`；
/// 4. 提交申请仅传服务端返回的相对对象键 `evidenceKeys`，严禁透传预签名 URL。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/platform/image_picker_facade.dart';
import '../../../core/platform/permission_service.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../member/providers/app_lock_provider.dart';
import '../data/mall_after_sale_api.dart';
import '../data/mall_after_sale_models.dart';
import '../data/mall_order_api.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../utils/after_sale_rules.dart';
import '../widgets/solid_image_gallery.dart';

/// 整单售后申请页面。
class MallAfterSaleApplyPage extends ConsumerStatefulWidget {
  /// 构造售后申请页面。
  const MallAfterSaleApplyPage({super.key, required this.orderNo});

  /// 关联商城订单号。
  final String orderNo;

  @override
  ConsumerState<MallAfterSaleApplyPage> createState() =>
      _MallAfterSaleApplyPageState();
}

class _MallAfterSaleApplyPageState
    extends ConsumerState<MallAfterSaleApplyPage> {
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  MallOrder? _order;
  MallAfterSaleType? _lockedType;
  final List<MallMediaUpload> _uploadedEvidences = <MallMediaUpload>[];

  bool _loading = true;
  bool _hasError = false;
  bool _uploading = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadOrder());
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _loadOrder() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final order = await ref
          .read(mallOrderApiProvider)
          .getOrderDetail(widget.orderNo);
      if (!mounted) {
        return;
      }
      setState(() {
        _order = order;
        _lockedType = resolveLockedAfterSaleType(order.status);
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

  void _showToast(String message, {SnackBarAction? action}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _pickFromGallery() async {
    final l10n = MallL10n.of(context);
    final remaining = maxEvidenceCount - _uploadedEvidences.length;
    if (remaining <= 0) {
      _showToast(l10n.afterSaleEvidenceLimitReached);
      return;
    }
    if (_uploading) {
      return;
    }
    try {
      final files = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref
                .read(imagePickerFacadeProvider)
                .pickEvidenceImages(
                  source: ImageSource.gallery,
                  remainingSlots: remaining,
                ),
          );
      if (!mounted || files.isEmpty) {
        return;
      }
      await _validateAndUploadFiles(files, l10n);
    } catch (_) {
      _showToast(l10n.afterSaleEvidenceUploadFailed);
    }
  }

  Future<void> _pickFromCamera() async {
    final l10n = MallL10n.of(context);
    if (_uploadedEvidences.length >= maxEvidenceCount) {
      _showToast(l10n.afterSaleEvidenceLimitReached);
      return;
    }
    if (_uploading) {
      return;
    }

    final permission = ref.read(permissionServiceProvider);
    var status = await permission.checkCameraStatus();
    if (!mounted) {
      return;
    }

    if (status != AppPermissionStatus.granted) {
      // 拍照前强制展示前置相机用途说明弹窗。
      final agreed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const ValueKey<String>('after_sale_camera_rationale_dialog'),
          title: Text(l10n.afterSaleCameraRationaleTitle),
          content: Text(l10n.afterSaleCameraRationaleBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const ValueKey<String>(
                'after_sale_camera_rationale_confirm',
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.confirm),
            ),
          ],
        ),
      );
      if (agreed != true || !mounted) {
        return;
      }

      status = await ref
          .read(appLockProvider.notifier)
          .runSuspended(permission.requestCameraPermission);
      if (!mounted) {
        return;
      }
      if (status == AppPermissionStatus.permanentlyDenied ||
          status == AppPermissionStatus.restricted) {
        _showToast(
          l10n.afterSaleCameraRationaleBody,
          action: SnackBarAction(
            label: l10n.afterSaleOpenSettings,
            onPressed: () => unawaited(
              ref
                  .read(appLockProvider.notifier)
                  .runSuspended(permission.openSystemSettings),
            ),
          ),
        );
        return;
      }
      if (status != AppPermissionStatus.granted) {
        return;
      }
    }

    try {
      final files = await ref
          .read(appLockProvider.notifier)
          .runSuspended(
            () => ref
                .read(imagePickerFacadeProvider)
                .pickEvidenceImages(
                  source: ImageSource.camera,
                  remainingSlots: 1,
                ),
          );
      if (!mounted || files.isEmpty) {
        return;
      }
      await _validateAndUploadFiles(files, l10n);
    } catch (_) {
      _showToast(l10n.afterSaleEvidenceUploadFailed);
    }
  }

  Future<void> _validateAndUploadFiles(
    List<PickedImageFile> files,
    MallL10n l10n,
  ) async {
    setState(() => _uploading = true);
    try {
      for (final file in files) {
        if (_uploadedEvidences.length >= maxEvidenceCount) {
          _showToast(l10n.afterSaleEvidenceLimitReached);
          break;
        }
        final validationError = validateEvidenceImage(file);
        if (validationError != null) {
          final message = switch (validationError) {
            EvidenceImageValidationError.emptyFile => l10n.evidenceEmptyFile,
            EvidenceImageValidationError.unsupportedFormat =>
              l10n.evidenceUnsupportedFormat,
            EvidenceImageValidationError.fileTooLarge => l10n.evidenceTooLarge,
          };
          _showToast(message);
          continue;
        }
        final uploaded = await ref
            .read(mallAfterSaleApiProvider)
            .uploadEvidence(file);
        if (!mounted) {
          return;
        }
        setState(() => _uploadedEvidences.add(uploaded));
      }
    } on AppApiException catch (error) {
      _showToast(
        error.code == AppErrorCodes.mallAfterSaleEvidenceInvalid
            ? l10n.errAfterSaleEvidenceInvalid
            : (error.message.trim().isNotEmpty
                  ? error.message
                  : l10n.afterSaleEvidenceUploadFailed),
      );
    } catch (_) {
      _showToast(l10n.afterSaleEvidenceUploadFailed);
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_submitting || _uploading) {
      return;
    }
    final l10n = MallL10n.of(context);
    final lockedType = _lockedType;
    if (lockedType == null) {
      _showToast(l10n.afterSaleOrderNotEligible);
      return;
    }
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      _showToast(l10n.afterSaleReasonRequired);
      return;
    }

    // 严格清洗仅传相对对象键，显式拦截任意预签名 URL。
    final cleanKeys = sanitizeEvidenceKeys(
      _uploadedEvidences.map((item) => item.objectKey),
    );

    setState(() => _submitting = true);
    try {
      final created = await ref
          .read(mallAfterSaleApiProvider)
          .applyAfterSale(
            MallAfterSaleApplyRequest(
              orderNo: widget.orderNo,
              afterSaleType: lockedType,
              reason: reason,
              description: _descController.text,
              evidenceKeys: cleanKeys,
            ),
          );
      if (!mounted) {
        return;
      }
      context.pushReplacement(
        AppRoutes.mallAfterSaleDetailPath(created.afterSaleNo),
      );
    } on AppApiException catch (error) {
      final message = switch (error.code) {
        AppErrorCodes.mallOrderHasActiveAfterSale =>
          l10n.errOrderHasActiveAfterSale,
        AppErrorCodes.mallAfterSaleDuplicate => l10n.errAfterSaleDuplicate,
        AppErrorCodes.mallAfterSaleWindowExpired =>
          l10n.errAfterSaleWindowExpired,
        AppErrorCodes.mallAfterSaleStateNotAllowed =>
          l10n.errAfterSaleStateNotAllowed,
        AppErrorCodes.mallAfterSaleEvidenceInvalid =>
          l10n.errAfterSaleEvidenceInvalid,
        _ =>
          error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
      };
      _showToast(message);
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final order = _order;
    final lockedType = _lockedType;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.afterSaleApplyTitle)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_hasError || order == null)
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.orderDetailLoadFailed,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: _loadOrder,
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            : lockedType == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.afterSaleOrderNotEligible,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                ),
              )
            : _buildFormBody(order, lockedType, baseUrl, l10n, tokens),
      ),
      bottomNavigationBar: (order != null && lockedType != null)
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  key: const ValueKey<String>('after_sale_submit_button'),
                  onPressed: (_submitting || _uploading)
                      ? null
                      : () => unawaited(_submit()),
                  child: Text(l10n.afterSaleSubmitAction),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildFormBody(
    MallOrder order,
    MallAfterSaleType lockedType,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final quickReasons = lockedType == MallAfterSaleType.returnRefund
        ? l10n.returnRefundQuickReasons
        : l10n.refundOnlyQuickReasons;
    final galleryItems = <SolidGalleryItem>[
      for (final item in _uploadedEvidences) SolidGalleryItem(url: item.url),
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        Card(
          key: const ValueKey<String>('after_sale_locked_type'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        lockedType == MallAfterSaleType.returnRefund
                            ? l10n.afterSaleTypeReturnRefund
                            : l10n.afterSaleTypeRefundOnly,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: tokens.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      MoneyFormat.formatYuanString(
                        order.payAmount,
                        withSymbol: true,
                      ),
                      style: SolidTheme.tabularFigures(
                        TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: tokens.price,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.afterSaleTypeLockedHint,
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.afterSaleReasonLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (var i = 0; i < quickReasons.length; i++)
                      ChoiceChip(
                        key: ValueKey<String>('after_sale_reason_chip_$i'),
                        label: Text(quickReasons[i]),
                        selected:
                            _reasonController.text.trim() == quickReasons[i],
                        onSelected: (_) => setState(
                          () => _reasonController.text = quickReasons[i],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey<String>('after_sale_reason_input'),
                  controller: _reasonController,
                  maxLength: 255,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.afterSaleReasonHint,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey<String>('after_sale_desc_input'),
                  controller: _descController,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: InputDecoration(
                    labelText: l10n.afterSaleDescLabel,
                    hintText: l10n.afterSaleDescHint,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.afterSaleEvidenceTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    for (var i = 0; i < _uploadedEvidences.length; i++)
                      Stack(
                        children: <Widget>[
                          GestureDetector(
                            onTap: () => unawaited(
                              showSolidImageGallery(
                                context,
                                items: galleryItems,
                                baseUrl: baseUrl,
                                initialIndex: i,
                              ),
                            ),
                            child: SolidNetworkImage(
                              url: _uploadedEvidences[i].url,
                              baseUrl: baseUrl,
                              width: 84,
                              height: 84,
                              memCacheWidth: 240,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              key: ValueKey<String>(
                                'after_sale_evidence_remove_$i',
                              ),
                              onTap: () => setState(
                                () => _uploadedEvidences.removeAt(i),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Color(0xB3000000),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (_uploadedEvidences.length < maxEvidenceCount) ...<Widget>[
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey<String>(
                            'after_sale_pick_gallery',
                          ),
                          onPressed: _uploading
                              ? null
                              : () => unawaited(_pickFromGallery()),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(l10n.afterSalePickGallery),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey<String>('after_sale_pick_camera'),
                          onPressed: _uploading
                              ? null
                              : () => unawaited(_pickFromCamera()),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(l10n.afterSalePickCamera),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
