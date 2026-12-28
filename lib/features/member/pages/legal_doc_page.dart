/// 离线内置合规文档阅读页（显式豁免隐私门禁，支持断网与拒签态完整浏览）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/legal_docs_provider.dart';

/// 合规文档离线阅读页面。
class LegalDocPage extends ConsumerWidget {
  /// 构造合规文档页面。
  const LegalDocPage({super.key, required this.docType});

  /// 当前要展示的合规文档类型。
  final LegalDocType docType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.solidTokens;
    final brand = ref.watch(brandConfigProvider);
    final languageCode = Localizations.localeOf(context).languageCode;
    final doc = buildLegalDocument(
      type: docType,
      brand: brand,
      languageCode: languageCode,
    );

    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.legalOfflineBadge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.primary,
                            ),
                          ),
                        ),
                        Text(
                          l10n.legalUpdatedAt,
                          style: SolidTheme.tabularFigures(
                            TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _MetaRow(
                      label: l10n.legalEntityLabel,
                      value: doc.legalEntityName,
                    ),
                    _MetaRow(
                      label: l10n.legalContactLabel,
                      value: doc.supportEmail,
                    ),
                    _MetaRow(label: l10n.legalIcpLabel, value: doc.icpRecordNo),
                    _MetaRow(
                      label: l10n.legalAppFilingLabel,
                      value: doc.appFilingNo,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < doc.sections.length; i++) ...<Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${l10n.legalSectionPrefix('${i + 1}')} · ${doc.sections[i].title}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final paragraph in doc.sections[i].paragraphs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            paragraph,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
