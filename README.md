# ateng-solid-app 跨平台原生 App 消费端

> 一句话定位：`ateng-solid` 官方 C 端跨平台原生移动应用（Flutter / Dart 3，Android + iOS 双原生一等公民），零代码生成、纯手写不可变契约与双应用商店合规骨架，完整交付 **12 条标准路由、4 级全局覆层与 18 项 `/app/**` 契约**，并预留可无残留裁剪的 `EXT:MALL` 扩展槽位。

---

## 0. 对外契约与能力全景速查矩阵

### 0.1 标准路由表（12 路由页）

| 功能域 | 路由路径 (`path`) | 隐私豁免 | 登录守卫 | 页面文件 | 关联接口 / 核心能力 | 锚定离线测试 |
| :--- | :--- | :---: | :---: | :--- | :--- | :--- |
| 合规启动 | `/privacy-gate` | 是 | 否 | `lib/features/member/pages/privacy_gate_page.dart` | 两阶段零抢跑、拒签态不闪退、Android 温和退出 / iOS 禁强制退出 | `test/app/privacy_and_router_shell_test.dart` |
| 离线合规 | `/legal/:docType` | **是** | 否 | `lib/features/member/pages/legal_doc_page.dart` | `terms` / `privacy` / `sdk-list` 品牌插值模板与 `EXT:MALL` 围栏 | `test/app/privacy_and_router_shell_test.dart` |
| 门店首页 | `/home`（Shell Tab 0） | 否 | 否 | `lib/features/member/pages/home_page.dart` | 游客/会员欢迎卡、门店切换入口、扫码快捷入口 | `test/app/privacy_and_router_shell_test.dart` |
| 个人中心 | `/mine`（Shell Tab 1） | 否 | 否 | `lib/features/member/pages/mine_page.dart` | 资料/安全/门店/扫码/设置/关于/合规文档入口与退登确认 | `test/features/member/login_profile_and_single_flight_test.dart` |
| 门店选择 | `/stores` | 否 | 否 | `lib/features/member/pages/stores_page.dart` | `GET /app/auth/tenants`、单活切店二次确认清态、`STANDALONE` 阻断 | `test/app/privacy_and_router_shell_test.dart` |
| 多渠道登录 | `/login` | 否 | 否 | `lib/features/member/pages/login_page.dart` | 短信/微信 App/iOS Apple/受控 Mock、`reauth=1` 复验回跳、协议强勾 | `test/features/member/login_profile_and_single_flight_test.dart` |
| 个人资料 | `/member/profile` | 否 | **是** | `lib/features/member/pages/member_profile_page.dart` | `GET/PUT /app/member/profile`、`POST /app/member/avatar`（`<= 2MB`） | `test/features/member/login_profile_and_single_flight_test.dart` |
| 安全中心 | `/member/security` | 否 | **是** | `lib/features/member/pages/member_security_page.dart` | Modal Bottom Sheet 绑手机、第三方身份管理、生物识别应用锁 | `test/features/member/security_and_account_delete_page_test.dart` |
| 自助注销 | `/member/account-delete` | 否 | **是** | `lib/features/member/pages/account_delete_page.dart` | 双轨注销、`127026` 阻断提示、`127027` 重认证直返、保留隐私与偏好 | `test/features/member/security_and_account_delete_page_test.dart` |
| 设置中心 | `/settings` | 否 | 否 | `lib/features/member/pages/settings_page.dart` | 外观/语言三态、安全清缓存、手动检查更新红点、权限用途说明 | `test/features/member/settings_scanner_about_and_update_test.dart` |
| 扫一扫 | `/scanner` | 否 | 否 | `lib/features/member/pages/scanner_page.dart` | 前置相机用途说明、永久拒绝跳设置、`EntryLinkParser` 防钓鱼分流 | `test/features/member/settings_scanner_about_and_update_test.dart` |
| 关于备案 | `/about` | 否 | 否 | `lib/features/member/pages/about_page.dart` | 实时版本与构建号、主体邮箱、ICP / APP 双备案外链查询 | `test/features/member/settings_scanner_about_and_update_test.dart` |

### 0.2 全局覆层优先级栈（4 级硬仲裁 + 可选弱提示）

| 优先级 | 覆层组件 | 触发条件与核心行为 | 锚定测试 |
| :---: | :--- | :--- | :--- |
| P1 | `PrivacyGatePage` | `privacyProvider != accepted`；未同意前零安全存储、零微信注册、零联网 | `test/integration/spec12b_cross_slice_integration_test.dart` |
| P2 | `BiometricLockOverlay` | 已登录且已开启锁，冷启动或后台满 `30 秒`；`PopScope` 屏蔽返回与逃生口退登 | `test/features/member/security_and_account_delete_page_test.dart` |
| P3 | `ForceUpdateOverlay` | `updateType == FORCE`；不可关闭、屏蔽返回键、仅调系统外链前往商店 | `test/features/member/settings_scanner_about_and_update_test.dart` |
| P4 | `BootFallbackOverlay` | `101005` / `127005-08` / `127023` / Release 缺 `API_BASE_URL`；进入 `/stores` 时自动让位 | `test/app/privacy_and_router_shell_test.dart` |
| P5 | `OptionalUpdateOverlay` | `updateType == OPTIONAL`；同日同版至多弱提示 1 次，关闭后红点常驻 | `test/core/entry_link_parser_and_version_test.dart` |

### 0.3 对接后端 18 项 `/app/**` 契约矩阵

| 分组 | 方法与路径 | 鉴权 | 模型 / API 方法 | 锚定测试 |
| :--- | :--- | :---: | :--- | :--- |
| 引导 | `GET /app/auth/boot-config` | 匿名 | `MemberBootConfig` / `getBootConfig` | `test/core/secure_storage_and_network_test.dart` |
| 门店 | `GET /app/auth/tenants` | 匿名 | `List<TenantSummary>` / `listPublicTenants` | `test/app/privacy_and_router_shell_test.dart` |
| 登录 | `POST /app/auth/wx-app/login` | 匿名 | `WxAppLoginPayload` ➔ `MemberLoginResult` | `test/features/member/member_auth_models_and_api_test.dart` |
| 登录 | `POST /app/auth/apple/login` | 匿名 | `AppleLoginPayload` ➔ `MemberLoginResult` | `test/features/member/member_auth_models_and_api_test.dart` |
| 短信 | `POST /app/auth/sms/send` | 按场景 | `SmsSendPayload` ➔ `MemberSmsSendResult` | `test/features/member/member_auth_models_and_api_test.dart` |
| 登录 | `POST /app/auth/sms/login` | 匿名 | `SmsLoginPayload` ➔ `MemberLoginResult` | `test/features/member/member_auth_models_and_api_test.dart` |
| 登录 | `POST /app/auth/mock/login` | 匿名 | `MockLoginPayload` ➔ `MemberLoginResult` | `test/features/member/member_auth_models_and_api_test.dart` |
| 更新 | `GET /app/auth/app-version/check` | 匿名 | `AppVersionCheckResult` / `checkAppVersion` | `test/core/entry_link_parser_and_version_test.dart` |
| 登出 | `POST /app/auth/logout` | 登录 | `logout`（远端失败不阻断本地清态） | `test/features/member/login_profile_and_single_flight_test.dart` |
| 资料 | `GET /app/member/profile` | 登录 | `MemberProfile` / `getProfile` | `test/features/member/member_auth_models_and_api_test.dart` |
| 资料 | `PUT /app/member/profile` | 登录 | `MemberProfileUpdatePayload` ➔ `MemberProfile` | `test/features/member/member_auth_models_and_api_test.dart` |
| 头像 | `POST /app/member/avatar` | 登录 | multipart `file` ➔ `MemberAvatarUploadResult` | `test/features/member/member_auth_models_and_api_test.dart` |
| 绑号 | `POST /app/member/bind-phone` | 登录 | `MemberBindPhonePayload` ➔ `MemberProfile` | `test/features/member/security_models_and_app_lock_test.dart` |
| 身份 | `GET /app/member/identities` | 登录 | `List<MemberBoundIdentity>` / `listIdentities` | `test/features/member/security_models_and_app_lock_test.dart` |
| 身份 | `POST /app/member/bind-wx-app` | 登录 | `MemberBindWxAppPayload` ➔ `List<MemberBoundIdentity>` | `test/features/member/security_models_and_app_lock_test.dart` |
| 身份 | `POST /app/member/bind-apple` | 登录 | `MemberBindApplePayload` ➔ `List<MemberBoundIdentity>` | `test/features/member/security_models_and_app_lock_test.dart` |
| 身份 | `DELETE /app/member/identities/{channelType}` | 登录 | `unbindIdentity` ➔ `List<MemberBoundIdentity>` | `test/features/member/security_models_and_app_lock_test.dart` |
| 注销 | `POST /app/member/account/delete` | 登录 | `MemberDeleteAccountPayload` / `deleteAccount` | `test/features/member/security_models_and_app_lock_test.dart` |

---

## 1. 模块定位与依赖边界

| 维度 | 规范取值 |
| :--- | :--- |
| **目标平台** | Android + iOS 双原生一等公民（不启用 Flutter Web / Desktop / 鸿蒙） |
| **Dart 包名 / 统一原生 ID** | `ateng_solid_app` / `io.github.atengk.solid.app`（测试目标 `.RunnerTests`） |
| **URL Scheme / 存储前缀** | `atengsolid` / `solid_app` |
| **依赖与版本真源** | [`pubspec.yaml`](./pubspec.yaml)（零代码生成、纯手写不可变模型与 Riverpod `Notifier`） |
| **四层无环依赖 DAG** | `lib/app/ ➔ lib/features/{member,mall}/ ➔ lib/core/`（严禁 `core` 或 `member` 反向引入未来 `mall`） |
| **视觉与双语基线** | `Precision Slate & Cobalt`（Light `#1D4ED8` / Dark `#3B82F6`）、非合成包 `gen-l10n`（`zh` / `en`） |
| **最小合规原生壳** | Android：`minSdk 24` / `targetSdk 36` / `FlutterFragmentActivity` / 仅 3 项权限 / debug 专属明文围栏；iOS：`15.0` / SwiftPM / `PrivacyInfo.xcprivacy` / 权限宏自动裁剪 |

### 快速开始与离线门禁

```bash
# 1. 激活 Git 钩子、安装依赖并生成双语本地化代码
git config core.hooksPath .githooks
flutter pub get
flutter gen-l10n

# 2. 按需复制本地编译期环境文件（.gitignore 已忽略，严禁提交）
cp config/dart_defines.example.json config/dart_defines.local.json

# 3. 本地调试运行（默认联调后端 28100 入口）
flutter run --dart-define-from-file=config/dart_defines.local.json

# 4. 推送前全量离线门禁
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
bash scripts/check-mall-prune.sh
```

> **iOS 正式签名说明**：`ios/Runner/Runner.entitlements` 为预置的 Sign in with Apple 与 Associated Domains 模板文件。正式上架前请在 Xcode Signing & Capabilities 中关联并将占位域名 `applinks:example.com` 替换为真实 HTTPS 域名。

---

## 2. 核心架构与冷启动流转

```mermaid
flowchart TD
    START["冷启动 main()"] --> PRIV["阶段一：仅读普通偏好 privacy_consent_accepted"]
    PRIV -->|"未同意"| GATE["P1 PrivacyGatePage<br/>零安全存储 · 零微信 SDK · 零联网"]
    GATE -->|"暂不同意"| REFUSED["离线受控说明页（Android 温和退出 / iOS 禁强制退出）<br/>豁免放行 /legal/:docType"]
    GATE -->|"同意"| INIT["阶段二：延迟初始化"]
    PRIV -->|"已同意"| INIT
    INIT --> SEC["SecureTokenStorage 自愈初始化<br/>(iOS 重装清残留 / Android 损坏降级)"]
    INIT --> WX["WECHAT_APP_ID 非空时懒注册微信 SDK"]
    INIT --> BOOT["拉取 boot-config + 异步检查 app-version/check"]
    BOOT --> STACK["GlobalOverlayHost 严格仲裁<br/>PrivacyGate > BiometricLock > ForceUpdate > BootFallback > OptionalUpdate"]
    STACK --> SHELL["单例 GoRouter + StatefulShellRoute.indexedStack<br/>纯会员静态 2 Tab（预埋 EXT:MALL 4/2 映射引擎）"]
```

---

## 3. 核心业务域（配置 + 契约 + 边界防御三要素闭环）

### 3.1 隐私冷启动门禁与离线合规文档
- **配置项**：品牌配置单源 `lib/core/config/brand_config.dart`（`shortName`、`legalEntityName`、`supportEmail`、`icpRecordNo`、`appFilingNo`、`filingQueryUrl`）。
- **核心调用**：`privacyProvider.loadInitial()` 仅读取 `AppPreferences.isPrivacyAccepted()`；同意后按序触发安全存储初始化、微信按需懒注册、偏好加载、引导配置拉取、会话恢复与异步版本检查；`/legal/:docType` 由 `buildLegalDocument` 纯 Dart 模板离线渲染。
- **边界防御**：拒签态绝不闪退（Android 调用 `SystemNavigator.pop`，iOS 隐藏退出按钮）；`/legal/sdk-list` 内置 `EXT:MALL` 围栏，避免单裁商城后残留过期 SDK 披露。

### 3.2 启动引导、单活切店与 4/2 Tab 动态映射
- **配置项**：`API_BASE_URL`（Release 构建留空直接展示 `configMissing` 兜底页）、`CLIENT_APP_ID`、`CLIENT_CHANNEL`。
- **核心调用**：`MemberApi.getBootConfig` 解析 `MemberBootConfig`（含 `clientMode`、`mallEnabled` 与 `publicTenantListEnabled`）；`MemberApi.listPublicTenants` 支持关键字过滤；`SolidBottomNavBar` 通过 `resolveVisibleTabs`、`mapBranchIndexToVisibleIndex` 与 `mapVisibleIndexToBranchIndex` 将静态分支索引与可见 Tab 解耦。
- **边界防御**：`STANDALONE` 模式隐藏并阻断 `/stores`；聚合态已登录切店须先弹窗确认，确认后注销旧会话、清空购物车钩子、关闭生物识别应用锁并重拉引导配置；命中 `101005` 仅展示 `BootFallbackOverlay`（绝不循环跳转登录页），命中 `128001` 自动清购物车并重拉引导配置降级纯会员态。

### 3.3 四态会员登录、个人资料头像与并发单飞清态
- **配置项**：服务端 `bootConfig.{smsLoginEnabled,wechatAppEnabled,appleLoginEnabled,mockLoginEnabled}` 与客户端 `WECHAT_APP_ID` / `WECHAT_UNIVERSAL_LINK`。
- **核心调用**：统一经 `AuthSessionNotifier` 调用短信发码/登录、微信授权码登录、iOS Sign in with Apple（纯 Dart `crypto` 计算 `rawNonce` SHA-256 摘要，首登透传姓名）、服务端受控 Mock 登录、资料编辑与 `POST /app/member/avatar`（原生 `maxWidth: 1080` / `maxHeight: 1080` / `imageQuality: 85`）。
- **边界防御**：全渠道强制勾选《用户协议》《隐私政策》；Mock 显隐完全信任服务端能力位（不额外硬编码 `!kReleaseMode`）；Sign in with Apple 仅在 iOS 渲染；头像超 `2MB` 前置本地拦截零联网；并发 `401` / `127002` 通过单飞互斥锁保证仅清态与防嵌套回跳 `/login` 一次。

### 3.4 账号安全中心、双轨自助注销与生物识别应用锁
- **配置项**：`AppPreferences.isAppLockEnabled()`、`AppLockState.gracePeriod = 30s`、`local_auth` 允许回退系统锁屏密码（`biometricOnly: false`）。
- **核心调用**：`/member/security` 通过 Modal Bottom Sheet 完成 `BIND_PHONE` 绑号与换绑（不增设第 13 条路由），按服务端 `unbindable` 控制第三方身份解绑；`/member/account-delete` 依 `phoneBound` 区分短信核验轨（`DELETE_ACCOUNT` 留空 `phone`）与纯三方强确认轨。
- **边界防御**：撞号命中 `127003`/`127024` 明确拒合；触及最后可用登录凭证底线（`unbindable == false` / `127025`）拦截并刷新列表；注销命中 `127026` 醒目展示阻断原因，命中 `127027` 弹窗直跳 `/login?reauth=1&redirect=%2Fmember%2Faccount-delete`；外跳授权、选图、打开设置或商店链接期间均通过 `runSuspended` 引用计数挂起后台计时防误锁，锁屏遮罩底部提供“退出登录并关闭应用锁”逃生口。

### 3.5 设置中心、三态版本更新、统一扫码/深链与定点金额
- **配置项**：`DEEP_LINK_HOST`（精确大小写不敏感匹配）、`AppPreferences.getOptionalUpdatePromptStamp()`（`YYYY-MM-DD:<versionCode>`）。
- **核心调用**：`SettingsPage` 绑定 `preferencesProvider`、`CacheStorageFacade` 与 `appVersionProvider`；`ScannerPage` 与系统深链共用纯 Dart `EntryLinkParser`；`MoneyFormat` 全程基于 `BigInt` 与字符串十进制解析，提供零浮点误差、无科学计数法金额格式化。
- **边界防御**：清缓存严格限定于磁盘图片缓存、内存图片缓存与临时目录，绝不触碰登录令牌、隐私同意、门店、偏好与应用锁；版本检查异常绝不阻断启动；`ScannerPage` 严格前置相机用途说明，非白名单外部 URL 与纯文本一律拦截至提示（零自动外跳浏览器防钓鱼）。

---

## 4. `EXT:MALL` 扩展槽位与非功能安全边界

- **无环扩展接缝**：`lib/core/hooks/session_hooks.dart`（`SessionHooksRegistry` 管理购物车清理/角标、认证桥接与应用锁桥接）与 `lib/app/router/app_router.dart`（`MallShellExtension` 与 `// === EXT:MALL:START/END ===` 围栏）。
- **零残留校验**：`bash scripts/check-mall-prune.sh` 在纯会员态校验零 `features/mall/`、`tobias` 与 `share_plus` 残留；在接入商城后自动拷贝至临时目录剥离围栏并执行 `flutter analyze --fatal-infos`。
- **原生门面全收口**：`lib/core/platform/` 收口全部三方原生插件（`wechat_auth_facade`、`apple_auth_facade`、`biometric_auth_facade`、`image_picker_facade`、`permission_service`、`external_url_facade`、`cache_storage_facade`、`package_info_facade`、`app_exit_facade`、`push_bridge`），业务页面严禁直调插件 SDK。
- **零 mock 代码生成测试架构**：统一由 `test/support/stub_http_client_adapter.dart`（纯 Dart `Dio` `HttpClientAdapter`）与 `test/support/fake_platform_facades.dart`（手写 Fake 与 `TestAppHarness`）在最外层 I/O 边界桩化，驱动真实状态机与路由栈。

---

## 5. 完整配置清单、请求头与错误码附录

### 5.1 编译期 6 键环境模板（`config/dart_defines.example.json`）

| 键名 | 默认 / 示例 | 说明 |
| :--- | :--- | :--- |
| `API_BASE_URL` | 留空（非 Release 回落本地 `28100`） | 后端统一入口基址，Release 留空将触发配置缺失兜底页 |
| `CLIENT_APP_ID` | `""` | 独立品牌或聚合客户端应用标识（非空时成对注入客户端头） |
| `CLIENT_CHANNEL` | `MOBILE_APP` | 客户端渠道标识 |
| `WECHAT_APP_ID` | `""` | 微信开放平台移动应用 AppID（留空跳过懒注册并优雅降级） |
| `WECHAT_UNIVERSAL_LINK` | `""` | iOS 微信跳转 HTTPS Universal Link |
| `DEEP_LINK_HOST` | `""` | 允许解析的 HTTPS App Links / Universal Links 域名白名单 |

### 5.2 标准请求头清单（8 项）

| 请求头 | 注入规则 |
| :--- | :--- |
| `satoken-app` | 仅需鉴权且令牌非空时注入**裸 Token**（严禁 `Bearer ` 前缀） |
| `X-Tenant-Id` | 当前生效门店租户 ID，缺省回落 `"0"` |
| `X-Client-App-Id` | `CLIENT_APP_ID` 非空时注入 |
| `X-Client-Channel` | 与 `X-Client-App-Id` 成对注入，默认 `MOBILE_APP` |
| `X-App-Platform` | `ANDROID` 或 `IOS` |
| `X-App-Version` | `<version>+<buildNumber>` |
| `X-Trace-Id` | 每次请求生成的 16 位十六进制短 UUID |
| `Accept-Language` | `zh-CN` 或 `en-US` |

### 5.3 核心业务错误码速查（`lib/core/network/app_error_codes.dart`）

| 错误码 | 语义 | 客户端处置 |
| :---: | :--- | :--- |
| `200` | 成功 | 仅 HTTP `200` 且业务码 `200` 时解包 `data` |
| `401` | 未登录或会话失效 | 单飞清态、关应用锁并防嵌套回跳 `/login` |
| `101005` | 门店/租户不可用 | 单飞清态并拉起 `BootFallbackOverlay`（严禁跳登录死循环） |
| `127002` | 会员账号已停用 | 同 `401` 单飞清态并提示联系客服 |
| `127003` / `127024` | 手机号 / 三方身份冲突 | 明确提示不可自动合并 |
| `127005` / `127006` / `127008` / `127023` | 终端未登记/停用/串租户/未授 `member` | 拉起 `BootFallbackOverlay`（服务暂不可用） |
| `127025` / `127034` | 最后凭证禁解绑 / 未绑定 | 拦截提示并重拉身份列表 |
| `127026` | 在途订单或售后阻断注销 | 注销向导醒目展示服务端原因 |
| `127027` | 纯三方注销超近期认证窗口 | 弹窗直跳 `/login?reauth=1&redirect=%2Fmember%2Faccount-delete` |
| `127018` / `127019` / `127032` / `127033` | 短信码或 Apple / 微信登录失败 | 透传服务端脱敏提示并保留表单 |
| `128001` | 当前门店未开通 `mall` 套餐 | 调用购物车清理钩子并重拉引导配置降级 2 Tab |

---

## 6. 协作与文档导航

- [`AGENTS.md`](./AGENTS.md) · [`CONTEXT.md`](./CONTEXT.md) · [`llms.txt`](./llms.txt)
- [`docs/adr/0001-privacy-gate-runtime-and-static-shell-architecture.md`](./docs/adr/0001-privacy-gate-runtime-and-static-shell-architecture.md)
- [`docs/agents/contracts.md`](./docs/agents/contracts.md) · [`docs/agents/issue-tracker.md`](./docs/agents/issue-tracker.md)
