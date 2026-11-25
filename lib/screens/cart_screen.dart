import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/pos_user.dart';
import '../models/quote.dart';
import '../router/app_router.dart';
import 'camera_scan_screen.dart';
import '../data/offline_catalog.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../state/auth_service.dart';
import '../state/permission_service.dart';
import '../state/shift_service.dart';
import '../state/locale_service.dart';
import '../state/order_flow_controller.dart';
import '../state/store_config_service.dart';
import '../utils/money.dart';
import '../utils/scan_actions.dart';
import '../widgets/cart_line_tile.dart';
import '../utils/locale_name.dart';
import '../widgets/manual_code_dialog.dart';
import '../state/held_sales_service.dart';
import '../widgets/customer_picker.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/product_catalog.dart';
import '../widgets/weight_dialog.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _itemKeys = {};
  final Set<int> _flashingIds = {};
  Timer? _flashTimer;
  late final OrderFlowController _flow;

  @override
  void initState() {
    super.initState();
    _flow = context.read<OrderFlowController>();
    _flow.addListener(_onFlowChanged);
    // Is a shift open on this terminal? (Only asked of cashiers who may work
    // the drawer.) Quietly ignored if the server cannot be reached.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) shiftService.refresh(context.read<ApiClient>());
      offlineCatalog.syncNow();
    });
  }

  void _onFlowChanged() {
    final flow = _flow;
    final touched = flow.lastTouchedProductId;
    if (touched == null || !mounted) return;
    flow.lastTouchedProductId = null; // consume — no notifyListeners needed

    // Flash highlight
    setState(() => _flashingIds.add(touched));
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _flashingIds.clear());
    });

    // Scroll the item into view after the frame renders with the new item
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = _itemKeys[touched];
      final ctx = key?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            alignment: 0.5);
      }
    });
  }

  GlobalKey _keyFor(int productId) =>
      _itemKeys.putIfAbsent(productId, GlobalKey.new);

  @override
  void dispose() {
    _flow.removeListener(_onFlowChanged);
    _scrollController.dispose();
    _flashTimer?.cancel();
    super.dispose();
  }

  bool _creatingOrder = false;

  void _snack(String text, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  String _couponMessage(String code) {
    final l = AppLocalizations.of(context)!;
    switch (code) {
      case 'COUPON_NOT_FOUND':
        return l.couponErrNotFound;
      case 'COUPON_DISABLED':
        return l.couponErrDisabled;
      case 'COUPON_NOT_YET_VALID':
        return l.couponErrNotYetValid;
      case 'COUPON_EXPIRED':
        return l.couponErrExpired;
      case 'COUPON_WRONG_STORE':
        return l.couponErrWrongStore;
      case 'COUPON_USAGE_LIMIT_REACHED':
        return l.couponErrUsageLimit;
      case 'COUPON_USER_LIMIT_REACHED':
        return l.couponErrUserLimit;
      case 'COUPON_AMOUNT_EXHAUSTED':
      case 'COUPON_USER_AMOUNT_EXHAUSTED':
        return l.couponErrAmountExhausted;
      case 'COUPON_MINIMUM_ORDER_NOT_MET':
        return l.couponErrMinimumOrder;
      case 'COUPON_NOT_COMBINABLE':
        return l.couponErrNotCombinable;
      case 'COUPON_NOT_APPLICABLE':
        return l.couponErrNotApplicable;
      case 'ORDER_TOTAL_NOT_POSITIVE':
        return l.couponErrTotalNotPositive;
      default:
        return l.couponErrGeneric;
    }
  }

  Future<void> _openCouponSheet() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final fieldFocus = FocusNode();
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.couponSheetTitle,
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            // No autofocus: the keypad opens only when the customer taps the
            // field. The camera button hands focus away before opening the
            // scanner and the scanned code is applied straight away, so a
            // scan never types into the field or brings the keypad up.
            TextField(
              controller: controller,
              focusNode: fieldFocus,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: l10n.couponCodeHint,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: l10n.couponScanTooltip,
                  icon: const Icon(Icons.photo_camera_outlined),
                  onPressed: () async {
                    fieldFocus.unfocus();
                    final scanned = await Navigator.of(ctx).push<String>(
                      MaterialPageRoute(
                        builder: (_) => CameraScanScreen(
                          title: l10n.couponScanTitle,
                          showClearAll: false,
                        ),
                      ),
                    );
                    fieldFocus.unfocus();
                    if (scanned != null &&
                        scanned.trim().isNotEmpty &&
                        ctx.mounted) {
                      Navigator.of(ctx).pop(_couponFromScan(scanned));
                    }
                  },
                ),
              ),
              onSubmitted: (v) => Navigator.of(ctx).pop(v),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: Text(l10n.couponApply),
            ),
          ],
        ),
      ),
    );
    // Not disposed here: the sheet is still animating out and uses them.
    if (code == null || code.trim().isEmpty || !mounted) return;
    final rejected =
        await context.read<OrderFlowController>().applyCoupon(code);
    if (!mounted) return;
    _snack(rejected == null
        ? l10n.couponAppliedMessage
        : _couponMessage(rejected));
  }

  /// Typed barcode (no scanner, or a label that will not scan).
  Future<void> _enterBarcode() async {
    final l10n = AppLocalizations.of(context)!;
    final code =
        await showManualCodeDialog(context, title: l10n.saleEnterBarcode);
    if (code == null || code.isEmpty || !mounted) return;
    await addScannedBarcodeToCart(context, code);
  }

  /// Typed quantity for a line (tap the number on the stepper).
  Future<void> _editQuantity(int productId, double current) async {
    final l10n = AppLocalizations.of(context)!;
    final item = _flow.cart.firstWhere((c) => c.productId == productId);
    if (item.soldByWeight) {
      // A weight: decimals allowed, typed in kg.
      final w = await showWeightDialog(context,
          productName: localeName(
              item.name, localeService.locale.languageCode),
          initial: current);
      if (w != null) await _flow.updateQuantity(productId, w);
      return;
    }
    final controller = TextEditingController(text: '${current.round()}');
    controller.selection =
        TextSelection(baseOffset: 0, extentOffset: controller.text.length);
    final flow = context.read<OrderFlowController>();
    final entered = await showDialog<int>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            void submit() {
              final q = int.tryParse(controller.text.trim());
              if (q == null || q < 1 || q > 9999) {
                setLocal(() => error = l10n.saleQuantityInvalid);
                return;
              }
              Navigator.of(ctx).pop(q);
            }

            return AlertDialog(
              title: Text(l10n.saleQuantityTitle),
              content: TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(errorText: error),
                onSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(l10n.commonCancel)),
                FilledButton(
                    onPressed: submit, child: Text(l10n.saleQuantitySet)),
              ],
            );
          },
        );
      },
    );
    if (entered != null) await flow.updateQuantity(productId, entered.toDouble());
  }

  Future<void> _pickCustomer() async {
    final picked = await showCustomerPicker(context);
    if (picked == null || !mounted) return;
    await context.read<OrderFlowController>().setCustomer(picked);
  }

  /// Puts the current cart aside (with an optional note) for the next customer.
  Future<void> _holdCart() async {
    final l10n = AppLocalizations.of(context)!;
    final flow = context.read<OrderFlowController>();
    if (flow.cart.isEmpty) return;
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.holdTitle),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.holdNoteHint),
            onSubmitted: (v) => Navigator.of(ctx).pop(v),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: Text(l10n.holdConfirm)),
        ],
      ),
    );
    if (note == null || !mounted) return;
    _holdNow(flow, note);
    _snack(l10n.holdDone);
  }

  void _holdNow(OrderFlowController flow, String note) {
    heldSalesService.hold(
      items: flow.cart,
      note: note,
      coupon: flow.couponCode,
      customer: flow.customer,
      total: flow.quote?.total ?? 0,
      currency: context.read<StoreConfigService>().storeCurrency,
    );
    flow.clearCart();
  }

  /// The list of held carts: resume one or delete it.
  Future<void> _showHeld() async {
    final l10n = AppLocalizations.of(context)!;
    final flow = context.read<OrderFlowController>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: heldSalesService,
        builder: (ctx, _) {
          final sales = heldSalesService.sales;
          return AlertDialog(
            title: Text(l10n.heldTitle),
            content: SizedBox(
              width: 420,
              child: sales.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text(l10n.heldEmpty)),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (final h in sales)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                h.note.isEmpty
                                    ? formatMoney(h.total, h.currency)
                                    : '${h.note} · ${formatMoney(h.total, h.currency)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                '${TimeOfDay.fromDateTime(h.heldAt).format(ctx)} · ${h.items.length} ${l10n.heldItemsWord}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: l10n.heldDelete,
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => heldSalesService.remove(h.id),
                                ),
                                FilledButton(
                                  onPressed: () async {
                                    final ok = await _confirmSwap(flow);
                                    if (!ok) return;
                                    if (ctx.mounted) Navigator.of(ctx).pop();
                                    heldSalesService.remove(h.id);
                                    flow.restoreCart(h.items,
                                        coupon: h.coupon, customer: h.customer);
                                  },
                                  child: Text(l10n.heldResume),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.commonOk)),
            ],
          );
        },
      ),
    );
  }

  /// Resuming over a cart that has items puts those items on hold first.
  Future<bool> _confirmSwap(OrderFlowController flow) async {
    if (flow.cart.isEmpty) return true;
    final l10n = AppLocalizations.of(context)!;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l10n.heldSwapBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.holdConfirm)),
        ],
      ),
    );
    if (go != true || !mounted) return false;
    _holdNow(flow, '');
    return true;
  }

  /// Signs the cashier out and returns to the sign-in screen. The cart is
  /// emptied: it belongs to the cashier who built it.
  Future<void> _signOut() async {
    final l10n = AppLocalizations.of(context)!;
    // A shift left open is easy to forget: ask before signing out.
    if (shiftService.isOpen && shiftService.isMine) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.shiftStillOpenTitle),
          content: Text(l10n.shiftStillOpenBody),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.commonCancel)),
            FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.shiftSignOutAnyway)),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    final nav = Navigator.of(context);
    final api = context.read<ApiClient>();
    context.read<OrderFlowController>().reset();
    shiftService.clear();
    await authService.logout(api);
    nav.pushNamedAndRemoveUntil(Routes.home, (r) => false);
  }

  /// Creates the order from the cart and goes straight to payment.
  Future<void> _payInCart() async {
    if (_creatingOrder) return;
    setState(() => _creatingOrder = true);
    final flow = context.read<OrderFlowController>();
    try {
      final order = await flow.checkout();
      if (!mounted) return;
      // The money is taken in a pop-up right over the cart.
      await showPaymentDialog(context, order: order);
    } on CouponRejectedException catch (e) {
      await flow.removeCoupon();
      _snack(_couponMessage(e.code));
    } on ApiException catch (e) {
      // The company can require an open shift before any sale; the backend
      // says so in words, so offer the way out right in the message.
      final needsShift = e.statusCode == 409 &&
          e.message.toLowerCase().contains('shift') &&
          shiftService.allowed;
      _snack(e.message,
          action: needsShift
              ? SnackBarAction(
                  label: AppLocalizations.of(context)!.shiftOpenButton,
                  onPressed: () => Navigator.of(context).pushNamed(Routes.shift))
              : null);
    } catch (_) {
      _snack(AppLocalizations.of(context)!.couponErrGeneric);
    } finally {
      if (mounted) setState(() => _creatingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flow = context.watch<OrderFlowController>();
    context.watch<ShiftService>(); // rebuild when the shift opens or closes
    final quote = flow.quote;
    final l10n = AppLocalizations.of(context)!;
    final currency = context.watch<StoreConfigService>().storeCurrency ??
        flow.order?.currency;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.cartTitle),
            ListenableBuilder(
              listenable: shiftService,
              builder: (context, _) {
                final store = context.read<StoreConfigService>().storeName;
                final parts = [
                  if (authService.displayName != null) authService.displayName!,
                  if (store != null && store.isNotEmpty) store,
                  if (shiftService.allowed && shiftService.loaded)
                    shiftService.isOpen ? l10n.topShiftOpen : l10n.topShiftClosed,
                ];
                if (parts.isEmpty) return const SizedBox.shrink();
                return Text(parts.join(' · '),
                    style: Theme.of(context).textTheme.bodySmall);
              },
            ),
          ],
        ),
        actions: [
          if (permissionService.can('CREATE_RETURNS'))
            IconButton(
              icon: const Icon(Icons.assignment_return_outlined),
              tooltip: l10n.returnsTitle,
              onPressed: () => Navigator.of(context).pushNamed(Routes.returns),
            ),
          if (shiftService.allowed)
            IconButton(
              icon: const Icon(Icons.account_balance_wallet_outlined),
              tooltip: l10n.shiftTitle,
              onPressed: () => Navigator.of(context).pushNamed(Routes.shift),
            ),
          ListenableBuilder(
            listenable: heldSalesService,
            builder: (context, _) => IconButton(
              icon: Badge(
                isLabelVisible: heldSalesService.count > 0,
                label: Text('${heldSalesService.count}'),
                child: const Icon(Icons.pause_circle_outline),
              ),
              tooltip: l10n.heldTitle,
              onPressed: _showHeld,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_outlined),
            tooltip: l10n.saleEnterBarcode,
            onPressed: _enterBarcode,
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: l10n.searchTitle,
            onPressed: () => Navigator.of(context).pushNamed(Routes.search),
          ),
          if (permissionService.canOpenDevTools)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
            ),
          IconButton(
            icon: const Icon(Icons.language_outlined),
            tooltip: l10n.settingsLanguage,
            onPressed: () {
              final next = localeService.locale.languageCode == 'en'
                  ? const Locale('ar')
                  : const Locale('en');
              localeService.setLocale(next);
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.cashierSignOut,
            onPressed: _signOut,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // A laptop or all-in-one terminal: items on the left, totals and
          // the Pay button always visible on the right.
          final wide = constraints.maxWidth >= 900;
          final Widget shiftBanner = (shiftService.allowed &&
                  shiftService.loaded &&
                  !shiftService.isOpen)
              ? Material(
                  color: Colors.orange.shade100,
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.info_outline,
                        color: Colors.orange.shade900),
                    title: Text(l10n.shiftBannerNone),
                    trailing: TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(Routes.shift),
                      child: Text(l10n.shiftOpenButton),
                    ),
                  ),
                )
              : const SizedBox.shrink();
          final Widget offlineBanner = ListenableBuilder(
            listenable: offlineCatalog,
            builder: (context, _) {
              final waiting = offlineCatalog.pendingOrders + offlineCatalog.deadOrders;
              if (!offlineCatalog.offline && waiting == 0) {
                return const SizedBox.shrink();
              }
              return Material(
                color: offlineCatalog.offline
                    ? Colors.red.shade100
                    : Colors.blue.shade50,
                child: ListTile(
                  dense: true,
                  leading: Icon(
                      offlineCatalog.offline
                          ? Icons.cloud_off_outlined
                          : Icons.cloud_upload_outlined,
                      color: offlineCatalog.offline
                          ? Colors.red.shade900
                          : Colors.blue.shade900),
                  title: Text(offlineCatalog.offline
                      ? l10n.offlineWorking
                      : '$waiting ${l10n.offlineWaitingSuffix}'),
                  trailing: waiting > 0
                      ? TextButton(
                          onPressed: () => Navigator.of(context)
                              .pushNamed(Routes.offlineSales),
                          child: Text(l10n.offlineSalesTitle),
                        )
                      : null,
                ),
              );
            },
          );
          final Widget errorBanner = flow.lastError != null
              ? Container(
                  width: double.infinity,
                  color: Colors.red.shade50,
                  padding: const EdgeInsets.all(12),
                  child: Text(flow.lastError!,
                      style: const TextStyle(color: Colors.red)),
                )
              : const SizedBox.shrink();
          final Widget customerBar = _CustomerBar(
            customer: flow.customer,
            onPick: _pickCustomer,
            onClear: () => flow.setCustomer(null),
          );
          final Widget listArea = Expanded(
            child: flow.cart.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.shopping_cart_outlined,
                              size: 72,
                              color: Theme.of(context).colorScheme.outline),
                          const SizedBox(height: 16),
                          Text(
                            l10n.cartEmptyTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.cartEmptySubtitle,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.outline),
                          ),
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.search),
                            label: Text(l10n.searchTitle),
                            onPressed: () =>
                                Navigator.of(context).pushNamed(Routes.search),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    itemCount: flow.cart.length,
                    itemBuilder: (context, i) {
                      final item = flow.cart[i];
                      QuoteLine? line;
                      if (quote != null) {
                        for (final l in quote.items) {
                          if (l.productId == item.productId) {
                            line = l;
                            break;
                          }
                        }
                      }
                      final controller = context.read<OrderFlowController>();
                      final flashing = _flashingIds.contains(item.productId);
                      return AnimatedContainer(
                        key: _keyFor(item.productId),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: flashing
                              ? Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.55)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: CartLineTile(
                          item: item,
                          line: line,
                          currency: currency,
                          onQuantityChanged: (q) =>
                              controller.updateQuantity(item.productId, q),
                          onRemove: () => controller.removeItem(item.productId),
                          onEditQuantity: () =>
                              _editQuantity(item.productId, item.quantity),
                        ),
                      );
                    },
                  ),
          );
          final Widget summary = _CartSummaryCard(
            subtotal: quote?.subtotal ?? 0.0,
            tax: quote?.tax ?? 0.0,
            total: quote?.total ?? 0.0,
            discount: quote?.discountAmount ?? 0.0,
            coupon: quote?.coupon,
            currency: currency,
            l10n: l10n,
            // A cart the offers bring down to nothing due is not an order.
            zeroDue: quote != null && flow.cart.isNotEmpty && quote.total <= 0,
            canCheckout: flow.cart.isNotEmpty &&
                !flow.busy &&
                !_creatingOrder &&
                !(quote != null && quote.total <= 0),
            // Coupons are entered right here in the cart, in every mode. Both
            // round buttons stay on screen with an empty cart (dimmed) so the
            // panel never changes shape.
            onCoupon: flow.cart.isNotEmpty ? _openCouponSheet : null,
            onHold: flow.cart.isNotEmpty ? _holdCart : null,
            onRemoveCoupon: () =>
                context.read<OrderFlowController>().removeCoupon(),
            onClear: flow.cart.isEmpty
                ? null
                : () {
                    context.read<OrderFlowController>().clearCart();
                    goHome(Navigator.of(context));
                  },
            // The order is created right here — no delivery step — and the
            // flow goes straight to payment.
            checkoutLabel: l10n.checkoutButton,
            onCheckout: _payInCart,
            initiallyExpanded: wide,
          );
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            child: wide
                ? Column(
                    children: [
                      shiftBanner,
                      offlineBanner,
                      errorBanner,
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Selling side: fixed search + collapsible products.
                            const Expanded(child: ProductCatalog()),
                            // Cart side: lines, then totals and Pay.
                            SizedBox(
                              width: 460,
                              child: Column(children: [customerBar, listArea, summary]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(children: [
                    shiftBanner,
                    offlineBanner,
                    errorBanner,
                    const ProductCatalog(fill: false, initiallyExpanded: false),
                    customerBar,
                    listArea,
                    summary,
                  ]),
          );
        },
      ),
    );
  }
}

/// The optional customer on the sale: tap to pick one, X to remove.
class _CustomerBar extends StatelessWidget {
  final PosUser? customer;
  final VoidCallback onPick;
  final VoidCallback onClear;
  const _CustomerBar(
      {required this.customer, required this.onPick, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final c = customer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPick,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(c == null ? Icons.person_add_alt_1_outlined : Icons.person,
                    color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: c == null
                      ? Text(l10n.customerAdd,
                          style: const TextStyle(fontWeight: FontWeight.w600))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.label,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            if (c.phone != null && c.phone!.isNotEmpty)
                              Text(c.phone!,
                                  style: TextStyle(
                                      fontSize: 12, color: scheme.outline)),
                          ],
                        ),
                ),
                if (c != null)
                  IconButton(
                    tooltip: l10n.customerRemove,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: onClear,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Summary card — collapsed shows only the grand total; subtotal/tax only
// show once expanded. Always rendered (even on an empty cart, as 0.00) so
// the layout never jumps between empty and non-empty states. ──────────────

class _CartSummaryCard extends StatefulWidget {
  final double subtotal;
  final double discount;
  final AppliedCoupon? coupon;
  final double tax;
  final double total;
  final String? currency;
  final AppLocalizations l10n;
  final bool canCheckout;
  final bool zeroDue;
  final VoidCallback? onCoupon;
  final VoidCallback? onHold;
  final VoidCallback onRemoveCoupon;
  final VoidCallback? onClear;
  final VoidCallback onCheckout;
  final String checkoutLabel;
  final bool initiallyExpanded;

  const _CartSummaryCard({
    required this.subtotal,
    required this.discount,
    required this.coupon,
    required this.tax,
    required this.total,
    required this.currency,
    required this.l10n,
    required this.canCheckout,
    required this.zeroDue,
    required this.onCoupon,
    required this.onHold,
    required this.onRemoveCoupon,
    required this.onClear,
    required this.onCheckout,
    required this.checkoutLabel,
    this.initiallyExpanded = false,
  });

  @override
  State<_CartSummaryCard> createState() => _CartSummaryCardState();
}

class _CartSummaryCardState extends State<_CartSummaryCard> {
  late bool _expanded = widget.initiallyExpanded;

  // Wide/landscape screens: the card stops growing past this and centers
  // instead, so the header and buttons don't stretch edge-to-edge forever.
  static const _maxWidth = 480.0;

  Widget _circleButton({
    required Color color,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onPressed == null ? color.withValues(alpha: 0.4) : color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(icon, color: Colors.white, size: 26),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = widget.l10n;
    final coupon = widget.coupon;
    // The coupon's share is already inside the total discount; show the
    // offers' part and the coupon's part as separate rows.
    final offersDiscount = coupon == null
        ? widget.discount
        : widget.discount - coupon.discountAmount;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Text(
                          l10n.cartTotal,
                          style: TextStyle(
                              color: scheme.outline,
                              fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Text(
                          _fmt(widget.total, widget.currency),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _expanded ? Icons.expand_less : Icons.expand_more,
                          color: scheme.outline,
                        ),
                      ],
                    ),
                  ),
                ),
                if (coupon != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                    child: Row(
                      children: [
                        Icon(Icons.local_offer_outlined,
                            size: 20, color: Colors.green.shade700),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${l10n.couponRowLabel} ${coupon.code}',
                            style: TextStyle(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '-${_fmt(coupon.discountAmount, widget.currency)}',
                            style: TextStyle(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.couponRemove,
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: widget.onRemoveCoupon,
                        ),
                      ],
                    ),
                  ),
                if (_expanded) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      children: [
                        if (offersDiscount > 0) ...[
                          _SummaryRow(
                            l10n.cartDiscount,
                            -offersDiscount,
                            currency: widget.currency,
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (coupon != null) ...[
                          _SummaryRow(
                            '${l10n.couponRowLabel} (${coupon.code})',
                            -coupon.discountAmount,
                            currency: widget.currency,
                          ),
                          const SizedBox(height: 4),
                        ],
                        // A company without VAT shows no subtotal/tax split:
                        // it would only repeat the total.
                        if (storeConfigService.vatEnabled) ...[
                          _SummaryRow(l10n.cartSubtotal, widget.subtotal,
                              currency: widget.currency),
                          const SizedBox(height: 4),
                          _SummaryRow(l10n.cartTax, widget.tax,
                              currency: widget.currency),
                        ],
                      ],
                    ),
                  ),
                ],
                if (widget.zeroDue)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Text(
                      l10n.cartZeroDueHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: scheme.error, fontWeight: FontWeight.w600),
                    ),
                  ),
                // Action row: round coupon button, wide pay button, round
                // clear button. The row follows the language direction, so
                // in Arabic the coupon button sits on the right and clear on
                // the left, and in English they swap.
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(
                    children: [
                      _circleButton(
                        color: Theme.of(context).colorScheme.primary,
                        icon: Icons.local_offer_outlined,
                        tooltip: l10n.couponButtonTooltip,
                        onPressed: widget.onCoupon,
                      ),
                      const SizedBox(width: 10),
                      _circleButton(
                        color: Theme.of(context).colorScheme.secondary,
                        icon: Icons.pause,
                        tooltip: l10n.holdTooltip,
                        onPressed: widget.onHold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              disabledBackgroundColor:
                                  Colors.green.shade700.withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed:
                                widget.canCheckout ? widget.onCheckout : null,
                            child: Text(
                              widget.checkoutLabel,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _circleButton(
                        color: Colors.red.shade700,
                        icon: Icons.remove_shopping_cart_outlined,
                        tooltip: l10n.clearCartTooltip,
                        onPressed: widget.onClear,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final double value;
  final String? currency;
  const _SummaryRow(this.label, this.value, {this.currency});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: Theme.of(context).colorScheme.outline)),
        Text(_fmt(value, currency),
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

String _fmt(double amount, String? currency) => formatMoney(amount, currency);

/// A coupon QR normally carries `coupon=CODE`; anything else scanned from the
/// coupon scanner is taken whole as the code.
String _couponFromScan(String raw) {
  final t = raw.trim();
  final m = RegExp(r'(?:^|[?&;\s])coupon=([^&;\s]+)', caseSensitive: false)
      .firstMatch(t);
  if (m != null) {
    final v = Uri.decodeComponent(m.group(1)!).trim();
    if (v.isNotEmpty) return v;
  }
  return t;
}
