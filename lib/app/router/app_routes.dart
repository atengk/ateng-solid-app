/// 全应用路由路径常量与回跳目标安全清洗工具。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

/// 应用标准路由路径常量表。
final class AppRoutes {
  const AppRoutes._();

  /// 隐私冷启动门禁页（未同意前强制拦截落地）。
  static const String privacyGate = '/privacy-gate';

  /// 离线动态合规文档页前缀（支持 `terms` / `privacy` / `sdk-list`，显式豁免隐私门禁）。
  static const String legalPrefix = '/legal';

  /// 用户服务协议路由。
  static const String legalTerms = '/legal/terms';

  /// 隐私保护政策路由。
  static const String legalPrivacy = '/legal/privacy';

  /// 第三方 SDK 清单路由。
  static const String legalSdkList = '/legal/sdk-list';

  /// 首页（静态分支）。
  static const String home = '/home';

  /// 分类（可选商城分支占位常量，纯会员态下访问自动重定向回首页）。
  static const String category = '/category';

  /// 购物车（可选商城分支占位常量，纯会员态下访问自动重定向回首页）。
  static const String cart = '/cart';

  /// 我的（静态分支）。
  static const String mine = '/mine';

  /// 平台聚合门店切换器。
  static const String stores = '/stores';

  /// 登录页路径。
  static const String login = '/login';

  /// 个人资料与头像编辑页（需登录）。
  static const String memberProfile = '/member/profile';

  /// 账号与安全中心页（需登录）。
  static const String memberSecurity = '/member/security';

  /// 即时自助注销向导页（需登录）。
  static const String memberAccountDelete = '/member/account-delete';

  /// 设置中心页（游客可达）。
  static const String settings = '/settings';

  /// 关于与工信部双备案页（游客可达）。
  static const String about = '/about';

  /// 原生扫一扫与深链解析页（游客可达）。
  static const String scanner = '/scanner';

  /// 商城二级路由统一前缀。
  static const String mallPrefix = '/mall';

  /// 判断路径是否强制要求已登录会话。
  static bool requiresAuth(String path) {
    final normalized = path.trim();
    return normalized == memberProfile ||
        normalized == memberSecurity ||
        normalized == memberAccountDelete;
  }

  /// 构造安全防嵌套的登录页路由地址（可选携带 `redirect` 与 `reauth=1`）。
  static String buildLoginLocation({String? redirect, bool reauth = false}) {
    final safeRedirect = sanitizeRedirectTarget(redirect);
    final query = <String, String>{
      if (safeRedirect != home) 'redirect': safeRedirect,
      if (reauth) 'reauth': '1',
    };
    return Uri(
      path: login,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// 判断路径是否属于商城独占路由。
  static bool isMallRoute(String path) {
    final normalized = path.trim();
    return normalized == category ||
        normalized == cart ||
        normalized == mallPrefix ||
        normalized.startsWith('$mallPrefix/');
  }

  /// 判断路径是否属于豁免隐私门禁的合规文档路由。
  static bool isLegalRoute(String path) {
    final normalized = path.trim();
    return normalized == legalPrefix || normalized.startsWith('$legalPrefix/');
  }

  /// 清洗登录后或深链回跳目标，防开放重定向与回跳死循环。
  ///
  /// 仅允许以单个 `/` 开头的站内相对路径，并显式阻断 `/login` 与 `/privacy-gate`。
  static String sanitizeRedirectTarget(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty ||
        !trimmed.startsWith('/') ||
        trimmed.startsWith('//')) {
      return home;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.hasScheme || uri.hasAuthority) {
      return home;
    }
    final path = uri.path;
    if (path == login || path == privacyGate) {
      return home;
    }
    return trimmed;
  }
}
