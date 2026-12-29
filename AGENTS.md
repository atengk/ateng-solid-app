# ateng-solid-app 跨平台原生 App 工程规范 (AGENTS.md)

`ateng-solid-app` 是 `ateng-solid` 生态下基于 Flutter 与 Dart 3 构建的官方 C 端跨平台原生 App 独立子仓（Android + iOS 双原生一等公民，不启用 Flutter Web / Desktop / 鸿蒙）。依赖版本真源见根目录 [`pubspec.yaml`](./pubspec.yaml)。

---

## 1. 生态隔离、零代码生成与底座豁免约定

- **前端底座门禁显式豁免**：依据根仓 `ADR-0014`，本仓运行于 Dart / Flutter 原生渲染栈，显式豁免 `ateng-ui` 试金石与 `yalc` 门禁；严禁引入 `@atengk/*` 依赖，不得与小程序或双管理端抽取私有前端共享包。
- **零 `build_runner` 纪律**：采用纯手写 `Notifier` / `AsyncNotifier` 与 Dart 3 `final class` 不可变模型；全分支严禁引入 `build_runner`、`freezed`、`json_serializable`、`riverpod_generator`、`alipay_kit`、`getuiflut`、`http_mock_adapter`、`golden_toolkit` 与 `flutter_image_compress`。
- **原生生态双检约束**：新增任何原生插件均须同时兼容 iOS SwiftPM 与 Android AGP 9；全部三方原生插件统一收口于 `lib/core/platform/` 抽象门面之后，严禁在业务页面直调三方 SDK。
- **四层无环依赖 DAG**：严格遵循 `lib/app/ ➔ lib/features/{member,mall}/ ➔ lib/core/`；严禁 `core` 或 `member` 反向引用未来 `features/mall`。
- **`EXT:MALL` 裁剪围栏**：在路由、底栏、首页、个人中心、单点装配（`lib/app/mall_wiring.dart`）、合规 SDK 清单与 `pubspec.yaml` 的商城衔接处统一使用 `EXT:MALL:START/END` 围栏，确保 `bash scripts/check-mall-prune.sh` 与下游脱壳引擎可无残留剥离（含移除 `test/live/live_mall_smoke_test.dart`）。

---

## 2. 合规、协议与零凭据硬红线

- **隐私冷启动门禁**：用户明确同意《用户协议》与《隐私政策》前严禁读取安全存储、注册微信 SDK 或发起网络请求；拒绝态不闪退且保留离线阅读合规文档能力。
- **双端最小权限与调试围栏**：Android 仅声明 `INTERNET`、`CAMERA`（非硬件强制）与 `USE_BIOMETRIC`，严禁声明 `READ_MEDIA_IMAGES`、`READ_EXTERNAL_STORAGE`、定位、电话状态与应用列表；明文 HTTP 放行（`10.0.2.2` / `127.0.0.1`）仅限 debug 变体；iOS 保留 `PrivacyInfo.xcprivacy` 与具象中英用途描述，`Runner.entitlements` 作为正式签名授权模板维护。
- **零明文凭据**：真实 API 基址、微信 AppID、Universal Link 与签名配置仅存 `.gitignore` 忽略的 `config/dart_defines.local.json` 与 `android/key.properties`；严禁提交 `*.jks`、`*.keystore` 与 `*.p8`。
- **双分支与提交**：`main` 只读发布、`dev` 日常开发；未获明确指令不提交或推送，暂存显式指定路径（禁 `git add .`/`-A`），遵循 Conventional Commits（`bash scripts/commit.sh`）。

---

## 3. 离线门禁与双速 CI

- **推送前全量离线门禁**：
  ```bash
  dart format --output=none --set-exit-if-changed .
  flutter analyze --fatal-infos
  flutter test --exclude-tags live-backend
  bash scripts/check-mall-prune.sh
  ```
- **真连后端冒烟隔离**：`dart_test.yaml` 默认跳过 `live-backend` 标签；连接本地非生产后端时显式执行 `SOLID_LIVE_API_BASE_URL=http://127.0.0.1:28100 flutter test --tags live-backend --run-skipped`。
- **双速 CI**：`ubuntu-latest` 每次改动必跑格式、严格分析、`flutter test --exclude-tags live-backend --coverage`、Android Debug APK 构建与裁剪校验；`macos-latest` 按需（主干、发版标签、手动触发或命中 `ios/**` / `pubspec.*`）执行 `flutter build ios --no-codesign --debug`。

---

## 4. 按需必读文档

| 触发场景 | 文档路径 |
| :--- | :--- |
| 核对 `/app/**` 接口、错误码、多租户与雪花 `String` 契约 | [`docs/agents/contracts.md`](./docs/agents/contracts.md) |
| 拆分模块、编写注释或做 Code Review | [`docs/agents/coding-standards.md`](./docs/agents/coding-standards.md) |
| 完成后沉淀 `README.md` / Specs / `CONTEXT.md` / `llms.txt` | [`docs/agents/documentation-specification.md`](./docs/agents/documentation-specification.md) |
| 索引、术语表与子仓架构决策 | [`llms.txt`](./llms.txt) · [`CONTEXT.md`](./CONTEXT.md) · [`docs/adr/README.md`](./docs/adr/README.md) · [`docs/specs/README.md`](./docs/specs/README.md) |

## Agent skills

- **Issue tracker**: GitHub Issues（统一收口 `-R atengk/ateng-solid`，`[app]` 前缀）— [`docs/agents/issue-tracker.md`](./docs/agents/issue-tracker.md)
- **Triage labels**: [`docs/agents/triage-labels.md`](./docs/agents/triage-labels.md)
- **Domain docs**: 单上下文（根 `CONTEXT.md` + `docs/adr/`）— [`docs/agents/domain.md`](./docs/agents/domain.md)
