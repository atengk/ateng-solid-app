# ateng-solid-app

`ateng-solid` 官方 C 端跨平台原生 App 消费端（Flutter / Dart 3，Android + iOS 双原生一等公民）。本仓聚焦打造零代码生成、开箱达标双应用商店合规要求、可无残留裁剪 `EXT:MALL` 商城切片的现代化移动客户端骨架。

## 工程定位与核心坐标

| 维度 | 取值 / 规范 |
| :--- | :--- |
| **目标平台** | Android + iOS 双原生一等公民（不启用 Flutter Web / Desktop / 鸿蒙） |
| **Dart 包名** | `ateng_solid_app` |
| **Android / iOS 统一包 ID** | `io.github.atengk.solid.app`（测试目标 `.RunnerTests`） |
| **自定义 Scheme / 存储前缀** | `atengsolid` / `solid_app` |
| **依赖与版本真源** | [`pubspec.yaml`](./pubspec.yaml)（零 `build_runner` 路线） |
| **视觉与双语基线** | `Precision Slate & Cobalt`（Light `#1D4ED8` / Dark `#3B82F6`）、新版非合成包 `gen-l10n`（`zh` / `en`） |
| **双端最小合规原生壳** | Android：`minSdk 24` / `targetSdk 36` / `FlutterFragmentActivity` / 仅 3 项最小权限 / debug 专属明文围栏 / `arm64-v8a`；iOS：`15.0` / SwiftPM / `UIScene` / `PrivacyInfo.xcprivacy` / 仅本地调试明文 / 权限宏自动裁剪 |

## 目录结构

```text
ateng-solid-app/
├── .github/workflows/ci.yml        # 双速 CI（ubuntu-latest 必跑 + macos-latest 按需）
├── .githooks/                      # commit-msg / pre-commit / pre-push 守卫
├── android/                        # Android 原生壳、最小权限与 debug 专属网络安全配置
├── ios/                            # iOS 原生壳、PrivacyInfo.xcprivacy 与 Runner.entitlements 模板
├── assets/brand/                   # 预留单源品牌源图目录
├── config/dart_defines.example.json# 6 键零密钥编译期环境模板（真实配置落 dart_defines.local.json）
├── docs/                           # agents/（根仓单向同步）、adr/、specs/
├── lib/
│   ├── main.dart                   # ProviderScope（关闭默认重试）启动入口
│   ├── l10n/                       # app_zh.arb、app_en.arb 与生成的 app_localizations*.dart
│   ├── app/app.dart                # 根应用冒烟壳（双态主题与双语代理）
│   └── core/
│       ├── config/                 # app_env.dart、brand_config.dart
│       ├── theme/                  # solid_theme.dart、solid_theme_tokens.dart
│       ├── platform/               # push_bridge.dart（零 SDK 空抽象接口）
│       └── widgets/                # solid_brand_mark.dart（零依赖三态矢量品牌主标）
├── scripts/                        # commit.sh、release.sh、check-mall-prune.sh
└── test/                           # 离线 Unit / Widget 测试
```

## 快速开始与质量门禁

```bash
# 1. 激活本地 Git Hooks 并拉取依赖与生成本地化代码
git config core.hooksPath .githooks
flutter pub get
flutter gen-l10n

# 2. 按需复制本地环境配置（已被 .gitignore 忽略，严禁提交）
cp config/dart_defines.example.json config/dart_defines.local.json

# 3. 本地运行（默认联调 28100 后端入口，Android 模拟器自动回落 10.0.2.2:28100）
flutter run --dart-define-from-file=config/dart_defines.local.json

# 4. 离线全量质量门禁
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
bash scripts/check-mall-prune.sh
```

> **iOS 正式签名说明**：`ios/Runner/Runner.entitlements` 为预置的 Sign in with Apple 与 Associated Domains 模板文件。正式签名与上架前，请在 Xcode Signing & Capabilities 中关联该模板并将占位域名 `applinks:example.com` 替换为真实 HTTPS 域名；`ios/Runner/Info.plist` 在 SwiftPM 模式下会自动按已声明键启用 `PERMISSION_CAMERA=1`。

## 协作与文档导航

- [`AGENTS.md`](./AGENTS.md) · [`CONTEXT.md`](./CONTEXT.md) · [`llms.txt`](./llms.txt)
- [`docs/adr/0001-privacy-gate-runtime-and-static-shell-architecture.md`](./docs/adr/0001-privacy-gate-runtime-and-static-shell-architecture.md)
- [`docs/agents/contracts.md`](./docs/agents/contracts.md) · [`docs/agents/issue-tracker.md`](./docs/agents/issue-tracker.md)
