/// 原生 App 实例品牌与双商店备案配置单一真源（Precision Slate & Cobalt 基因）。
///
/// 集中维护品牌展示名称、本地存储命名空间前缀、URL Scheme、兜底包名、
/// 三态主标策略、主色与工信部双备案槽位，供主题令牌、品牌主标、路由解析、
/// 平台门面、合规文档模板与关于页面统一消费。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

/// 品牌图形主标渲染模式。
enum BrandMarkMode {
  /// 默认三阶精密基座矢量图形（由零依赖 `CustomPainter` 绘制）。
  defaultMark,

  /// 首字母几何徽标模式（无定制图片资源时的白标降级态）。
  monogram,

  /// 自定义品牌图片资源模式（资源路径为空时自动降级为首字母徽标）。
  custom,
}

/// 实例品牌配置不可变模型。
final class BrandConfig {
  /// 构造品牌配置实例。
  const BrandConfig({
    required this.shortName,
    required this.appTitle,
    required this.storagePrefix,
    required this.urlScheme,
    required this.defaultPackageName,
    required this.markMode,
    required this.customLogoAsset,
    required this.primaryColorLight,
    required this.primaryColorDark,
    required this.legalEntityName,
    required this.supportEmail,
    required this.icpRecordNo,
    required this.appFilingNo,
    required this.filingQueryUrl,
  });

  /// 品牌短名称（用于首字母徽标提取、品牌组合标与正文插值）。
  final String shortName;

  /// 应用默认显示标题。
  final String appTitle;

  /// 本地非敏感持久化键统一命名空间前缀。
  final String storagePrefix;

  /// 自定义深链与支付回跳 URL Scheme（不含 `://`）。
  final String urlScheme;

  /// 兜底应用包名或 Bundle ID（原生通道读取失败时使用）。
  final String defaultPackageName;

  /// 图形主标渲染模式。
  final BrandMarkMode markMode;

  /// 自定义图形资源路径（仅在 [markMode] 为 [BrandMarkMode.custom] 时使用）。
  final String customLogoAsset;

  /// 浅色模式品牌主色（Cobalt Blue `#1D4ED8`）。
  final Color primaryColorLight;

  /// 深色模式品牌主色（Cobalt Blue Dark `#3B82F6`）。
  final Color primaryColorDark;

  /// 运营主体法定名称（用于协议、隐私政策与关于页展示）。
  final String legalEntityName;

  /// 客服与合规申诉邮箱占位值。
  final String supportEmail;

  /// 域名 ICP 备案号（国内合规公示槽位，留空时展示待配置占位提示）。
  final String icpRecordNo;

  /// 工信部 APP 备案号（国内应用商店上架刚需槽位）。
  final String appFilingNo;

  /// 工信部官方备案查询地址。
  final String filingQueryUrl;

  /// 默认全站唯一实例品牌配置。
  static const BrandConfig current = BrandConfig(
    shortName: 'Ateng Solid',
    appTitle: 'Ateng Solid',
    storagePrefix: 'solid_app',
    urlScheme: 'atengsolid',
    defaultPackageName: 'io.github.atengk.solid.app',
    markMode: BrandMarkMode.defaultMark,
    customLogoAsset: '',
    primaryColorLight: Color(0xFF1D4ED8),
    primaryColorDark: Color(0xFF3B82F6),
    legalEntityName: 'YOUR_LEGAL_ENTITY_NAME',
    supportEmail: 'support@example.com',
    icpRecordNo: '',
    appFilingNo: '',
    filingQueryUrl: 'https://beian.miit.gov.cn',
  );

  /// 生成带实例命名空间前缀的本地存储键名。
  String storageKey(String suffix) => '${storagePrefix}_$suffix';

  /// 提取用于首字母几何徽标的单字符标识（空值兜底 `'A'`）。
  String resolveMonogram() {
    final trimmed = shortName.trim();
    if (trimmed.isEmpty) {
      return 'A';
    }
    final first = String.fromCharCode(trimmed.runes.first);
    return RegExp(r'^[a-zA-Z]$').hasMatch(first) ? first.toUpperCase() : first;
  }
}
