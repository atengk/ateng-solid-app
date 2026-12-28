# 贡献指南 (Contributing Guide)

感谢你参与 `ateng-solid-app` 跨平台原生 App 工程（Flutter Android + iOS）的研发与贡献！

---

## 1. 分支与开发模型

本仓库统一遵循 **`main`（稳定发布只读）+ `dev`（活跃开发）双分支** 模型：

1. 激活本地 Git Hooks（含 `commit-msg`、`pre-commit` 与 `pre-push`）并基于 `dev` 拉取分支：
   ```bash
   git config core.hooksPath .githooks
   git checkout dev
   git pull origin dev
   git checkout -b feat/your-feature-name
   ```
2. 开发前请阅读 [`AGENTS.md`](./AGENTS.md) 与 [`docs/agents/contracts.md`](./docs/agents/contracts.md)；
3. 推送前必须通过离线质量门禁：
   ```bash
   flutter pub get
   dart format --output=none --set-exit-if-changed .
   flutter analyze --fatal-infos
   flutter test
   bash scripts/check-mall-prune.sh
   ```
4. 向本仓库 `dev` 分支发起 **Pull Request**。

---

## 2. Commit 提交规范

统一遵循 Conventional Commits：`<type>(<scope>): <清晰中文描述>`（推荐 `scope`：`init`、`app`、`auth`、`member`、`mall`、`platform`、`theme`、`l10n`、`ci`、`docs`）。

```bash
# 非交互式（先显式 git add 目标文件）
git add <file-path>
bash scripts/commit.sh -t feat -s auth -m "接入四态登录与回跳状态机" -y
```

---

## 3. Pull Request 与合规门禁

- 新增页面、原生插件、权限声明或 `EXT:MALL` 裁剪围栏变更，须同步更新对应文档与离线测试；
- 严禁引入 `@atengk/*`、`build_runner`、`freezed`、`json_serializable`、`riverpod_generator`、`alipay_kit`、`getuiflut`、`http_mock_adapter`、`golden_toolkit`、`flutter_image_compress`；
- 严禁提交 `config/dart_defines.local.json`、`android/key.properties`、`*.jks`、`*.keystore` 与 `*.p8`；
- 新增原生插件必须确认同时兼容 iOS SwiftPM 与 Android AGP 9；
- PR 标题须符合 Conventional Commits，推荐 **Squash and merge** 合入 `dev`。

---

## 4. 发版流程

仅允许在干净同步的 `main` 分支通过 `git tag vX.Y.Z` 或 `bash scripts/release.sh` 发起发版（不向根仓容器编排增发 Docker 镜像）。
