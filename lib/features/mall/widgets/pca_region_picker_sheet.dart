/// 纯 Flutter 原生风格省市区三级联动底部选择器（零三方插件）。
///
/// 消费轻量化静态 [pcaRegions] 数据，支持编辑回显编码定位与三级联动重置。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../../../core/theme/solid_theme_tokens.dart';
import '../data/pca_regions.dart';
import '../l10n/mall_l10n.dart';

/// 选定后的省市区完整结果。
final class PcaRegionSelection {
  /// 构造省市区选择结果。
  const PcaRegionSelection({
    required this.provinceCode,
    required this.provinceName,
    required this.cityCode,
    required this.cityName,
    required this.districtCode,
    required this.districtName,
  });

  /// 省份编码。
  final String provinceCode;

  /// 省份名称。
  final String provinceName;

  /// 城市编码。
  final String cityCode;

  /// 城市名称。
  final String cityName;

  /// 区县编码。
  final String districtCode;

  /// 区县名称。
  final String districtName;

  /// 拼接展示文本。
  String get displayText => '$provinceName $cityName $districtName';
}

/// 打开底部三级行政区划联动选择器。
Future<PcaRegionSelection?> showPcaRegionPicker(
  BuildContext context, {
  String? initialProvinceCode,
  String? initialCityCode,
  String? initialDistrictCode,
}) {
  return showModalBottomSheet<PcaRegionSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PcaRegionPickerSheet(
      initialProvinceCode: initialProvinceCode,
      initialCityCode: initialCityCode,
      initialDistrictCode: initialDistrictCode,
    ),
  );
}

class _PcaRegionPickerSheet extends StatefulWidget {
  const _PcaRegionPickerSheet({
    this.initialProvinceCode,
    this.initialCityCode,
    this.initialDistrictCode,
  });

  final String? initialProvinceCode;
  final String? initialCityCode;
  final String? initialDistrictCode;

  @override
  State<_PcaRegionPickerSheet> createState() => _PcaRegionPickerSheetState();
}

class _PcaRegionPickerSheetState extends State<_PcaRegionPickerSheet> {
  late RegionOption _province;
  late RegionOption _city;
  late RegionOption _district;

  @override
  void initState() {
    super.initState();
    _province = _findByCode(pcaRegions, widget.initialProvinceCode);
    _city = _findByCode(_province.children, widget.initialCityCode);
    _district = _findByCode(_city.children, widget.initialDistrictCode);
  }

  RegionOption _findByCode(List<RegionOption> options, String? code) {
    final clean = code?.trim() ?? '';
    if (clean.isNotEmpty) {
      for (final item in options) {
        if (item.code == clean) {
          return item;
        }
      }
    }
    return options.first;
  }

  void _selectProvince(RegionOption option) {
    setState(() {
      _province = option;
      _city = option.children.first;
      _district = _city.children.first;
    });
  }

  void _selectCity(RegionOption option) {
    setState(() {
      _city = option;
      _district = option.children.first;
    });
  }

  void _selectDistrict(RegionOption option) {
    setState(() => _district = option);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;

    return Column(
      key: const ValueKey<String>('pca_region_picker_sheet'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
              Expanded(
                child: Text(
                  l10n.regionPickerTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              FilledButton.tonal(
                key: const ValueKey<String>('pca_picker_confirm'),
                onPressed: () => Navigator.of(context).pop(
                  PcaRegionSelection(
                    provinceCode: _province.code,
                    provinceName: _province.name,
                    cityCode: _city.code,
                    cityName: _city.name,
                    districtCode: _district.code,
                    districtName: _district.name,
                  ),
                ),
                child: Text(l10n.confirm),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: tokens.border),
        SizedBox(
          height: 300,
          child: Row(
            children: <Widget>[
              Expanded(
                child: _RegionColumn(
                  options: pcaRegions,
                  selectedCode: _province.code,
                  keyPrefix: 'pca_province',
                  onSelect: _selectProvince,
                ),
              ),
              VerticalDivider(width: 1, color: tokens.border),
              Expanded(
                child: _RegionColumn(
                  options: _province.children,
                  selectedCode: _city.code,
                  keyPrefix: 'pca_city',
                  onSelect: _selectCity,
                ),
              ),
              VerticalDivider(width: 1, color: tokens.border),
              Expanded(
                child: _RegionColumn(
                  options: _city.children,
                  selectedCode: _district.code,
                  keyPrefix: 'pca_district',
                  onSelect: _selectDistrict,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RegionColumn extends StatelessWidget {
  const _RegionColumn({
    required this.options,
    required this.selectedCode,
    required this.keyPrefix,
    required this.onSelect,
  });

  final List<RegionOption> options;
  final String selectedCode;
  final String keyPrefix;
  final ValueChanged<RegionOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.solidTokens;
    return ListView.builder(
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        final selected = option.code == selectedCode;
        return InkWell(
          key: ValueKey<String>('${keyPrefix}_${option.code}'),
          onTap: () => onSelect(option),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            color: selected ? tokens.primarySoft : Colors.transparent,
            child: Text(
              option.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? tokens.primary : tokens.textPrimary,
              ),
            ),
          ),
        );
      },
    );
  }
}
