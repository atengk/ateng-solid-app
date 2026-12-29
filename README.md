# ateng-solid-app 跨平台原生 App 消费端

> 一句话定位：`ateng-solid` 官方 C 端跨平台原生移动应用（Flutter / Dart 3，Android + iOS 双原生一等公民），零代码生成、纯手写不可变契约与双应用商店合规骨架，完整交付 **25 条标准路由（纯会员 12 + `EXT:MALL` 13）、4 级全局覆层与 46 项 `/app/**` 契约（会员 18 + 商城 28）**，并内置可无残留物理裁剪的 `EXT:MALL` 双态验证闭环。

[![Flutter Native CI](https://github.com/atengk/ateng-solid-app/actions/workflows/ci.yml/badge.svg)](https://github.com/atengk/ateng-solid-app/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/atengk/ateng-solid-app?style=flat-square&color=blue)](https://github.com/atengk/ateng-solid-app/releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B.svg?style=flat-square)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3-0175C2.svg?style=flat-square)](https://dart.dev/)
[![AI-Ready](https://img.shields.io/badge/AI--Ready-llms.txt-00b4d8.svg?style=flat-square)](./llms.txt)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg?style=flat-square)](./LICENSE)

---

## 界面预览

> 以下界面均基于 Android 真机（`1080×2400`，已裁去系统状态栏）联调本地后端实拍，采用 **Precision Slate & Cobalt** 浅/深色双态设计系统。

| 商城首页（浅色 · 轮播/分类/推荐） | 深色模式首页（Slate & Cobalt Dark） | 商品详情（结构化图文 · 分享） | SKU 规格矩阵（实时库存与缺货置灰） |
| :---: | :---: | :---: | :---: |
| ![商城首页](./docs/assets/screenshots/app-home.webp) | ![深色模式首页](./docs/assets/screenshots/app-home-dark.webp) | ![商品详情](./docs/assets/screenshots/app-product-detail.webp) | ![SKU 规格矩阵](./docs/assets/screenshots/app-product-sku.webp) |

<details>
<summary>展开查看其余 12 张分类、交易、支付、订单、售后、合规与个人中心实拍截图</summary>

| 商品分类（两级联动树） | 商品列表（搜索与四态排序） | 购物车（勾选汇总与底栏角标） | 确认订单（地址快照与应付总额） |
| :---: | :---: | :---: | :---: |
| ![商品分类](./docs/assets/screenshots/app-category.webp) | ![商品列表](./docs/assets/screenshots/app-product-list.webp) | ![购物车](./docs/assets/screenshots/app-cart.webp) | ![确认订单](./docs/assets/screenshots/app-checkout.webp) |
| **订单收银台（等宽倒计时与沙箱支付）** | **订单详情（履约状态与单号快照）** | **我的订单（5 状态 Tab 分页）** | **整单售后详情（审核进度与撤销）** |
| ![订单收银台](./docs/assets/screenshots/app-cashier.webp) | ![订单详情](./docs/assets/screenshots/app-order-detail.webp) | ![我的订单](./docs/assets/screenshots/app-order-list.webp) | ![整单售后详情](./docs/assets/screenshots/app-after-sale-detail.webp) |
| **隐私冷启动门禁（零抢跑合规引导）** | **会员登录（短信与受控演示登录）** | **我的中心（会员档案与服务入口）** | **设置中心（主题/双语/清缓存/权限说明）** |
| ![隐私冷启动门禁](./docs/assets/screenshots/app-privacy-gate.webp) | ![会员登录](./docs/assets/screenshots/app-login.webp) | ![我的中心](./docs/assets/screenshots/app-mine.webp) | ![设置中心](./docs/assets/screenshots/app-settings.webp) |

</details>

---

## 0. 对外契约与能力全景速查矩阵

### 0.1 标准路由表（25 路由页：纯会员 12 + `EXT:MALL` 13）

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
| 商品分类 | `/category`（Shell Tab 1，商城态） | 否 | 否 | `lib/features/mall/pages/mall_category_page.dart` | `GET /app/mall/public/categories/tree` 两级联动分类浏览 | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 购物车 | `/cart`（Shell Tab 2，商城态） | 否 | 否（游客引导） | `lib/features/mall/pages/mall_cart_page.dart` | 4 时机服务端同步、失效分组、全选/加减/删与游客温和引导 | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 商品列表 | `/mall/products` | 否 | 否 | `lib/features/mall/pages/mall_product_list_page.dart` | 关键词搜索、4 态排序分页、按门店上下文隔离最近 10 条历史 | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 商品详情 | `/mall/products/:id` | 否 | 否 | `lib/features/mall/pages/mall_product_detail_page.dart` | 结构化详情块、全屏双指画廊、实时 SKU 矩阵与 iPad 锚点原生分享 | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 收货地址 | `/mall/addresses` | 否 | **是** | `lib/features/mall/pages/mall_address_list_page.dart` | 本人地址列表（上限 20）、设为默认、删除与单次选址回传 | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 编辑地址 | `/mall/addresses/edit` | 否 | **是** | `lib/features/mall/pages/mall_address_edit_page.dart` | 纯 Dart 静态三级行政区划联动选择器与手机号校验 | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 结算确认 | `/mall/checkout` | 否 | **是** | `lib/features/mall/pages/mall_checkout_page.dart` | 购物车结算 / 直购结算双路径、`128023` 跳价重签与 `128024` 防重 | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 收银台 | `/mall/cashier/:orderNo` | 否 | **是** | `lib/features/mall/pages/mall_cashier_page.dart` | 动态收银通道（微信/支付宝/双门控 Mock）、`APP` 场景与 `6 × 1.5s` 轮询 | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 订单列表 | `/mall/orders` | 否 | **是** | `lib/features/mall/pages/mall_order_list_page.dart` | 5 状态 Tab 分页（全部/待付款/待发货/待收货/已完成） | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 订单详情 | `/mall/orders/:orderNo` | 否 | **是** | `lib/features/mall/pages/mall_order_detail_page.dart` | 等宽倒计时、物流单号复制、取消/确认收货与售后摘要跳转 | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 售后列表 | `/mall/after-sales` | 否 | **是** | `lib/features/mall/pages/mall_after_sale_list_page.dart` | 7 状态 Tab 分页浏览本人整单售后记录 | `test/features/mall/mall_after_sale_test.dart` |
| 申请售后 | `/mall/after-sales/apply` | 否 | **是** | `lib/features/mall/pages/mall_after_sale_apply_page.dart` | 按主状态锁定整单售后类型、6×5MB 零宽泛权限 `evidenceKeys` 上传 | `test/features/mall/mall_after_sale_test.dart` |
| 售后详情 | `/mall/after-sales/:afterSaleNo` | 否 | **是** | `lib/features/mall/pages/mall_after_sale_detail_page.dart` | 2h 预签名凭证画廊、退货物流回填/更新与撤销申请 | `test/features/mall/mall_after_sale_test.dart` |

### 0.2 全局覆层优先级栈（4 级硬仲裁 + 可选弱提示）

| 优先级 | 覆层组件 | 触发条件与核心行为 | 锚定测试 |
| :---: | :--- | :--- | :--- |
| P1 | `PrivacyGatePage` | `privacyProvider != accepted`；未同意前零安全存储、零微信注册、零联网 | `test/integration/spec12b_cross_slice_integration_test.dart` |
| P2 | `BiometricLockOverlay` | 已登录且已开启锁，冷启动或后台满 `30 秒`；`PopScope` 屏蔽返回与逃生口退登 | `test/features/member/security_and_account_delete_page_test.dart` |
| P3 | `ForceUpdateOverlay` | `updateType == FORCE`；不可关闭、屏蔽返回键、仅调系统外链前往商店 | `test/features/member/settings_scanner_about_and_update_test.dart` |
| P4 | `BootFallbackOverlay` | `101005` / `127005-08` / `127023` / Release 缺 `API_BASE_URL`；进入 `/stores` 时自动让位 | `test/app/privacy_and_router_shell_test.dart` |
| P5 | `OptionalUpdateOverlay` | `updateType == OPTIONAL`；同日同版至多弱提示 1 次，关闭后红点常驻 | `test/core/entry_link_parser_and_version_test.dart` |

### 0.3 对接后端 46 项 `/app/**` 契约矩阵（会员 18 + 商城 28）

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
| 公开 | `GET /app/mall/public/home` | 匿名 | `MallPublicHome` / `getHome` | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 公开 | `GET /app/mall/public/categories/tree` | 匿名 | `List<MallPublicCategory>` / `getCategoryTree` | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 公开 | `GET /app/mall/public/products/page` | 匿名 | `MallPageResult<MallPublicProductCard>` / `pageProducts` | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 公开 | `GET /app/mall/public/products/{id}` | 匿名 | `MallPublicProductDetail` / `getProductDetail` | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 公开 | `GET /app/mall/public/products/{id}/skus` | 匿名 | `List<MallPublicSku>` / `listProductSkus` | `test/features/mall/mall_browse_and_deeplink_test.dart` |
| 购物车 | `GET /app/mall/cart` | 登录 | `MallCart` / `getCart` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 购物车 | `POST /app/mall/cart/items` | 登录 | `addCartItem` ➔ `MallCart` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 购物车 | `PUT /app/mall/cart/items` | 登录 | `updateCartItems` ➔ `MallCart` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 购物车 | `DELETE /app/mall/cart/items` | 登录 | JSON Body `skuIds` / `deleteCartItems` ➔ `MallCart` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 地址 | `GET /app/mall/addresses` | 登录 | `List<MallAddress>` / `listAddresses` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 地址 | `POST /app/mall/addresses` | 登录 | `MallAddressSaveRequest` / `createAddress` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 地址 | `PUT /app/mall/addresses/{id}` | 登录 | `MallAddressSaveRequest` / `updateAddress` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 地址 | `PUT /app/mall/addresses/{id}/default` | 登录 | `setDefaultAddress` ➔ `MallAddress` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 地址 | `DELETE /app/mall/addresses/{id}` | 登录 | `deleteAddress` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 结算 | `POST /app/mall/orders/preview` | 登录 | `MallOrderPreview` / `previewOrder` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 结算 | `POST /app/mall/orders` | 登录 | `MallOrderCreateRequest` / `createOrder` | `test/features/mall/mall_cart_address_checkout_test.dart` |
| 订单 | `GET /app/mall/orders/page` | 登录 | `MallPageResult<MallOrder>` / `pageOrders` | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 订单 | `GET /app/mall/orders/{orderNo}` | 登录 | `MallOrder` / `getOrderDetail`（轮询真源） | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 订单 | `POST /app/mall/orders/{orderNo}/cancel` | 登录 | `cancelOrder` ➔ `MallOrder` | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 订单 | `POST /app/mall/orders/{orderNo}/confirm-receive` | 登录 | `confirmReceive` ➔ `MallOrder` | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 支付 | `POST /app/mall/orders/{orderNo}/pay` | 登录 | `tradeScene: "APP"` ➔ `PayUnifiedOrderResult` | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 支付 | `POST /app/mall/orders/{orderNo}/mock-pay` | 登录 | `confirmMockPay` ➔ `MallMockPayResult` | `test/features/mall/mall_cashier_pay_and_order_test.dart` |
| 售后 | `POST /app/mall/after-sales/evidence/upload` | 登录 | multipart `file` ➔ `MallMediaUpload` | `test/features/mall/mall_after_sale_test.dart` |
| 售后 | `POST /app/mall/after-sales` | 登录 | `MallAfterSaleApplyRequest` / `applyAfterSale` | `test/features/mall/mall_after_sale_test.dart` |
| 售后 | `GET /app/mall/after-sales/page` | 登录 | `MallPageResult<MallAfterSale>` / `pageAfterSales` | `test/features/mall/mall_after_sale_test.dart` |
| 售后 | `GET /app/mall/after-sales/{afterSaleNo}` | 登录 | `MallAfterSale` / `getAfterSaleDetail` | `test/features/mall/mall_after_sale_test.dart` |
| 售后 | `POST /app/mall/after-sales/{afterSaleNo}/return-logistics` | 登录 | `MallAfterSaleReturnLogisticsRequest` / `submitReturnLogistics` | `test/features/mall/mall_after_sale_test.dart` |
| 售后 | `POST /app/mall/after-sales/{afterSaleNo}/cancel` | 登录 | `cancelAfterSale` ➔ `MallAfterSale` | `test/features/mall/mall_after_sale_test.dart` |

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

# 4. 推送前全量离线门禁（自动排除 live-backend 真连冒烟）
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --exclude-tags live-backend --coverage
bash scripts/check-mall-prune.sh

# 5. 聚合工作区快捷入口（从根仓执行，可选 --apk 构建 Debug APK）
bash scripts/solid.sh check app
bash scripts/solid.sh build app --apk

# 6. 独立单仓白标脱壳入口（Schema v1.4，支持 --extensions member 单裁商城）
bash scripts/customize.sh --help

# 7. 按需本地真连后端幂等冒烟（默认由 dart_test.yaml 跳过）
SOLID_LIVE_API_BASE_URL=http://127.0.0.1:28100 flutter test --tags live-backend --run-skipped
```

> **双端签名、上架与真机签收指南**：`config/dart_defines.local.json`、`android/key.properties`、`ios/Runner/Runner.entitlements`（Associated Domains 与 Sign in with Apple）、备案回填、原生多分辨率图标/闪屏刷新与真机人工签收清单，详见 [`docs/deployment.md`](./docs/deployment.md)。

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

### 3.1 隐私冷启动门禁、品牌单源与离线合规文档
- **配置项**：品牌配置单源 `lib/core/config/brand_config.dart`（`shortName`、`appTitle`、`storagePrefix`、`urlScheme`、`defaultPackageName`、`primaryColorLight`/`primaryColorDark`、`legalEntityName`、`supportEmail`、`icpRecordNo`、`appFilingNo`、`filingQueryUrl`）；`SolidTheme` 基于当前品牌主色动态派生 `primaryHover`/`primarySoft`，`app.dart` 直接消费 `BrandConfig.current.appTitle`。
- **核心调用**：`privacyProvider.loadInitial()` 仅读取 `AppPreferences.isPrivacyAccepted()`；同意后按序触发安全存储初始化、微信按需懒注册、偏好加载、引导配置拉取、会话恢复与异步版本检查；`/legal/:docType` 由 `buildLegalDocument` 纯 Dart 模板离线渲染。
- **边界防御**：拒签态绝不闪退（Android 调用 `SystemNavigator.pop`，iOS 隐藏退出按钮）；`/legal/sdk-list` 内置 `EXT:MALL` 围栏，避免单裁商城后残留过期 SDK 披露；`scripts/check-mall-prune.sh` 动态解析 `pubspec.yaml` 包名并配合单测动态断言，确保白标改包名后无假阳性。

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

### 3.6 公开商品浏览、SKU 矩阵与门店隔离搜索历史
- **配置项**：自治双语字典 `lib/features/mall/l10n/mall_l10n.dart`（严禁写入核心 ARB）；本地历史按当前门店上下文 `tenantId` 隔离存储最近 10 条关键词。
- **核心调用**：`MallPublicApi` 显式设 `includeAuthToken: false` 匿名调用 5 项 `/app/mall/public/**`；`MallHomeSection` 通过无环槽位嵌入首页；`MallProductDetailPage` 渲染纯文字/图片组成的结构化详情块，接入全屏双指画廊（`SolidImageGallery`）与携带 iPad 非空锚点矩形的原生系统分享（`ShareFacade`）。
- **边界防御**：每次打开规格弹层前重拉实时 SKU 价格与库存，单规格自动选中、多规格动态置灰不可售组合并钳制购买数量在 `1 .. min(stock, 99)`；分享与外跳全量包裹应用锁 `runSuspended` 防后台 `30s` 误锁；扫码与外部 Deep Link 统一经 `EntryLinkCoordinator` 避让支付回调并落回首页栈底后入栈目标页。

### 3.7 购物车同步、三级区划收货地址与双路径防跳价结算
- **配置项**：纯本地静态 34 省级行政区划数据源 `lib/features/mall/data/pca_regions.dart`（零联网依赖）；单次消费选址临时会话 `selectedCheckoutAddressProvider`。
- **核心调用**：`CartNotifier` 以服务端为唯一真源，在引导就绪、登录成功、切入购物车 Tab（经 `CartLifecycleHooks.refreshIfAuthenticated`）与购物车结算成单后自动刷新；`MallTradeApi` 删除购物车严格经 JSON Body 传 `skuIds`；`MallCheckoutPage` 独立支撑购物车结算（`CART`）与直购结算（`DIRECT_BUY`）两条路径。
- **边界防御**：游客态进入 `/cart` 留驻温和引导卡而非弹飞离开 Tab；`128015`/`128016`/`128017`/`128019`/`128020` 给出明确中文/英文提示；提交订单携带 `expectedPayAmount` 与 `clientOrderToken`——命中 `128023` 弹窗后重签令牌并重拉预览，命中 `128024` 引导前往订单列表。

### 3.8 动态收银台、原生双渠道实物支付与 `6 × 1.5s` 轮询
- **配置项**：支付宝与微信原生查询白名单及 iOS `UIScene` 回调透传（严守不开启全局 `NSAllowsArbitraryLoads = true`）；微信支付与登录共享同一 `Fluwx` 单例及隐私后懒注册态。
- **核心调用**：`MallOrderApi.initiatePay` 全渠道显式传 `tradeScene = "APP"`；`PayUnifiedOrderResult` 扁平映射服务端 15 字段（微信反序列化 `appParamsJson` 并转换秒级整型 `timestamp`，支付宝原样透传纯字符串 `orderString`）；`resolveOrderPayChannels` 按服务端 `availablePayChannels` 顺序解析并双门控 `MOCK`（`mockPayEnabled == true` 且含 `MOCK` 或为空）；`pollOrderUntilSettled` 最多执行 `6 × 1.5s` 订单详情轮询。
- **边界防御**：严禁仅凭前端 SDK 返码判成功——微信取消（`-2`）与支付宝取消（`6001`）留驻收银台重试，成功/处理中/结果未知态均进入服务端轮询；支付外跳包裹 `runSuspended`；命中 `128025` 自动收敛为已关闭视图，无可用通道时展示友好降级卡；模拟沙箱严格先调 `/pay(MOCK, APP)` 再调 `/mock-pay`。

### 3.9 订单履约、等宽倒计时与整单售后私有凭证
- **配置项**：`OrderCountdownText` 强制采用等宽数字（`tabularFigures`）；售后凭证上限 6 张、单张不超过 `5MB`，支持 JPG/JPEG/PNG/WEBP。
- **核心调用**：订单列表 5 Tab 与详情覆盖取消未付单、复制物流单号、确认收货与售后摘要跳转；售后列表 7 Tab、申请页与详情页封装 6 项 `/app/mall/after-sales/**`，`after_sale_rules.dart` 根据订单主状态自动锁定整单售后类型（待发货锁仅退款、已发货/窗口内已完成锁退货退款），`sanitizeEvidenceKeys` 清洗确保提交仅携带相对对象键 `evidenceKeys`。
- **边界防御**：零宽泛存储权限选图（拍照前弹窗说明用途、永久拒绝跳设置、全程包裹 `runSuspended`）；详情页 2 小时预签名凭证图接入全屏双指画廊；在途售后存在时禁确认收货（`128026`），命中 `128031~128034` 给出结构化提示。

---

## 4. `EXT:MALL` 扩展槽位与非功能安全边界

- **无环扩展接缝与单点装配**：`lib/core/hooks/session_hooks.dart`（`SessionHooksRegistry`）、`lib/core/hooks/mall_slots.dart`（`MallUiSlots` / `MallNavigationDelegate` / `mallSessionBootstrapProvider`）与 `lib/app/router/app_router.dart`（`MallShellExtension`）；所有商城 Provider 与页面引用唯一收口在 `lib/app/mall_wiring.dart` 的 `// === EXT:MALL:START/END ===` 围栏与 `pubspec.yaml` 的 `# === EXT:MALL:START/END ===` 围栏内。
- **双态物理裁剪与零残留校验**：`bash scripts/check-mall-prune.sh` 在纯会员态检查零商城源码、插件与 `test/live/live_mall_smoke_test.dart` 残留；在商城态拷贝至临时目录，移除 `lib/features/mall`、`test/features/mall` 与 `test/live/live_mall_smoke_test.dart`，剥离 Dart 与 `pubspec.yaml` 围栏，执行零残留扫描并运行 `flutter pub get && flutter analyze --fatal-infos && flutter test --exclude-tags live-backend`（支持 `SKIP_PRUNE_TESTS=1` 快速模式跳过单测）。
- **真连冒烟标签隔离**：`dart_test.yaml` 将 `live-backend` 标签设为默认跳过并提供 `presets.live`；CI 与裁剪脚本显式传 `--exclude-tags live-backend`；`test/live/live_member_smoke_test.dart`（零引用商城）与 `test/live/live_mall_smoke_test.dart`（幂等闭环）按需通过 `SOLID_LIVE_API_BASE_URL` 显式运行。
- **原生门面全收口**：核心层 `lib/core/platform/` 收口会员原生插件，商城域 `lib/features/mall/platform/` 收口 `wechat_pay_facade`、`alipay_facade` 与 `share_facade`，业务页面严禁直调插件 SDK。
- **零 mock 代码生成测试架构**：统一由 `test/support/stub_http_client_adapter.dart`、`test/support/fake_platform_facades.dart` 与 `test/features/mall/support/fake_mall_facades.dart` 在最外层 I/O 边界桩化，配合 `test/features/mall/mall_cross_slice_integration_test.dart`（直接复用 `buildMallProviderOverrides()`）与 `test/integration/spec12b_cross_slice_integration_test.dart` 验证跨切片不变量。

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
| `126001` / `126003` | 支付商户未配置 / 已停用 | 展示不可用降级卡或提示切换方式 |
| `126008` / `126010` | 订单已支付 / 支付状态不允许 | 刷新订单详情收敛真实状态 |
| `126011` / `126014` / `126018` | 并发锁繁忙 / 网关失败 / 生产禁模拟支付 | 提示重试、切换渠道或隐藏沙箱入口 |
| `128001` | 当前门店未开通 `mall` 套餐 | 调用购物车清理钩子并重拉引导配置降级 2 Tab |
| `128002~128014` | 轮播/分类/商品/规格配置或状态异常 | 友好空态/下架提示并支持返回或刷新 |
| `128015~128020` | 库存不足 / 购物车 50 种上限 / 无有效项 / 地址 20 条上限 / 数量越界 | 精准文案提示并留驻当前表单或刷新购物车 |
| `128021~128022` | 订单不存在 / 状态不支持操作 | 提示并刷新订单详情 |
| `128023` | 商品价格已变动 | 弹窗确认后重签 `clientOrderToken` 并重拉结算预览 |
| `128024` | 订单重复提交 | 弹窗拦截并引导前往订单列表 |
| `128025` | 订单已超时关闭 | 立即重拉详情并收敛为已关闭视图 |
| `128026` | 存在进行中售后申请 | 阻断确认收货并引导查看售后进度 |
| `128027~128029` | 支付未启用 / 缺 openId / 模拟支付禁用 | 展示不可用提示并收敛可用通道 |
| `128030~128034` | 售后不存在 / 重复 / 超期 / 状态不允许 / 凭证非法超限 | 明确提示并刷新售后视图 |

---

## 6. 协作与文档导航

- [`AGENTS.md`](./AGENTS.md) · [`CONTEXT.md`](./CONTEXT.md) · [`llms.txt`](./llms.txt)
- [`docs/deployment.md`](./docs/deployment.md)（Android/iOS 构建、签名、GitHub Actions 双平台自动发版、备案回填、原生图标/闪屏刷新与真机上架签收清单）
- [`.github/workflows/release.yml`](./.github/workflows/release.yml)（双端 Release APK / AAB / IPA 自动构建与 GitHub Release 发布流水线）
- [`docs/adr/0001-privacy-gate-runtime-and-static-shell-architecture.md`](./docs/adr/0001-privacy-gate-runtime-and-static-shell-architecture.md)
- [`docs/agents/contracts.md`](./docs/agents/contracts.md) · [`docs/agents/issue-tracker.md`](./docs/agents/issue-tracker.md)
