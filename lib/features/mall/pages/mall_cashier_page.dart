/// 动态收银台与支付结果页（路由：`/mall/cashier/:orderNo`，受登录守卫保护）。
///
/// 核心流程与约束：
/// 1. 严格按服务端 `availablePayChannels` 顺序动态呈现实物商品支付通道；
/// 2. `MOCK` 沙箱按钮遵守 `mockPayEnabled && (availablePayChannels 含 MOCK 或为空)` 双门控，
///    且严格先调 `POST /pay(MOCK, APP)` 再调 `POST /mock-pay`；
/// 3. 微信与支付宝全部发起请求显式传 `tradeScene = "APP"`，外跳 SDK 均包裹应用锁 `runSuspended`；
/// 4. SDK 返回成功或结果未知态后统一执行 `6 × 1.5s` 轮询订单详情，以服务端状态为唯一真源。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_result.dart';
import '../../../core/network/app_error_codes.dart';
import '../../../core/platform/platform_exceptions.dart';
import '../../../core/platform/platform_providers.dart';
import '../../../core/theme/solid_theme.dart';
import '../../../core/theme/solid_theme_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../member/providers/app_lock_provider.dart';
import '../../member/providers/tenant_boot_provider.dart';
import '../data/mall_order_api.dart';
import '../data/mall_pay_models.dart';
import '../data/mall_trade_models.dart';
import '../l10n/mall_l10n.dart';
import '../platform/alipay_facade.dart';
import '../platform/mall_platform_providers.dart';
import '../platform/wechat_pay_facade.dart';
import '../utils/order_pay_orchestrator.dart';
import '../widgets/order_countdown_text.dart';

/// 动态收银台与支付结果统一页面。
class MallCashierPage extends ConsumerStatefulWidget {
  /// 构造收银台页面。
  const MallCashierPage({super.key, required this.orderNo});

  /// 商城业务订单号。
  final String orderNo;

  @override
  ConsumerState<MallCashierPage> createState() => _MallCashierPageState();
}

class _MallCashierPageState extends ConsumerState<MallCashierPage> {
  MallOrder? _order;
  PayChannelType? _selectedChannel;
  bool _loading = true;
  bool _hasError = false;
  bool _paying = false;
  bool _confirmingAfterPay = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_refreshOrder(initial: true));
    });
  }

  Future<void> _refreshOrder({bool initial = false}) async {
    if (initial) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }
    try {
      final order = await ref
          .read(mallOrderApiProvider)
          .getOrderDetail(widget.orderNo);
      if (!mounted) {
        return;
      }
      final channels = resolveOrderPayChannels(order);
      final nextSelected =
          (_selectedChannel != null && channels.contains(_selectedChannel))
          ? _selectedChannel
          : (channels.isNotEmpty ? channels.first : null);
      setState(() {
        _order = order;
        _selectedChannel = nextSelected;
        _loading = false;
        _hasError = false;
        if (order.status != MallOrderStatus.pendingPay) {
          _confirmingAfterPay = false;
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        if (initial || _order == null) {
          _hasError = true;
        }
      });
    }
  }

  void _showToast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handlePay() async {
    if (_paying) {
      return;
    }
    final order = _order;
    final channel = _selectedChannel;
    if (order == null || channel == null) {
      return;
    }

    final l10n = MallL10n.of(context);
    setState(() => _paying = true);
    try {
      switch (channel) {
        case PayChannelType.wechatPay:
          await _executeWechatPay(order, l10n);
        case PayChannelType.alipay:
          await _executeAlipay(order, l10n);
        case PayChannelType.mock:
          await _executeMockPay(order);
      }
    } on PlatformUnavailableException catch (error) {
      _showToast(_resolvePlatformError(channel, error.reason, l10n));
    } on FormatException {
      _showToast(l10n.payFailed);
    } on AppApiException catch (error) {
      await _handleApiError(error, l10n);
    } catch (_) {
      _showToast(l10n.payFailed);
    } finally {
      if (mounted) {
        setState(() => _paying = false);
      }
    }
  }

  Future<void> _executeWechatPay(MallOrder order, MallL10n l10n) async {
    final env = ref.read(appEnvProvider);
    final unified = await ref
        .read(mallOrderApiProvider)
        .initiatePay(
          order.orderNo,
          channel: PayChannelType.wechatPay,
          tradeScene: PayTradeScene.app,
        );
    if (!unified.available || unified.appParamsJson.trim().isEmpty) {
      _showToast(l10n.payUnavailable);
      await _refreshOrder();
      return;
    }
    // 严格反序列化 appParamsJson 小写键并转整型 timestamp，切勿误用 orderString。
    final payRequest = WechatPayRequest.fromAppParamsJson(
      unified.appParamsJson,
    );
    final result = await ref
        .read(appLockProvider.notifier)
        .runSuspended(
          () => ref
              .read(wechatPayFacadeProvider)
              .pay(env: env, request: payRequest),
        );

    switch (result.outcome) {
      case WechatPayOutcome.success:
        await _pollOrderAfterPay(l10n);
      case WechatPayOutcome.cancelled:
        _showToast(l10n.payCancelled);
      case WechatPayOutcome.failed:
        _showToast(l10n.payFailed);
    }
  }

  Future<void> _executeAlipay(MallOrder order, MallL10n l10n) async {
    final env = ref.read(appEnvProvider);
    final unified = await ref
        .read(mallOrderApiProvider)
        .initiatePay(
          order.orderNo,
          channel: PayChannelType.alipay,
          tradeScene: PayTradeScene.app,
        );
    if (!unified.available || unified.orderString.trim().isEmpty) {
      _showToast(l10n.payAlipayMissingConfig);
      await _refreshOrder();
      return;
    }
    final universalLink = env.deepLinkHost.trim().isEmpty
        ? null
        : 'https://${env.deepLinkHost.trim()}/';
    final result = await ref
        .read(appLockProvider.notifier)
        .runSuspended(
          () => ref
              .read(alipayFacadeProvider)
              .pay(
                orderString: unified.orderString,
                universalLink: universalLink,
              ),
        );

    switch (result.outcome) {
      case AlipayOutcome.needVerify:
        await _pollOrderAfterPay(l10n);
      case AlipayOutcome.cancelled:
        _showToast(l10n.payCancelled);
      case AlipayOutcome.failed:
        _showToast(l10n.payFailed);
    }
  }

  Future<void> _executeMockPay(MallOrder order) async {
    final api = ref.read(mallOrderApiProvider);
    // 先创建 APP 场景支付单，再调用 mock-pay 穿透真实 HMAC 回调闭环。
    await api.initiatePay(
      order.orderNo,
      channel: PayChannelType.mock,
      tradeScene: PayTradeScene.app,
    );
    await api.confirmMockPay(order.orderNo, reason: '原生 App 沙箱模拟确认支付');
    await _refreshOrder();
  }

  Future<void> _pollOrderAfterPay(MallL10n l10n) async {
    final api = ref.read(mallOrderApiProvider);
    final delay = ref.read(payPollDelayProvider);
    final pollResult = await pollOrderUntilSettled(
      fetchOrder: () => api.getOrderDetail(widget.orderNo),
      maxAttempts: 6,
      interval: const Duration(milliseconds: 1500),
      delay: delay,
    );
    if (!mounted) {
      return;
    }
    final channels = resolveOrderPayChannels(pollResult.order);
    setState(() {
      _order = pollResult.order;
      _selectedChannel =
          (_selectedChannel != null && channels.contains(_selectedChannel))
          ? _selectedChannel
          : (channels.isNotEmpty ? channels.first : null);
      _confirmingAfterPay = pollResult.outcome == OrderPollOutcome.confirming;
    });
    if (pollResult.outcome == OrderPollOutcome.confirming) {
      _showToast(l10n.payConfirming);
    }
  }

  String _resolvePlatformError(
    PayChannelType channel,
    PlatformUnavailableReason reason,
    MallL10n l10n,
  ) {
    if (reason == PlatformUnavailableReason.userCancelled) {
      return l10n.payCancelled;
    }
    if (channel == PayChannelType.wechatPay) {
      return switch (reason) {
        PlatformUnavailableReason.appNotInstalled => l10n.payWechatNotInstalled,
        PlatformUnavailableReason.missingConfig => l10n.payWechatMissingConfig,
        _ => l10n.payFailed,
      };
    }
    if (channel == PayChannelType.alipay) {
      return switch (reason) {
        PlatformUnavailableReason.appNotInstalled => l10n.payAlipayNotInstalled,
        PlatformUnavailableReason.missingConfig => l10n.payAlipayMissingConfig,
        _ => l10n.payFailed,
      };
    }
    return l10n.payFailed;
  }

  Future<void> _handleApiError(AppApiException error, MallL10n l10n) async {
    switch (error.code) {
      case AppErrorCodes.mallOrderExpired:
        _showToast(l10n.errOrderExpired);
        await _refreshOrder();
      case AppErrorCodes.mallPayServiceUnavailable:
        _showToast(l10n.errPayServiceUnavailable);
        await _refreshOrder();
      case AppErrorCodes.mallMockPayDisabled:
        _showToast(l10n.errMockPayDisabled);
        await _refreshOrder();
      case AppErrorCodes.payOrderAlreadyPaid:
        _showToast(l10n.errOrderAlreadyPaid);
        await _refreshOrder();
      case AppErrorCodes.payOrderStateNotAllowed:
        _showToast(l10n.errOrderStateNotAllowed);
        await _refreshOrder();
      case AppErrorCodes.payLockBusy:
        _showToast(l10n.errPayLockBusy);
      case AppErrorCodes.payChannelGatewayFailed:
        _showToast(l10n.errPayGatewayFailed);
      default:
        _showToast(
          error.message.trim().isNotEmpty ? error.message : l10n.payFailed,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TenantBootState>(tenantBootProvider, (previous, next) {
      if (previous?.config?.effectiveTenantId !=
              next.config?.effectiveTenantId &&
          next.status == BootStatus.ready) {
        unawaited(_refreshOrder(initial: true));
      }
    });

    final l10n = MallL10n.of(context);
    final tokens = context.solidTokens;
    final order = _order;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cashierTitle)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_hasError || order == null)
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.orderDetailLoadFailed,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => _refreshOrder(initial: true),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            : _buildOrderStateBody(order, l10n, tokens),
      ),
      bottomNavigationBar:
          (order != null && order.status == MallOrderStatus.pendingPay)
          ? _buildPendingBottomBar(order, l10n, tokens)
          : null,
    );
  }

  Widget _buildOrderStateBody(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    if (order.status == MallOrderStatus.closed) {
      return _buildResultView(
        key: const ValueKey<String>('cashier_closed_view'),
        icon: Icons.cancel_outlined,
        iconColor: tokens.textSecondary,
        title: l10n.cashierClosedTitle,
        subtitle: order.closeReason.isNotEmpty
            ? order.closeReason
            : l10n.orderStatusClosed,
        order: order,
        l10n: l10n,
        tokens: tokens,
      );
    }
    if (order.status != MallOrderStatus.pendingPay) {
      return _buildResultView(
        key: const ValueKey<String>('cashier_paid_view'),
        icon: Icons.check_circle_outline_rounded,
        iconColor: tokens.success,
        title: l10n.cashierPaidTitle,
        subtitle: l10n.cashierPaidSubtitle,
        order: order,
        l10n: l10n,
        tokens: tokens,
      );
    }

    final channels = resolveOrderPayChannels(order);

    return RefreshIndicator(
      onRefresh: _refreshOrder,
      child: ListView(
        key: const ValueKey<String>('cashier_pending_view'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: <Widget>[
                  Text(
                    l10n.cashierAmountLabel,
                    style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    MoneyFormat.formatYuanString(
                      order.payAmount,
                      withSymbol: true,
                    ),
                    key: const ValueKey<String>('cashier_pay_amount'),
                    style: SolidTheme.tabularFigures(
                      TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: tokens.price,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OrderCountdownText(
                    key: const ValueKey<String>('cashier_countdown'),
                    expireTime: order.expireTime,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.warning,
                    ),
                    onExpired: () => unawaited(_refreshOrder()),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${l10n.orderNoLabel}：${order.orderNo}',
                    style: SolidTheme.tabularFigures(
                      TextStyle(fontSize: 12, color: tokens.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_confirmingAfterPay) ...<Widget>[
            const SizedBox(height: 12),
            Card(
              key: const ValueKey<String>('cashier_confirming_banner'),
              color: tokens.primarySoft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.hourglass_top_rounded,
                      size: 18,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.payConfirming,
                        style: TextStyle(fontSize: 13, color: tokens.primary),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey<String>('cashier_refresh_button'),
                      onPressed: () => unawaited(_refreshOrder()),
                      child: Text(l10n.refresh),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            l10n.cashierSelectChannelTitle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (channels.isEmpty)
            Card(
              key: const ValueKey<String>('cashier_unavailable_card'),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.payments_outlined,
                      size: 36,
                      color: tokens.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.payUnavailable,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      key: const ValueKey<String>('cashier_refresh_button'),
                      onPressed: () => unawaited(_refreshOrder()),
                      child: Text(l10n.cashierRefreshStatus),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: <Widget>[
                  for (var i = 0; i < channels.length; i++) ...<Widget>[
                    _buildChannelTile(channels[i], l10n, tokens),
                    if (i < channels.length - 1)
                      Divider(height: 1, color: tokens.border),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChannelTile(
    PayChannelType channel,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final (icon, title, subtitle) = switch (channel) {
      PayChannelType.wechatPay => (
        Icons.chat_bubble_outline_rounded,
        l10n.payWechat,
        l10n.payWechatDesc,
      ),
      PayChannelType.alipay => (
        Icons.account_balance_wallet_outlined,
        l10n.payAlipay,
        l10n.payAlipayDesc,
      ),
      PayChannelType.mock => (
        Icons.science_outlined,
        l10n.payMock,
        l10n.payMockDesc,
      ),
    };
    final selected = _selectedChannel == channel;

    return ListTile(
      key: ValueKey<String>('cashier_channel_${channel.apiValue}'),
      leading: Icon(icon, color: tokens.primary),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: tokens.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
      ),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? tokens.primary : tokens.textSecondary,
      ),
      onTap: _paying ? null : () => setState(() => _selectedChannel = channel),
    );
  }

  Widget _buildPendingBottomBar(
    MallOrder order,
    MallL10n l10n,
    SolidThemeTokens tokens,
  ) {
    final channels = resolveOrderPayChannels(order);
    if (channels.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: FilledButton(
          key: const ValueKey<String>('cashier_pay_button'),
          onPressed: (_paying || _selectedChannel == null)
              ? null
              : () => unawaited(_handlePay()),
          child: Text(
            '${l10n.cashierPayNow} ${MoneyFormat.formatYuanString(order.payAmount, withSymbol: true)}',
            style: SolidTheme.tabularFigures(
              const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultView({
    required Key key,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required MallOrder order,
    required MallL10n l10n,
    required SolidThemeTokens tokens,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            key: key,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: 52, color: iconColor),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    MoneyFormat.formatYuanString(
                      order.payAmount,
                      withSymbol: true,
                    ),
                    style: SolidTheme.tabularFigures(
                      TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${l10n.orderNoLabel}：${order.orderNo}',
                    style: SolidTheme.tabularFigures(
                      TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey<String>('cashier_view_order_button'),
                      onPressed: () => context.pushReplacement(
                        AppRoutes.mallOrderDetailPath(order.orderNo),
                      ),
                      child: Text(l10n.cashierViewOrder),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: const ValueKey<String>('cashier_back_home_button'),
                      onPressed: () => context.go(AppRoutes.home),
                      child: Text(l10n.cashierBackHome),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
