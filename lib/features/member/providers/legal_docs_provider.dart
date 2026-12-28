/// 离线动态合规文档构建器（零网络依赖，支持中英文与品牌单源动态插值）。
///
/// 在未同意隐私协议、拒绝态或断网态下均可完整阅读：
/// - 用户服务协议（`/legal/terms`）
/// - 隐私保护政策（`/legal/privacy`）
/// - 第三方 SDK 清单（`/legal/sdk-list`，预埋 `EXT:MALL` 围栏便于单裁商城后自动清除冗余声明）
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import '../../../core/config/brand_config.dart';

/// 合规文档类型枚举。
enum LegalDocType {
  /// 用户服务协议。
  terms('terms'),

  /// 隐私保护政策。
  privacy('privacy'),

  /// 第三方 SDK 清单。
  sdkList('sdk-list');

  const LegalDocType(this.routeSlug);

  /// 路由参数 `:docType` 标识。
  final String routeSlug;

  /// 根据路由参数解析文档类型（未知标识返回 `null`）。
  static LegalDocType? fromSlug(String? slug) {
    return switch (slug?.trim().toLowerCase()) {
      'terms' => LegalDocType.terms,
      'privacy' => LegalDocType.privacy,
      'sdk-list' => LegalDocType.sdkList,
      _ => null,
    };
  }
}

/// 合规文档单个条款段落。
final class LegalDocSection {
  /// 构造条款段落。
  const LegalDocSection({required this.title, required this.paragraphs});

  /// 段落小标题。
  final String title;

  /// 正文段落列表。
  final List<String> paragraphs;
}

/// 离线渲染后的完整合规文档模型。
final class LegalDocument {
  /// 构造合规文档实例。
  const LegalDocument({
    required this.type,
    required this.title,
    required this.updatedAt,
    required this.brandName,
    required this.legalEntityName,
    required this.supportEmail,
    required this.icpRecordNo,
    required this.appFilingNo,
    required this.filingQueryUrl,
    required this.sections,
  });

  /// 文档类型。
  final LegalDocType type;

  /// 文档标题。
  final String title;

  /// 最近更新日期。
  final String updatedAt;

  /// 品牌短名称。
  final String brandName;

  /// 运营主体名称。
  final String legalEntityName;

  /// 客服与申诉邮箱。
  final String supportEmail;

  /// 域名 ICP 备案号（为空时展示待配置提示）。
  final String icpRecordNo;

  /// 工信部 APP 备案号（为空时展示待配置提示）。
  final String appFilingNo;

  /// 官方备案查询地址。
  final String filingQueryUrl;

  /// 结构化章节列表。
  final List<LegalDocSection> sections;
}

/// 根据文档类型、品牌配置与当前语言动态构建离线合规文档。
LegalDocument buildLegalDocument({
  required LegalDocType type,
  required BrandConfig brand,
  required String languageCode,
}) {
  final isEnglish = languageCode.toLowerCase().startsWith('en');
  final icp = brand.icpRecordNo.trim().isEmpty
      ? (isEnglish ? 'Pending configuration' : '待配置')
      : brand.icpRecordNo.trim();
  final appFiling = brand.appFilingNo.trim().isEmpty
      ? (isEnglish ? 'Pending configuration' : '待配置')
      : brand.appFilingNo.trim();

  final title = switch (type) {
    LegalDocType.terms => isEnglish ? 'Terms of Service' : '用户服务协议',
    LegalDocType.privacy => isEnglish ? 'Privacy Policy' : '隐私保护政策',
    LegalDocType.sdkList => isEnglish ? 'Third-Party SDKs' : '第三方 SDK 清单',
  };

  final sections = switch (type) {
    LegalDocType.terms =>
      isEnglish
          ? _buildEnglishTerms(brand, icp, appFiling)
          : _buildChineseTerms(brand, icp, appFiling),
    LegalDocType.privacy =>
      isEnglish
          ? _buildEnglishPrivacy(brand, icp, appFiling)
          : _buildChinesePrivacy(brand, icp, appFiling),
    LegalDocType.sdkList =>
      isEnglish ? _buildEnglishSdkList(brand) : _buildChineseSdkList(brand),
  };

  return LegalDocument(
    type: type,
    title: title,
    updatedAt: '2026-12-28',
    brandName: brand.shortName,
    legalEntityName: brand.legalEntityName,
    supportEmail: brand.supportEmail,
    icpRecordNo: icp,
    appFilingNo: appFiling,
    filingQueryUrl: brand.filingQueryUrl,
    sections: sections,
  );
}

List<LegalDocSection> _buildChineseTerms(
  BrandConfig brand,
  String icp,
  String appFiling,
) {
  return <LegalDocSection>[
    LegalDocSection(
      title: '协议范围与主体',
      paragraphs: <String>[
        '本协议是您与 ${brand.legalEntityName} 就使用“${brand.shortName}”原生移动应用（以下简称“本应用”）所订立的服务协议。',
        '本应用备案信息：ICP 备案号 $icp，APP 备案号 $appFiling，官方查询入口：${brand.filingQueryUrl}。',
      ],
    ),
    const LegalDocSection(
      title: '账号与会员服务',
      paragraphs: <String>[
        '您在同意本协议与隐私政策后，可按当前门店开放范围使用游客浏览、门店引导、会员登录、安全设置及自助账号注销等服务。',
        '在平台聚合多门店模式下，切换门店将严格执行单活会话隔离，确认切换后将注销原门店会话并清理本地临时缓存。',
      ],
    ),
    LegalDocSection(
      title: '合规使用与联系方式',
      paragraphs: <String>[
        '您不得利用本应用从事违法违规、侵害他人权益或破坏系统稳定性的行为。',
        '如对本协议有任何疑问、意见或申诉，请联系 ${brand.legalEntityName} 客服邮箱：${brand.supportEmail}。',
      ],
    ),
  ];
}

List<LegalDocSection> _buildEnglishTerms(
  BrandConfig brand,
  String icp,
  String appFiling,
) {
  return <LegalDocSection>[
    LegalDocSection(
      title: 'Scope and Operator',
      paragraphs: <String>[
        'These Terms govern your use of the ${brand.shortName} native mobile application operated by ${brand.legalEntityName}.',
        'Regulatory filing details: ICP Filing $icp, App Filing $appFiling. Official query portal: ${brand.filingQueryUrl}.',
      ],
    ),
    const LegalDocSection(
      title: 'Accounts and Store Isolation',
      paragraphs: <String>[
        'After accepting these Terms and the Privacy Policy, you may access guest browsing, store bootstrap, member authentication, security settings, and self-service account deletion according to the active store configuration.',
        'In multi-store aggregated mode, switching stores enforces single-active-session isolation by signing out of the previous session and clearing local caches.',
      ],
    ),
    LegalDocSection(
      title: 'Acceptable Use and Contact',
      paragraphs: <String>[
        'You agree not to misuse the service or interfere with application security and stability.',
        'For questions or appeals, contact ${brand.legalEntityName} at ${brand.supportEmail}.',
      ],
    ),
  ];
}

List<LegalDocSection> _buildChinesePrivacy(
  BrandConfig brand,
  String icp,
  String appFiling,
) {
  return <LegalDocSection>[
    LegalDocSection(
      title: '冷启动零抢跑承诺',
      paragraphs: <String>[
        '在您明确点击“同意并继续”之前，${brand.shortName}（运营主体：${brand.legalEntityName}）不会读取任何安全存储、不会初始化或注册任何第三方 SDK，也不会发起任何网络请求。',
        '若您暂不同意，应用不会强制退出或闪退，您仍可在离线状态下随时查阅用户协议、隐私政策与第三方 SDK 清单。',
      ],
    ),
    const LegalDocSection(
      title: '信息收集与本地安全保护',
      paragraphs: <String>[
        '同意后，我们仅在提供门店引导、会员身份认证、安全风控与偏好设置所必需的最小范围内处理会话令牌、所选门店 ID、主题语言偏好与必要的客户端版本/平台标识。',
        '会话令牌加密存储于系统 KeyStore（Android）或 Keychain（iOS），并在密钥损坏或卸载重装首次启动时自动清理异常数据并降级未登录态。',
      ],
    ),
    LegalDocSection(
      title: '您的权利与合规联系',
      paragraphs: <String>[
        '您享有查阅、更正个人信息、解绑第三方身份、退出登录与即时自助注销账号的权利。',
        '备案信息：ICP 备案号 $icp，APP 备案号 $appFiling。如有隐私问题或投诉，请联系：${brand.supportEmail}。',
      ],
    ),
  ];
}

List<LegalDocSection> _buildEnglishPrivacy(
  BrandConfig brand,
  String icp,
  String appFiling,
) {
  return <LegalDocSection>[
    LegalDocSection(
      title: 'Zero-Preemptive Cold Start',
      paragraphs: <String>[
        'Before you tap "Agree & Continue", ${brand.shortName} (operated by ${brand.legalEntityName}) does not read secure storage, does not register third-party SDKs, and does not initiate any network requests.',
        'If you decline, the app will not force-close; you may continue reading all legal documents offline at any time.',
      ],
    ),
    const LegalDocSection(
      title: 'Minimal Collection and Storage Security',
      paragraphs: <String>[
        'After consent, information is processed only as minimally required for store bootstrap, authentication, security protection, and appearance/language preferences.',
        'Session tokens are stored in platform secure storage (Android KeyStore / iOS Keychain) with automatic recovery on key corruption and residual Keychain cleanup on fresh reinstall.',
      ],
    ),
    LegalDocSection(
      title: 'Your Rights and Contact',
      paragraphs: <String>[
        'You may inspect or update your profile, manage linked identities, sign out, or request self-service account deletion.',
        'Filing info: ICP $icp, App Filing $appFiling. Privacy inquiries: ${brand.supportEmail}.',
      ],
    ),
  ];
}

List<LegalDocSection> _buildChineseSdkList(BrandConfig brand) {
  return <LegalDocSection>[
    LegalDocSection(
      title: '声明说明',
      paragraphs: <String>[
        '以下清单仅列明 ${brand.shortName}（运营主体：${brand.legalEntityName}）当前构建真实集成的第三方 SDK 与基础能力。所有涉及外部交互的 SDK 均严格在隐私同意后按需触发。',
      ],
    ),
    const LegalDocSection(
      title: '微信开放平台移动应用 SDK（fluwx）',
      paragraphs: <String>[
        '使用场景：仅在编译期配置微信开放平台 AppID 且用户同意隐私政策后懒注册，用于微信移动应用授权登录。',
        '处理信息：授权临时凭证（code）与应用跳转状态。',
      ],
    ),
    const LegalDocSection(
      title: 'Apple 登录能力（Sign in with Apple）',
      paragraphs: <String>[
        '使用场景：仅在 iOS 设备且后台开启 Apple 登录时由用户主动触发。',
        '处理信息：Apple 身份令牌（identityToken）及用户主动授权的昵称/邮箱。',
      ],
    ),
    const LegalDocSection(
      title: '相机扫码与本地生物识别（mobile_scanner / local_auth）',
      paragraphs: <String>[
        '使用场景：分别用于用户主动点击扫一扫解析受控深链与开启/核验生物识别应用锁，画面与生物特征仅在系统本地安全域内处理，不上传服务端。',
      ],
    ),
    // === EXT:MALL:START ===
    const LegalDocSection(
      title: '支付宝移动支付 SDK（tobias）',
      paragraphs: <String>[
        '使用场景：仅在商城闭环态消费者主动选择支付宝支付实物商品订单时调起。',
        '处理信息：支付订单签名参数字符串及支付结果回调状态。',
      ],
    ),
    const LegalDocSection(
      title: '微信支付能力与系统原生分享（fluwx / share_plus）',
      paragraphs: <String>[
        '使用场景：微信支付复用隐私同意后的微信开放平台移动应用注册态，用于实物商品订单支付；系统原生分享仅调用操作系统自带分享面板分享商品信息。',
        '处理信息：微信预支付会话参数与支付回调结果；系统原生分享不嵌入第三方统计或追踪 SDK。',
      ],
    ),
    // === EXT:MALL:END ===
    LegalDocSection(
      title: '联系与异议',
      paragraphs: <String>['如对上述清单有任何疑问，请联系客服邮箱：${brand.supportEmail}。'],
    ),
  ];
}

List<LegalDocSection> _buildEnglishSdkList(BrandConfig brand) {
  return <LegalDocSection>[
    LegalDocSection(
      title: 'Disclosure Scope',
      paragraphs: <String>[
        'This list discloses third-party SDKs and native capabilities actually integrated in the current ${brand.shortName} build (operator: ${brand.legalEntityName}). External SDKs are strictly initialized only after privacy consent.',
      ],
    ),
    const LegalDocSection(
      title: 'WeChat Open Platform SDK (fluwx)',
      paragraphs: <String>[
        'Purpose: Lazily registered only after privacy consent when WECHAT_APP_ID is configured, for optional WeChat App sign-in.',
        'Data processed: Authorization code and app-launch status.',
      ],
    ),
    const LegalDocSection(
      title: 'Sign in with Apple',
      paragraphs: <String>[
        'Purpose: Triggered on user action on iOS when Apple sign-in is enabled by the store bootstrap config.',
        'Data processed: Apple identityToken and optional user-granted profile fields.',
      ],
    ),
    const LegalDocSection(
      title: 'QR Scanner & Biometrics (mobile_scanner / local_auth)',
      paragraphs: <String>[
        'Purpose: User-initiated QR deep-link scanning and local biometric app-lock verification. Camera frames and biometric templates stay strictly on device.',
      ],
    ),
    // === EXT:MALL:START ===
    const LegalDocSection(
      title: 'Alipay Mobile Payment SDK (tobias)',
      paragraphs: <String>[
        'Purpose: Invoked only when a member chooses Alipay to pay for physical-goods orders in mall mode.',
        'Data processed: Signed payment order string and payment callback status.',
      ],
    ),
    const LegalDocSection(
      title: 'WeChat Pay & Native System Share (fluwx / share_plus)',
      paragraphs: <String>[
        'Purpose: WeChat Pay reuses the post-consent WeChat Open Platform registration for physical-goods orders. Native system sharing invokes the OS share sheet only.',
        'Data processed: WeChat prepay parameters and payment callback status; system sharing embeds no third-party analytics or tracking SDK.',
      ],
    ),
    // === EXT:MALL:END ===
    LegalDocSection(
      title: 'Contact',
      paragraphs: <String>[
        'Questions regarding this SDK list may be sent to ${brand.supportEmail}.',
      ],
    ),
  ];
}
