## 变更说明

<!-- 请简要说明此 PR 解决的问题、涉及的页面/平台能力或 `/app/**` 契约对接范围 -->

## 关联 Issue

- 修复/关联: close #

## 变更类型

- [ ] `feat`: 新增页面或功能
- [ ] `fix`: 缺陷修复
- [ ] `docs`: 文档变动
- [ ] `style`: 样式/格式调整
- [ ] `refactor`: 代码重构
- [ ] `perf`: 性能优化
- [ ] `test`: 离线 Unit/Widget 测试补充或修改
- [ ] `build`: 依赖、Gradle、iOS 或构建配置变动
- [ ] `ci`: CI/CD 流水线变动
- [ ] `chore`: 其他日常维护

## 原生 App 自检清单

- [ ] 提交信息与 PR 标题符合 Conventional Commits 规范
- [ ] 雪花主外键 ID 与 `tenantId` 统一为 `String`，已零改动对齐后端 `/app/**` 契约
- [ ] 未引入 `@atengk/*`、`build_runner`、`freezed`、`json_serializable`、`riverpod_generator`、`alipay_kit`、`getuiflut`、`http_mock_adapter`、`golden_toolkit` 或 `flutter_image_compress`
- [ ] 未提交 `config/dart_defines.local.json`、`android/key.properties`、`*.jks`、`*.keystore` 或 `*.p8`
- [ ] 隐私冷启动同意前保持零安全存储读取、零三方 SDK 注册与零网络请求；新增权限保持最小化并补齐用途说明
- [ ] 本地已通过 `dart format --output=none --set-exit-if-changed . && flutter analyze --fatal-infos && flutter test && bash scripts/check-mall-prune.sh`
