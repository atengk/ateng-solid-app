/// 整单售后详情页（路由：`/mall/after-sales/:afterSaleNo`，受登录守卫保护）。
///
/// 核心能力：
/// - 展示审核备注、退款进度与商品快照；
/// - 复用全屏双指缩放画廊预览 2 小时 inline 预签名凭证图 `evidenceUrls`；
/// - 退货物流回填严格门控于 `RETURN_REFUND && APPROVED` 态；
/// - 撤销申请严格门控于 `APPLIED` 或 `RETURN_REFUND && APPROVED` 态。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_result.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_after_sale_api.dart';
import '../data/mall_after_sale_models.dart';
import '../l10n/mall_l10n.dart';
import '../utils/after_sale_rules.dart';
import '../widgets/solid_image_gallery.dart';

/// 整单售后详情页。
class MallAfterSaleDetailPage extends ConsumerStatefulWidget {
  /// 构造售后详情页。
  const MallAfterSaleDetailPage({super.key, required this.afterSaleNo});

  /// 售后业务单号。
  final String afterSaleNo;

  @override
  ConsumerState<MallAfterSaleDetailPage> createState() =>
      _MallAfterSaleDetailPageState();
}

class _MallAfterSaleDetailPageState
    extends ConsumerState<MallAfterSaleDetailPage> {
  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _returnNoController = TextEditingController();

  MallAfterSale? _detail;
  bool _loading = true;
  bool _hasError = false;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_loadDetail(initial: true));
    });
  }

  @override
  void dispose() {
    _companyController.dispose();
    _returnNoController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail({bool initial = false}) async {
    if (initial) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }
    try {
      final detail = await ref
          .read(mallAfterSaleApiProvider)
          .getAfterSaleDetail(widget.afterSaleNo);
      if (!mounted) {
        return;
      }
      if (_companyController.text.isEmpty && detail.returnCompany.isNotEmpty) {
        _companyController.text = detail.returnCompany;
      }
      if (_returnNoController.text.isEmpty && detail.returnNo.isNotEmpty) {
        _returnNoController.text = detail.returnNo;
      }
      setState(() {
        _detail = detail;
        _loading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        if (initial || _detail == null) {
          _hasError = true;
        }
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

  Future<void> _submitLogistics(MallAfterSale detail) async {
    final l10n = MallL10n.of(context);
    final company = _companyController.text.trim();
    final returnNo = _returnNoController.text.trim();
    if (company.isEmpty || returnNo.isEmpty) {
      _showToast(l10n.afterSaleLogisticsRequired);
      return;
    }
    setState(() => _mutating = true);
    try {
      final updated = await ref
          .read(mallAfterSaleApiProvider)
          .submitReturnLogistics(
            detail.afterSaleNo,
            MallAfterSaleReturnLogisticsRequest(
              returnCompany: company,
              returnNo: returnNo,
            ),
          );
      if (!mounted) {
        return;
      }
      setState(() => _detail = updated);
      _showToast(l10n.afterSaleLogisticsSaved);
    } on AppApiException catch (error) {
      _showToast(
        error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
      );
      await _loadDetail();
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _mutating = false);
      }
    }
  }

  Future<void> _cancelAfterSale(MallAfterSale detail) async {
    final l10n = MallL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.afterSaleCancelConfirmTitle),
        content: Text(l10n.afterSaleCancelConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey<String>('after_sale_cancel_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _mutating = true);
    try {
      final updated = await ref
          .read(mallAfterSaleApiProvider)
          .cancelAfterSale(detail.afterSaleNo);
      if (!mounted) {
        return;
      }
      setState(() => _detail = updated);
      _showToast(l10n.afterSaleCancelSuccess);
    } on AppApiException catch (error) {
      _showToast(
        error.message.trim().isNotEmpty ? error.message : l10n.actionFailed,
      );
      await _loadDetail();
    } catch (_) {
      _showToast(l10n.actionFailed);
    } finally {
      if (mounted) {
        setState(() => _mutating = false);
      }
    }
  }

  String _statusLabel(MallAfterSaleStatus status, MallL10n l10n) =>
      switch (status) {
        MallAfterSaleStatus.applied => l10n.afterSaleStatusApplied,
        MallAfterSaleStatus.approved => l10n.afterSaleStatusApproved,
        MallAfterSaleStatus.refunding => l10n.afterSaleStatusRefunding,
        MallAfterSaleStatus.refunded => l10n.afterSaleStatusRefunded,
        MallAfterSaleStatus.rejected => l10n.afterSaleStatusRejected,
        MallAfterSaleStatus.canceled => l10n.afterSaleStatusCanceled,
      };

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      if (previous?.config?.effectiveTenantId !=
              next.config?.effectiveTenantId &&
          next.status == BootStatus.ready) {
        unawaited(_loadDetail(initial: true));
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final baseUrl = ref.watch(apiClientProvider).baseUrl;
    final detail = _detail;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.afterSaleDetailTitle)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_hasError || detail == null)
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.afterSaleDetailLoadFailed,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => _loadDetail(initial: true),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadDetail,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(14),
                  children: <Widget>[
                    _buildStatusBanner(detail, l10n, tokens),
                    if (detail.evidenceUrls.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      _buildEvidenceCard(detail, baseUrl, l10n, tokens),
                    ],
                    if (canSubmitReturnLogistics(detail)) ...<Widget>[
                      const SizedBox(height: 12),
                      _buildReturnLogisticsForm(detail, l10n, tokens),
                    ] else if (detail.returnCompany.isNotEmpty ||
                        detail.returnNo.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.local_shipping_outlined,
                            color: tokens.primary,
                          ),
                          title: Text(detail.returnCompany),
                          subtitle: Text(
                            detail.returnNo,
                            style: SolidTheme.tabularFigures(
                              TextStyle(color: tokens.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (detail.items.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      _buildItemsCard(detail, baseUrl, l10n, tokens),
                    ],
                    const SizedBox(height: 12),
                    _buildMetaCard(detail, l10n, tokens),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: (detail != null && canCancelAfterSale(detail))
          ? Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                border: Border(top: BorderSide(color: tokens.border)),
              ),
              child: SafeArea(
                top: false,
                child: OutlinedButton(
                  key: const ValueKey<String>('after_sale_cancel_button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.price,
                    side: BorderSide(
                      color: tokens.price.withValues(alpha: 0.45),
                    ),
                  ),
                  onPressed: _mutating
                      ? null
                      : () => unawaited(_cancelAfterSale(detail)),
                  child: Text(l10n.afterSaleCancelAction),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildStatusBanner(
    MallAfterSale detail,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final fgColor = switch (detail.status) {
      MallAfterSaleStatus.refunded => tokens.success,
      MallAfterSaleStatus.rejected => tokens.price,
      MallAfterSaleStatus.canceled => tokens.textSecondary,
      _ => tokens.primary,
    };

    return Card(
      color: tokens.primarySoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _statusLabel(detail.status, l10n),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: fgColor,
                    ),
                  ),
                ),
                Text(
                  MoneyFormat.formatYuanString(
                    detail.refundAmount,
                    withSymbol: true,
                  ),
                  style: SolidTheme.tabularFigures(
                    TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: tokens.price,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              detail.afterSaleType == MallAfterSaleType.returnRefund
                  ? l10n.afterSaleTypeReturnRefund
                  : l10n.afterSaleTypeRefundOnly,
              style: TextStyle(fontSize: 13, color: tokens.textSecondary),
            ),
            if (detail.auditRemark.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '${l10n.afterSaleAuditRemarkLabel}：${detail.auditRemark}',
                style: TextStyle(fontSize: 13, color: tokens.textPrimary),
              ),
            ],
            if (detail.refundFailReason.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                '${l10n.afterSaleRefundFailLabel}：${detail.refundFailReason}',
                style: TextStyle(fontSize: 13, color: tokens.price),
              ),
            ],
            if (detail.returnInstructions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                '${l10n.afterSaleReturnInstructionsLabel}：${detail.returnInstructions}',
                style: TextStyle(fontSize: 13, color: tokens.textPrimary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEvidenceCard(
    MallAfterSale detail,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final galleryItems = <SolidGalleryItem>[
      for (final url in detail.evidenceUrls) SolidGalleryItem(url: url),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.afterSaleEvidencePreviewTitle,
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
                for (var i = 0; i < detail.evidenceUrls.length; i++)
                  GestureDetector(
                    key: ValueKey<String>('after_sale_evidence_thumb_$i'),
                    onTap: () => unawaited(
                      showSolidImageGallery(
                        context,
                        items: galleryItems,
                        baseUrl: baseUrl,
                        initialIndex: i,
                      ),
                    ),
                    child: SolidNetworkImage(
                      url: detail.evidenceUrls[i],
                      baseUrl: baseUrl,
                      width: 84,
                      height: 84,
                      memCacheWidth: 240,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReturnLogisticsForm(
    MallAfterSale detail,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      key: const ValueKey<String>('after_sale_return_logistics_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.afterSaleReturnLogisticsTitle,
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
                for (var i = 0; i < commonReturnExpressCompanies.length; i++)
                  ActionChip(
                    key: ValueKey<String>('after_sale_express_chip_$i'),
                    label: Text(commonReturnExpressCompanies[i]),
                    onPressed: () => setState(
                      () => _companyController.text =
                          commonReturnExpressCompanies[i],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('after_sale_return_company_input'),
              controller: _companyController,
              maxLength: 64,
              decoration: InputDecoration(
                labelText: l10n.afterSaleReturnCompanyLabel,
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('after_sale_return_no_input'),
              controller: _returnNoController,
              maxLength: 64,
              decoration: InputDecoration(
                labelText: l10n.afterSaleReturnNoLabel,
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey<String>('after_sale_submit_logistics_button'),
              onPressed: _mutating
                  ? null
                  : () => unawaited(_submitLogistics(detail)),
              child: Text(l10n.afterSaleSubmitLogisticsAction),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsCard(
    MallAfterSale detail,
    String baseUrl,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.checkoutItemsTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < detail.items.length; i++) ...<Widget>[
              Row(
                children: <Widget>[
                  SolidNetworkImage(
                    url: detail.items[i].imageUrl,
                    baseUrl: baseUrl,
                    width: 56,
                    height: 56,
                    memCacheWidth: 160,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          detail.items[i].spuName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '× ${detail.items[i].qty}',
                          style: SolidTheme.tabularFigures(
                            TextStyle(
                              fontSize: 12.5,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (i < detail.items.length - 1)
                Divider(height: 16, color: tokens.border),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetaCard(
    MallAfterSale detail,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: <Widget>[
            _MetaRow(
              label: l10n.afterSaleNoLabel,
              value: detail.afterSaleNo,
              tabular: true,
            ),
            const SizedBox(height: 8),
            _MetaRow(
              label: l10n.orderNoLabel,
              value: detail.orderNo,
              tabular: true,
            ),
            if (detail.reason.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _MetaRow(label: l10n.afterSaleReasonLabel, value: detail.reason),
            ],
            if (detail.description.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _MetaRow(
                label: l10n.afterSaleDescLabel,
                value: detail.description,
              ),
            ],
            if (detail.payRefundNo.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _MetaRow(
                label: l10n.afterSalePayRefundNoLabel,
                value: detail.payRefundNo,
                tabular: true,
              ),
            ],
            if (detail.createTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _MetaRow(
                label: l10n.afterSaleCreateTimeLabel,
                value: detail.createTime,
                tabular: true,
              ),
            ],
            if (detail.auditTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _MetaRow(
                label: l10n.afterSaleAuditTimeLabel,
                value: detail.auditTime,
                tabular: true,
              ),
            ],
            if (detail.refundTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _MetaRow(
                label: l10n.afterSaleRefundTimeLabel,
                value: detail.refundTime,
                tabular: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    final style = TextStyle(fontSize: 13.5, color: tokens.textPrimary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 13.5, color: tokens.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: tabular ? SolidTheme.tabularFigures(style) : style,
          ),
        ),
      ],
    );
  }
}
