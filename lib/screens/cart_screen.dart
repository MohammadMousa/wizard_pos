import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../utils/terminal_identity.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/cart_item.dart';
import '../models/pos_user.dart';
import '../models/quote.dart';
import '../router/app_router.dart';
import 'camera_scan_screen.dart';
import '../data/offline_catalog.dart';
import '../state/subscription_service.dart';
import '../widgets/subscription_banner.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../state/auth_service.dart';
import '../state/permission_service.dart';
import '../state/shift_service.dart';
import '../state/locale_service.dart';
import '../state/order_flow_controller.dart';
import '../state/store_config_service.dart';
import '../state/theme_service.dart';
import '../theme/brand.dart';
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
import '../widgets/dashed.dart';
import '../widgets/discount_dialog.dart';
import '../utils/quantity.dart';
import '../widgets/pos_top_bar.dart';
import '../widgets/stock_alerts_dialog.dart';
import '../models/stock_alerts.dart';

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
  Timer? _subscriptionTimer;
  late final OrderFlowController _flow;
  final FocusNode _searchFocus = FocusNode();
  StockAlerts? _stockAlerts;

  @override
  void initState() {
    super.initState();
    _flow = context.read<OrderFlowController>();
    _flow.addListener(_onFlowChanged);
    HardwareKeyboard.instance.addHandler(_onKey);
    subscriptionService.addListener(_onSubscriptionChanged);
    // A till stays signed in for days: ask again now and then.
    _subscriptionTimer = Timer.periodic(
        const Duration(minutes: 5), (_) => _refreshSubscription());
    // Is a shift open on this terminal? (Only asked of cashiers who may work
    // the drawer.) Quietly ignored if the server cannot be reached.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) shiftService.refresh(context.read<ApiClient>());
      _loadStockAlerts();
      offlineCatalog.syncNow();
      _refreshSubscription();
    });
  }

  void _onSubscriptionChanged() {
    if (mounted) setState(() {});
  }

  void _refreshSubscription() {
    if (!mounted) return;
    context.read<ApiClient>().refreshSubscription(authService.token);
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(touched));
  }

  /// Blank space under the last line, so the list can stop on a line edge.
  double _tailPad = 0;
  int _tailPadFor = -1; // cart length the space was worked out for

  /// Scrolls just enough to show the touched line whole, then on to the
  /// next line edge so the top line is never cut off.
  void _reveal(int productId) {
    if (!mounted || !_scrollController.hasClients) return;
    final ro = _itemKeys[productId]?.currentContext?.findRenderObject();
    if (ro == null || !ro.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(ro);
    if (viewport == null) return;
    final pos = _scrollController.position;
    final top = viewport.getOffsetToReveal(ro, 0).offset;
    final bottomFits = viewport.getOffsetToReveal(ro, 1).offset;
    double target;
    if (top < pos.pixels - 0.5) {
      target = top;
    } else if (bottomFits > pos.pixels + 0.5) {
      // The first line that starts at or below the needed offset (but not
      // below the touched line itself) goes to the top.
      double? edge;
      for (final key in _itemKeys.values) {
        final r = key.currentContext?.findRenderObject();
        if (r == null || !r.attached) continue;
        final t = viewport.getOffsetToReveal(r, 0).offset;
        if (t >= bottomFits - 0.5 && t <= top + 0.5 && (edge == null || t < edge)) {
          edge = t;
        }
      }
      target = edge ?? bottomFits;
    } else {
      return; // already whole on screen
    }
    final over = target - pos.maxScrollExtent;
    if (over > 0.5) {
      // Past the end: add that much space under the last line first.
      final len = _flow.cart.length;
      setState(() {
        _tailPad = (_tailPadFor == len ? _tailPad : 0) + over;
        _tailPadFor = len;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.animateTo(
              target.clamp(0.0, _scrollController.position.maxScrollExtent),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut);
        }
      });
      return;
    }
    _scrollController.animateTo(target.clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  GlobalKey _keyFor(int productId) =>
      _itemKeys.putIfAbsent(productId, GlobalKey.new);

  @override
  void dispose() {
    _flow.removeListener(_onFlowChanged);
    _scrollController.dispose();
    _flashTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    subscriptionService.removeListener(_onSubscriptionChanged);
    _subscriptionTimer?.cancel();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Keyboard tills: F2 charge, F3 discount, F4 hold, F6 coupon, F8 clear,
  /// "/" search.
  /// Only while the sale screen itself is on top (no dialog over it).
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    final key = event.logicalKey;
    final hasItems = _flow.cart.isNotEmpty;
    if (key == LogicalKeyboardKey.f2) {
      if (_canCheckout(_flow)) _payInCart();
    } else if (key == LogicalKeyboardKey.f3) {
      if (hasItems && _mayDiscount) _openDiscount();
    } else if (key == LogicalKeyboardKey.f6) {
      if (hasItems) _openCouponSheet();
    } else if (key == LogicalKeyboardKey.f4) {
      if (hasItems) _holdCart();
    } else if (key == LogicalKeyboardKey.f8) {
      if (hasItems) _clearCart();
    } else if (event.character == '/') {
      final typing =
          FocusManager.instance.primaryFocus?.context?.widget is EditableText;
      if (typing) return false;
      _searchFocus.requestFocus();
    } else {
      return false;
    }
    return true;
  }

  bool _canCheckout(OrderFlowController flow) {
    if (subscriptionService.suspended) return false;
    final quote = flow.quote;
    return flow.cart.isNotEmpty &&
        !flow.busy &&
        !_creatingOrder &&
        !(quote != null && quote.total <= 0);
  }

  void _clearCart() {
    _flow.clearCart();
    goHome(Navigator.of(context));
  }

  /// "Counter 2 · Al Malqa – Riyadh": the terminal's name (or "Terminal N")
  /// and the branch's display name, from what activation or sign-in saved.
  String? _terminalLabel(AppLocalizations l10n) {
    final config = context.read<StoreConfigService>();
    final lang = Localizations.localeOf(context).languageCode;
    String terminal = '', branch = '';
    try {
      terminal = terminalLabel(l10n);
      branch = branchLabel(lang, fallbackDisplay: config.storeDisplayName);
    } catch (_) {
      // storage not ready (tests)
    }
    if (branch.isEmpty) {
      branch = localeName(config.storeDisplayName, lang);
      if (branch.isEmpty) branch = config.storeName ?? '';
    }
    final parts = [terminal, branch].where((s) => s.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(' · ');
  }

  PreferredSizeWidget _topBar(AppLocalizations l10n) {
    void open(String route) => Navigator.of(context).pushNamed(route);
    return PreferredSize(
      preferredSize: const Size.fromHeight(56),
      child: ListenableBuilder(
        listenable:
            Listenable.merge([heldSalesService, shiftService, offlineCatalog]),
        builder: (context, _) => PosTopBar(
          terminalLabel: _terminalLabel(l10n),
          online: !offlineCatalog.offline,
          cashierName: authService
              .displayNameIn(Localizations.localeOf(context).languageCode),
          shiftLabel: shiftService.allowed && shiftService.loaded
              ? (shiftService.isOpen ? l10n.topShiftOpen : l10n.topShiftClosed)
              : null,
          tabs: [
            TopTab(l10n.topHeld, _showHeld, badge: heldSalesService.count),
            if (_stockAlerts != null)
              TopTab(l10n.topStock, () async {
                await showStockAlertsDialog(context);
                _loadStockAlerts();
              }, badge: _stockAlerts!.total),
            if (permissionService.can('CREATE_RETURNS'))
              TopTab(l10n.topReturns, () => open(Routes.returns)),
            if (permissionService.can('PROCESS_ORDERS'))
              TopTab(l10n.topTodayOrders, () => open(Routes.todayOrders)),
            if (shiftService.allowed)
              TopTab(l10n.topShift, () => open(Routes.shift)),
          ],
          tools: [
            TopTool(Icons.contrast, l10n.topTheme, themeService.toggle),
            TopTool(Icons.language_outlined, l10n.settingsLanguage, () {
              localeService.setLocale(
                  localeService.locale.languageCode == 'en'
                      ? const Locale('ar')
                      : const Locale('en'));
            }),
            TopTool(Icons.keyboard_outlined, l10n.saleEnterBarcode,
                _enterBarcode),
            TopTool(Icons.search, l10n.searchTitle, () => open(Routes.search)),
            if (permissionService.canOpenDevTools)
              TopTool(Icons.settings_outlined, 'Settings',
                  () => open(Routes.settings)),
          ],
          onSignOut: _signOut,
          onCashierTap:
              shiftService.allowed ? () => open(Routes.shift) : null,
        ),
      ),
    );
  }

  bool _creatingOrder = false;

  /// The cart as it was when the sale went to payment. Checkout empties the
  /// live cart, so while the Payment dialog is open the screen shows this
  /// copy instead: the sale should not look lost behind the dialog.
  List<CartItem>? _payingCart;
  Quote? _payingQuote;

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

  /// The button is shown only to a cashier the company lets give discounts.
  /// The server checks again.
  bool get _mayDiscount =>
      permissionService.can('APPLY_DISCOUNT') &&
      storeConfigService.maxDiscountPercent > 0;

  String _discountMessage(String code) {
    final l = AppLocalizations.of(context)!;
    switch (code) {
      case 'DISCOUNT_NOT_ALLOWED':
        return l.discountErrNotAllowed;
      case 'DISCOUNT_ABOVE_LIMIT':
        return l.discountErrAboveLimit;
      case 'ORDER_TOTAL_NOT_POSITIVE':
        return l.discountErrTotal;
      default:
        return l.discountErrGeneric;
    }
  }

  Future<void> _openDiscount() async {
    final flow = context.read<OrderFlowController>();
    final choice = await showDiscountDialog(context,
        max: storeConfigService.maxDiscountPercent,
        current: flow.discountPercent);
    if (choice == null || !mounted) return;
    final rejected = await flow.setDiscount(choice.percent);
    if (rejected != null && mounted) _snack(_discountMessage(rejected));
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
      discountPercent: flow.discountPercent,
      customer: flow.customer,
      total: flow.quote?.total ?? 0,
      currency: context.read<StoreConfigService>().storeCurrency,
    );
    flow.clearCart();
  }

  /// The list of held carts: resume one or delete it.
  /// The stock badge: only for staff who may see inventory; quietly nothing
  /// when the server cannot be reached.
  Future<void> _loadStockAlerts() async {
    if (!(permissionService.can('VIEW_INVENTORY') ||
        permissionService.can('VIEW_INVENTORY_REPORTS'))) {
      return;
    }
    try {
      final a = await context.read<ApiClient>().getStockAlerts(
          token: authService.isLoggedIn ? authService.token : null);
      if (mounted) setState(() => _stockAlerts = a);
    } catch (_) {}
  }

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
                                        coupon: h.coupon,
                                        discount: h.discountPercent,
                                        customer: h.customer);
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
    final shownCart = List<CartItem>.of(flow.cart);
    final shownQuote = flow.quote;
    try {
      final order = await flow.checkout();
      if (!mounted) return;
      setState(() {
        _payingCart = shownCart;
        _payingQuote = shownQuote;
      });
      // The money is taken in a pop-up right over the cart.
      try {
        await showPaymentDialog(context, order: order);
      } finally {
        if (mounted) {
          setState(() {
            _payingCart = null;
            _payingQuote = null;
          });
        }
      }
    } on DiscountRejectedException catch (e) {
      await flow.setDiscount(null);
      _snack(_discountMessage(e.code));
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
    final paying = _payingCart != null;
    final cart = _payingCart ?? flow.cart;
    final quote = paying ? _payingQuote : flow.quote;
    final l10n = AppLocalizations.of(context)!;
    final currency = context.watch<StoreConfigService>().storeCurrency ??
        flow.order?.currency;

    final colors = PosColors.of(context);

    return Scaffold(
      appBar: _topBar(l10n),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // A laptop or all-in-one terminal: items on the left, totals and
          // the Pay button always visible on the right.
          final wide = constraints.maxWidth >= 900;
          final Widget shiftBanner = (shiftService.allowed &&
                  shiftService.loaded &&
                  !shiftService.isOpen)
              ? Material(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.info_outline,
                        color: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer),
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
              final tone = offlineCatalog.offline ? colors.bad : colors.ink;
              return Material(
                color: offlineCatalog.offline
                    ? colors.badBg
                    : Theme.of(context).colorScheme.primaryContainer,
                child: ListTile(
                  dense: true,
                  leading: Icon(
                      offlineCatalog.offline
                          ? Icons.cloud_off_outlined
                          : Icons.cloud_upload_outlined,
                      color: tone),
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
          // The subscription banner already says a sale was refused for that.
          final Widget errorBanner = flow.lastError != null &&
                  flow.lastError != l10n.subSuspended
              ? Container(
                  width: double.infinity,
                  color: colors.badBg,
                  padding: const EdgeInsets.all(12),
                  child: Text(flow.lastError!,
                      style: TextStyle(color: colors.bad)),
                )
              : const SizedBox.shrink();
          final Widget cartHead = _CartHead(
            customer: flow.customer,
            onPick: _pickCustomer,
            onClear: () => flow.setCustomer(null),
          );
          final Widget listArea = Expanded(
            child: cart.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.cartEmptyTitle,
                              style: Brand.display(context, size: 17)),
                          const SizedBox(height: 4),
                          Text(l10n.cartEmptySubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colors.ink2)),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(12, 4, 12,
                        4 + (_tailPadFor == cart.length ? _tailPad : 0)),
                    separatorBuilder: (_, __) => const Divider(),
                    itemCount: cart.length,
                    itemBuilder: (context, i) {
                      final item = cart[i];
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
                              ? colors.saffron.withValues(alpha: 0.24)
                              : colors.saffron.withValues(alpha: 0),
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
                          onUnitChanged: (u) =>
                              controller.setLineUnit(item.productId, u),
                        ),
                      );
                    },
                  ),
          );
          final Widget summary = _CartTotals(
            subtotal: quote?.subtotal ?? 0.0,
            tax: quote?.tax ?? 0.0,
            total: quote?.total ?? 0.0,
            discount: quote?.discountAmount ?? 0.0,
            coupon: quote?.coupon,
            manual: quote?.manualDiscount,
            discountActive: flow.discountPercent != null,
            onDiscount: !_mayDiscount
                ? null
                : (cart.isNotEmpty ? _openDiscount : () {}),
            discountEnabled: cart.isNotEmpty,
            onRemoveDiscount: () =>
                context.read<OrderFlowController>().setDiscount(null),
            currency: currency,
            // A cart the offers bring down to nothing due is not an order.
            zeroDue: quote != null && cart.isNotEmpty && quote.total <= 0,
            canCheckout: paying || _canCheckout(flow),
            // All the actions stay on screen with an empty cart (dimmed) so
            // the panel never changes shape. Key hints only on wide tills.
            showKeys: wide,
            onCoupon: cart.isNotEmpty ? _openCouponSheet : null,
            onHold: cart.isNotEmpty ? _holdCart : null,
            onRemoveCoupon: () =>
                context.read<OrderFlowController>().removeCoupon(),
            onClear: cart.isEmpty ? null : _clearCart,
            // The order is created right here — no delivery step — and the
            // flow goes straight to payment.
            onCheckout: _payInCart,
          );
          final Widget receipt = Material(
            color: colors.sheet,
            clipBehavior: Clip.antiAlias,
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(26),
              topEnd: Radius.circular(12),
              bottomStart: Radius.circular(12),
              bottomEnd: Radius.circular(12),
            ),
            child: Column(children: [cartHead, listArea, summary]),
          );
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            child: Column(
              children: [
                SubscriptionBanner(onCheckAgain: _refreshSubscription),
                shiftBanner,
                offlineBanner,
                errorBanner,
                if (wide)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                              child:
                                  ProductCatalog(searchFocus: _searchFocus)),
                          const SizedBox(width: 14),
                          // The sale: lines, then totals and Charge.
                          SizedBox(
                              width: constraints.maxWidth >= 1180 ? 396 : 350,
                              child: receipt),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                    child: ProductCatalog(
                        searchFocus: _searchFocus,
                        fill: false,
                        initiallyExpanded: false),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                      child: receipt,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The top of the receipt: its title, and the optional customer on the sale
/// (tap to pick one, X to remove).
class _CartHead extends StatelessWidget {
  final PosUser? customer;
  final VoidCallback onPick;
  final VoidCallback onClear;
  const _CartHead(
      {required this.customer, required this.onPick, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = PosColors.of(context);
    final c = customer;
    final button = Material(
      color: c == null ? Colors.transparent : colors.sheet2,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPick,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (c == null)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Text(l10n.customerAdd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.ink2)),
                    ),
                  )
                else ...[
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(c.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        if (c.phone != null && c.phone!.isNotEmpty)
                          Text(c.phone!,
                              style: TextStyle(
                                  fontSize: 11, color: colors.ink3)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.customerRemove,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: onClear,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: Row(
        children: [
          Expanded(
            child:
                Text(l10n.cartTitle, style: Brand.display(context, size: 20)),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: c == null
                ? DashedBorder(color: colors.ink3, child: button)
                : button,
          ),
        ],
      ),
    );
  }
}

/// The bottom of the receipt: the totals, the labelled actions and the one
/// main button, Charge.
class _CartTotals extends StatelessWidget {
  final double subtotal;
  final double discount;
  final AppliedCoupon? coupon;
  final ManualDiscount? manual;

  /// null: this cashier may not give discounts, so there is no button.
  final VoidCallback? onDiscount;
  final bool discountEnabled;
  final bool discountActive;
  final VoidCallback onRemoveDiscount;
  final double tax;
  final double total;
  final String? currency;
  final bool canCheckout;
  final bool zeroDue;
  final bool showKeys;
  final VoidCallback? onCoupon;
  final VoidCallback? onHold;
  final VoidCallback onRemoveCoupon;
  final VoidCallback? onClear;
  final VoidCallback onCheckout;

  const _CartTotals({
    required this.subtotal,
    required this.discount,
    required this.coupon,
    required this.manual,
    required this.onDiscount,
    required this.discountEnabled,
    required this.discountActive,
    required this.onRemoveDiscount,
    required this.tax,
    required this.total,
    required this.currency,
    required this.canCheckout,
    required this.zeroDue,
    required this.showKeys,
    required this.onCoupon,
    required this.onHold,
    required this.onRemoveCoupon,
    required this.onClear,
    required this.onCheckout,
  });

  Widget _action(BuildContext context, String label, String shortcut,
      VoidCallback? onTap,
      {bool danger = false, bool active = false}) {
    final c = PosColors.of(context);
    return Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: danger ? c.bad : c.ink,
          backgroundColor: active ? c.saffron.withValues(alpha: 0.22) : null,
          side: BorderSide(color: active ? c.saffron : c.rule),
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
        onPressed: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            if (showKeys)
              Text(shortcut,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = PosColors.of(context);
    final coupon = this.coupon;
    final manual = this.manual;
    // The coupon's and the cashier's shares are already inside the total
    // discount; show the offers' part and theirs as separate rows.
    final offersDiscount = discount -
        (coupon?.discountAmount ?? 0) -
        (manual?.amount ?? 0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DashedRule(color: c.rule),
          const SizedBox(height: 8),
          if (offersDiscount > 0.004)
            _SummaryRow(l10n.cartDiscount, -offersDiscount,
                currency: currency),
          if (coupon != null)
            _RemovableDiscountRow(
              label: '${l10n.couponRowLabel} ${coupon.code}',
              amount: coupon.discountAmount,
              currency: currency,
              tooltip: l10n.couponRemove,
              onRemove: onRemoveCoupon,
            ),
          if (manual != null)
            _RemovableDiscountRow(
              label: l10n.discountRow(formatQuantity(manual.percent)),
              amount: manual.amount,
              currency: currency,
              tooltip: l10n.discountRemove,
              onRemove: onRemoveDiscount,
            ),
          // The discounts come first: the subtotal already has them taken
          // off. A company without VAT shows no subtotal/tax split, which
          // would only repeat the total.
          if (storeConfigService.vatEnabled) ...[
            _SummaryRow(l10n.cartSubtotal, subtotal, currency: currency),
            _SummaryRow(l10n.cartTax, tax, currency: currency),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(l10n.cartTotal,
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: c.ink)),
                const SizedBox(width: 12),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(_fmt(total, currency),
                        style: Brand.display(context, size: 30, height: 1.1)),
                  ),
                ),
              ],
            ),
          ),
          if (zeroDue)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l10n.cartZeroDueHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.bad, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (onDiscount != null) ...[
                _action(context, l10n.cartDiscount, 'F3',
                    discountEnabled ? onDiscount : null,
                    active: discountActive),
                const SizedBox(width: 8),
              ],
              _action(context, l10n.saleCoupon, 'F6', onCoupon,
                  active: coupon != null),
              const SizedBox(width: 8),
              _action(context, l10n.saleHold, 'F4', onHold),
              const SizedBox(width: 8),
              _action(context, l10n.saleClear, 'F8', onClear, danger: true),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.plum,
              foregroundColor: c.onPlum,
              disabledBackgroundColor: c.plum.withValues(alpha: 0.4),
              disabledForegroundColor: c.onPlum,
              minimumSize: const Size.fromHeight(60),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: canCheckout ? onCheckout : null,
            child: Row(
              children: [
                Text(l10n.saleCharge,
                    style: Brand.display(context, size: 18, color: c.onPlum)),
                if (showKeys) ...[
                  const SizedBox(width: 8),
                  Text('F2',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 11,
                          color: c.onPlum.withValues(alpha: 0.75))),
                ],
                const SizedBox(width: 12),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(_fmt(total, currency),
                        style:
                            Brand.display(context, size: 21, color: c.onPlum)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A discount the cashier can take off again.
class _RemovableDiscountRow extends StatelessWidget {
  final String label;
  final double amount;
  final String? currency;
  final String tooltip;
  final VoidCallback onRemove;
  const _RemovableDiscountRow(
      {required this.label,
      required this.amount,
      required this.currency,
      required this.tooltip,
      required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: TextStyle(color: c.good, fontWeight: FontWeight.w600)),
        ),
        Text(_fmt(-amount, currency),
            textDirection: TextDirection.ltr,
            style: TextStyle(color: c.good, fontWeight: FontWeight.w700)),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: tooltip,
          icon: const Icon(Icons.close, size: 18),
          onPressed: onRemove,
        ),
      ],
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
    final c = PosColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: c.ink2)),
          Text(_fmt(value, currency),
              style: Brand.display(context,
                  size: 14, weight: FontWeight.w600, color: c.ink2)),
        ],
      ),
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
