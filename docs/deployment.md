# ateng-solid-app 双端构建、上架部署与真机签收手册

本手册面向将 `ateng-solid-app`（Flutter Android + iOS 双原生 C 端消费端）推进到测试分发、签名打包与双应用商店正式上架的工程与发布人员。所有版本要求与依赖真源均以 [`../pubspec.yaml`](../pubspec.yaml) 为准；本仓严守零明文凭据纪律，文中示例值均使用大写语义占位符。

---

## 1. 双端构建前置环境

| 维度 | 要求与说明 |
| :--- | :--- |
| **Flutter 与 Dart SDK** | 按 [`../pubspec.yaml`](../pubspec.yaml) 的 `environment` 约束安装稳定版 Flutter / Dart 3 |
| **Android 工具链** | JDK 17、Android SDK `compileSdk = targetSdk = 36`（`minSdk = 24`）、NDK `28.x`（默认仅构建 `arm64-v8a` 以满足 16KB 内存页对齐） |
| **iOS 工具链** | macOS + Xcode（启用 SwiftPM 与 `UIScene` 生命周期，最低系统 `iOS 15.0`）+ Apple Developer 正式签名证书 |
| **工作区辅助工具** | POSIX Bash（Windows 推荐使用 Git Bash），支持在根仓运行 `bash scripts/solid.sh check app` 与 `build app [--apk]` |

---

## 2. 本地未跟踪配置文件清单（零凭据红线）

以下文件均已加入 `.gitignore`，**严禁提交至 Git 仓库**，亦严禁将真实 `*.jks`、`*.keystore`、`*.p8` 私钥或生产域名凭据写入受跟踪文件：

| 文件路径 | 用途 | 获取 / 创建方式 |
| :--- | :--- | :--- |
| `config/dart_defines.local.json` | 编译期 6 键环境定义（API 基址、客户端标识、微信与深链域名） | `cp config/dart_defines.example.json config/dart_defines.local.json` 后按环境填写 |
| `android/key.properties` | Android Release 签名密钥路径与口令 | 手工创建，使用下方占位模板填充 |
| `android/local.properties` | 本机 Flutter / Android SDK 路径 | 运行 `flutter pub get` 或 Android Studio 自动生成 |

### 2.1 `config/dart_defines.local.json` 字段模板

```json
{
  "API_BASE_URL": "https://YOUR_API_DOMAIN",
  "CLIENT_APP_ID": "YOUR_CLIENT_APP_ID",
  "CLIENT_CHANNEL": "MOBILE_APP",
  "WECHAT_APP_ID": "YOUR_WECHAT_OPEN_APP_ID",
  "WECHAT_UNIVERSAL_LINK": "https://YOUR_APP_LINK_DOMAIN/app/",
  "DEEP_LINK_HOST": "YOUR_APP_LINK_DOMAIN"
}
```

- Release 构建若留空 `API_BASE_URL`，冷启动将进入配置缺失兜底页（`BootFallbackOverlay`），不会静默连向开发端口。
- `WECHAT_APP_ID` 留空时，应用同意隐私协议后自动跳过微信 SDK 懒注册并保持优雅降级。

### 2.2 `android/key.properties` 签名模板

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=YOUR_RELEASE_KEYSTORE_PATH
```

- `storeFile` 建议使用仓库目录之外的绝对路径或受严格忽略保护的本地安全路径，防止误暂存上传。

---

## 3. Android 正式打包、签名与国内应用商店隐私预检

### 3.1 打包前四步离线门禁

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --exclude-tags live-backend
bash scripts/check-mall-prune.sh
```

> 若从聚合根仓执行，可直接运行 `bash scripts/solid.sh build app`（加 `--apk` 可同步构建 Android Debug APK）。

### 3.2 Release APK 与 AAB 构建命令

```bash
# 构建 arm64-v8a Release APK（供国内安卓渠道与真机验证）
flutter build apk --release --dart-define-from-file=config/dart_defines.local.json

# 构建 Android App Bundle（供 Google Play 等商店分发）
flutter build appbundle --release --dart-define-from-file=config/dart_defines.local.json
```

- `android/app/build.gradle.kts` 会自动读取 `android/key.properties` 配置 `release` 签名；未检测到该文件时会打印提示并临时回退至 `debug` 签名，**正式上架前务必确认已加载真实签名**。
- `release` 构建已默认收敛 `abiFilters += listOf("arm64-v8a")` 以符合主流应用商店与 16KB 页对齐基线。

### 3.3 国内应用商店隐私与权限预检

- **最小权限基线**：`android/app/src/main/AndroidManifest.xml` 仅声明 `INTERNET`、`CAMERA`（`required="false"`）与 `USE_BIOMETRIC` 三项权限，严禁新增 `READ_MEDIA_IMAGES`、`READ_EXTERNAL_STORAGE`、定位、电话状态或读取应用列表权限。
- **明文 HTTP 隔离**：明文调试网络放行仅置于 debug 变体配置，Release 强制使用 HTTPS。
- **冷启动合规门禁**：确认首次安装未点击“同意并继续”前，应用不触发安全存储读取、不注册微信 SDK 且不发起任何网络请求。

---

## 4. iOS Xcode 签名、Capabilities 与 TestFlight 上架

1. **打开工作空间并配置签名**：
   - 在 macOS 使用 Xcode 打开 `ios/Runner.xcworkspace`。
   - 在 `Runner` Target 的 `Signing & Capabilities` 中选择正式 Apple Developer Team，核对 `Bundle Identifier`（以及 `RunnerTests` 对应 `.RunnerTests` 后缀）。
2. **挂接 `Runner.entitlements` 并替换占位域名**：
   - 仓内已预置 [`../ios/Runner/Runner.entitlements`](../ios/Runner/Runner.entitlements) 模板，在 `Build Settings` 中将其配置为 `CODE_SIGN_ENTITLEMENTS`。
   - 开启 **Sign in with Apple** Capability 与 **Associated Domains** Capability。
   - 将模板中的占位项 `applinks:example.com` 替换为真实 HTTPS 域名（如 `applinks:YOUR_APP_LINK_DOMAIN`），并在该域名 `/.well-known/apple-app-site-association` 部署对应 Team ID 与 Bundle ID，确保与 `dart_defines.local.json` 中的 `WECHAT_UNIVERSAL_LINK` / `DEEP_LINK_HOST` 一致。
3. **核对隐私清单与用途说明**：
   - 核验 `ios/Runner/PrivacyInfo.xcprivacy` 的 Required Reason API 声明完整。
   - 核验 `ios/Runner/Info.plist` 中相机、Face ID 与相册三项中英用途说明，以及 `NSAppTransportSecurity` 仅保留 `NSAllowsLocalNetworking`（严禁开启 `NSAllowsArbitraryLoads`）。
4. **构建 IPA 与 Archive 上传**：
   ```bash
   flutter build ipa --release --dart-define-from-file=config/dart_defines.local.json
   ```
   - 或在 Xcode 中选择 `Any iOS Device (arm64)` 执行 `Product -> Archive`，经 Organizer 上传至 App Store Connect / TestFlight 并填写隐私营养标签与演示账号说明。

---

## 5. 合规备案信息回填与品牌单源配置

上架前在单一真源 [`../lib/core/config/brand_config.dart`](../lib/core/config/brand_config.dart) 中替换以下占位字段：

| 字段 | 说明 | 上架前操作 |
| :--- | :--- | :--- |
| `legalEntityName` | 运营主体法定全称（用于关于页与协议模板） | 将 `YOUR_LEGAL_ENTITY_NAME` 替换为真实公司或主体名 |
| `supportEmail` | 客服与合规申诉联系邮箱 | 将 `support@example.com` 替换为真实邮箱 |
| `icpRecordNo` | 域名 ICP 备案号 | 填入真实备案号（留空时关于页展示待配置提示） |
| `appFilingNo` | 工信部 APP 备案号（国内安卓商店刚需） | 填入真实备案号 |
| `filingQueryUrl` | 工信部官方备案查询地址 | 保持 `https://beian.miit.gov.cn` |

- 离线合规文档（《用户协议》《隐私政策》《第三方 SDK 清单》）模板位于 [`../lib/features/member/providers/legal_docs_provider.dart`](../lib/features/member/providers/legal_docs_provider.dart)，其中已使用 `EXT:MALL` 围栏隔离商城相关 SDK 描述。

---

## 6. 单源 Logo 槽位与原生多分辨率图标 / 闪屏刷新指引

为保持上游脚手架与脱壳引擎零额外生成器依赖，本仓不默认预装 `flutter_launcher_icons` 或 `flutter_native_splash`：

- **应用内主标单源槽位**：
  - 使用白标脱壳脚本传入 `--logo <svg/png/webp>` 时，素材会拷贝至 `assets/brand/logo.<ext>` 并自动将 `BrandConfig.markMode` 切换为 `BrandMarkMode.custom`；
  - 未传 `--logo` 时自动切换为 `BrandMarkMode.monogram` 首字母几何徽标，无需额外图片依赖即可构建运行。
- **下游项目按需刷新桌面图标与原生启动闪屏**（二选一）：
  1. **原生 IDE 图形化替换（零新依赖）**：在 Android Studio 中使用 `Image Asset` 刷新 `android/app/src/main/res/mipmap-*`，在 Xcode 中更新 `ios/Runner/Assets.xcassets/AppIcon.appiconset` 与 `LaunchScreen.storyboard` / `LaunchImage.imageset`。
  2. **临时运行生成器后清理**：在下游业务仓按需临时以 `dev_dependencies` 添加 `flutter_launcher_icons` 与 `flutter_native_splash`，执行 `dart run flutter_launcher_icons` 与 `dart run flutter_native_splash:create` 生成多分辨率产物后，按团队策略保留配置或移除临时依赖。

---

## 7. GitHub Actions 双平台自动化发版流水线

仓内 [`.github/workflows/release.yml`](../.github/workflows/release.yml) 提供与全生态一致的双平台自动发版流水线：

- **触发方式**：在 `main` 主干分支执行 `bash scripts/release.sh` 推送 `v*` 标签，或在 GitHub Actions 手动运行 `workflow_dispatch`（需指定 SemVer 版本号，可选覆盖正整数 `build_number`）。
- **前置门禁**：发版前强制通过凭据零入库检查、黑名单依赖/本地路径检查、`dart format`、`flutter analyze --fatal-infos`、`flutter test --exclude-tags live-backend` 与 `bash scripts/check-mall-prune.sh` 双态裁剪校验。
- **双端并行构建与归档产物**：
  - **Android（`ubuntu-latest`）**：输出 `arm64-v8a` Release APK（`ateng-solid-app-android-arm64-<tag>.apk`）与 Release AAB（`ateng-solid-app-android-<tag>.aab`）；未配置完整签名 Secrets 时自动回退 debug 签名并在文件名标注 `-debug-signed`。
  - **iOS（`macos-latest`）**：已配置完整 Apple 签名 Secrets 时输出正式签名 IPA（`ateng-solid-app-ios-<tag>.ipa`）；未配置时执行 `--release --no-codesign` 并封装标准 `Payload/Runner.app` 结构的无签名 IPA（`ateng-solid-app-ios-unsigned-<tag>.ipa`）供后续重签。
  - **统一校验与发布说明**：自动生成 `checksums.txt`（全量 SHA-256 校验和）与 `git-cliff` 变更日志并发布至 GitHub Release。

### 7.1 可选仓库 Secrets 与 Variables 配置清单

| 类别 | 键名 | 作用与缺失行为 |
| :--- | :--- | :--- |
| **Android 签名 Secrets** | `ANDROID_KEYSTORE_BASE64`、`ANDROID_STORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD` | 四项齐全时正式签名 Release APK/AAB；缺任一项自动回退工程 debug 签名并标注 `-debug-signed` |
| **iOS 签名 Secrets** | `IOS_CERTIFICATE_BASE64`、`IOS_CERTIFICATE_PASSWORD`、`IOS_PROVISIONING_PROFILE_BASE64`、`IOS_EXPORT_OPTIONS_PLIST_BASE64` | 四项齐全时经临时 Keychain 导出正式签名 `.ipa`（结束自动清理）；缺任一项自动产出无签名 `-unsigned.ipa` |
| **编译期环境 Variables / Secret** | `APP_API_BASE_URL`、`APP_CLIENT_APP_ID`、`APP_CLIENT_CHANNEL`、`APP_WECHAT_UNIVERSAL_LINK`、`APP_DEEP_LINK_HOST`（Variables）与 `APP_WECHAT_APP_ID`（Secret） | 仅将非空项组装为临时 `dart_defines.json` 传入 `--dart-define-from-file`，构建结束自动删除 |

---

## 8. 真机、双端打包与双应用商店上架人工签收清单（非阻塞人工验收）

自动化离线门禁与黑盒协议回归完成后，依赖真机硬件、正式签名证书与商业商户资质的项目按以下清单人工签收（不阻塞工程代码合并与工单关闭）：

- [ ] **Android Release 签名与国内商店隐私预检**：配置本地忽略的 `android/key.properties`（严禁 `.jks`/`.keystore` 入库），构建 `arm64-v8a` APK / AAB 并校验 16KB 页对齐；核验冷启动未同意协议前零三方 SDK 请求、仅声明 `INTERNET`/`CAMERA`/`USE_BIOMETRIC` 最小 3 权限，并在关于页实填真实运营主体、域名 ICP 与工信部 APP 备案号。
- [ ] **iOS Xcode Archive 与审核合规**：配置正式签名 Team，在 Xcode 将 `Runner.entitlements` 挂接为 `CODE_SIGN_ENTITLEMENTS`，开启 Sign in with Apple Capability 与正式域名 Associated Domains（`applinks:<domain>`），核验 `PrivacyInfo.xcprivacy` 并完成 TestFlight 归档上传。
- [ ] **真实三方登录与支付真机闭环**：在真实微信开放平台商户与应用就绪环境下，真机验证微信 App 登录（确认与同租户微信小程序按 `union_id` 归并同一会员）与微信 App 支付；真机验证支付宝 App 支付回跳与 `6×1.5s` 轮询收敛；真机验证 Sign in with Apple 首次授权（不强锁绑手机）与即时自助注销触发 `auth/revoke`。
- [ ] **原生交互与双端安全细节真机抽检**：验证 Face ID / 指纹应用锁与支付切后台 30s 防误锁、iOS `HEIC` 选图客户端转 JPEG 上传、iPad 系统分享锚点防崩溃、Universal Link / App Links 冷热启唤起、全面屏手势区安全区与深浅色/双语切换。

---

## 9. 相关入口

- 工程全景与四步离线门禁：[`../README.md`](../README.md)
- 开发规范与红线：[`../AGENTS.md`](../AGENTS.md)
- AI 检索索引：[`../llms.txt`](../llms.txt)
- 领域术语表：[`../CONTEXT.md`](../CONTEXT.md)
