import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/pay_result.dart';
import '../models/quote.dart';
import '../models/pos_user.dart';
import '../models/product.dart';
import '../models/product_unit.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/scan_sound_service.dart';
import '../utils/quantity.dart';
import 'auth_service.dart';
import 'store_config_service.dart';

const _uuid = Uuid();

/// Asked when a product sold by weight is added: how much does it weigh?
/// Returns the weight in kg, or null if the cashier cancelled.
typedef WeightPrompt = Future<double?> Function(Product product);

/// Single source of truth for "where the customer is in the order", from
/// first scan through paid receipt. Mirrors FRONTEND_CONTEXT.md's flow
/// exactly: cart lives here client-side until checkout; orderId is minted
/// here (not by the backend); reset() is what both "New Order" and the
/// simulator's Home button call.
class OrderFlowController extends ChangeNotifier {
  final ApiClient _api;
  OrderFlowController(this._api);

  final List<CartItem> cart = [];
  Quote? quote;

  /// Set to the product ID every time a cart item is added or incremented.
  /// Cart screen watches this to scroll to and highlight the affected row.
  /// Reset to null after one frame so re-scans of the same item re-trigger.
  int? lastTouchedProductId;
  String? orderId;
  WahaOrder? order;
  PayResult? lastPayResult;

  /// What was in the cart when the order was created, so a cashier who goes
  /// back from the payment screen gets the same items (and coupon) back.
  List<CartItem> _checkedOutItems = const [];
  String? _checkedOutCoupon;
  double? _checkedOutDiscount;

  bool busy = false;
  String? lastError;

  /// The coupon code the customer typed, sent with every quote and with the
  /// order. Cleared the moment the server refuses it (the server never drops
  /// a coupon silently), and with the cart.
  String? couponCode;

  /// The cashier's discount on the whole sale, in percent; null = none.
  double? discountPercent;

  /// DISCOUNT_* code of the last refusal, consumed like the coupon's.
  String? _discountRejectedCode;

  /// COUPON_* code of the last refusal, so the cart can tell the customer
  /// why the coupon went away. Consumed by the cart screen.
  String? couponRejectedCode;

  /// Effective storeId to send explicitly on quote/checkout, or null to
  /// let the backend resolve it from the session instead. Logged in with
  /// a store selected means omit it — session wins. Not logged in
  /// (anonymous Normal-mode browsing before checkout gates it, or a
  /// transient failure state) sends the device-configured
  /// StoreConfigService value explicitly. Scan/sync are NOT included in
  /// this — those always require storeId explicitly, no session
  /// fallback, per the backend doc.
  // null → let backend resolve from session (logged in + store selected)
  // storeConfigService.storeId → explicit (guest/anonymous, or no session store)
  // Both null → backend returns 400; that surfaces honestly as an error.
  int? get _sessionAwareStoreId =>
      (authService.isLoggedIn && authService.hasSelectedStore)
          ? null
          : storeConfigService.storeId; // null if no store configured yet

  /// The optional customer on this sale (an ordinary user of the company).
  /// Null for a walk-in sale; the server then records no customer.
  PosUser? customer;

  Future<void> setCustomer(PosUser? value) async {
    customer = value;
    notifyListeners();
    if (cart.isNotEmpty) await _refreshQuote();
  }

  String? get _authToken => authService.isLoggedIn ? authService.token : null;

  // ---- Scan ----------------------------------------------------------

  /// Returns the product on success. Throws ProductNotFoundException (404)
  /// or ProductNotSellableException (409) — the scan screen renders these
  /// as distinct states, not a generic toast, per FRONTEND_CONTEXT.md.
  ///
  /// Deliberately does NOT wait on the quote refresh before returning —
  /// that was the cause of the delayed "added to cart" toast (it was
  /// waiting on two sequential network calls, not one). The add itself is
  /// reflected immediately via notifyListeners(); price/quote catches up
  /// in the background and lands whenever it lands.
  Future<Product?> scanBarcode(String barcode, {WeightPrompt? askWeight}) async {
    final storeId = storeConfigService.storeId;
    if (storeId == null) throw StateError('No store configured');
    final Product product;
    _setBusy(true);
    try {
      product = await _api.getProductByBarcode(barcode, storeId, token: _authToken);
    } on ProductNotFoundException {
      // Same chokepoint reasoning as the success sound in _addOrIncrement:
      // every caller (real scanner, camera scan) goes through scanBarcode,
      // so the failure sound belongs here, not per-caller.
      ScanSoundService.playFailure();
      rethrow;
    } on ProductNotSellableException {
      ScanSoundService.playFailure();
      rethrow;
    } finally {
      _setBusy(false);
    }
    // Weighed goods need the cashier's weight first (not busy while asking).
    final qty = await _quantityFor(product, askWeight);
    if (qty == null) return null; // cancelled
    _addOrIncrement(product, qty, product.scannedUnit);
    notifyListeners();
    unawaited(_refreshQuote());
    return product;
  }

  /// 1 for pieces; for weighed goods whatever the cashier says (null =
  /// cancelled). With no prompt available, 1 kg.
  Future<double?> _quantityFor(Product product, WeightPrompt? ask) async {
    if (!product.soldByWeight) return 1;
    if (ask == null) return 1;
    final q = await ask(product);
    return q == null ? null : roundQuantity(q);
  }

  /// Single chokepoint for every "item entered the cart" path — scan,
  /// manual add from Browse/Search/Product Detail, and the simulator's
  /// fake scan. The success sound fires here, not per-caller, so it never
  /// has to be re-wired when a new add-to-cart entry point shows up.
  void _addOrIncrement(Product product, [double qty = 1, ProductUnit? unit]) {
    final existing = cart.where((c) => c.productId == product.id);
    if (existing.isNotEmpty) {
      // More of the same: another piece, or more weight on the same line.
      existing.first.addQuantity(qty, unit);
      if (existing.first.units.isEmpty && product.units.isNotEmpty) {
        existing.first.units = product.units;
      }
    } else {
      cart.add(CartItem(
          productId: product.id,
          name: product.name,
          quantity: qty,
          imageResourceId: product.imageResourceId,
          soldByWeight: product.soldByWeight,
          unit: unit,
          units: product.units));
      // A product from a list has no units yet: fetch them for the line.
      if (product.units.isEmpty && !product.soldByWeight) {
        unawaited(_loadUnits(product.id));
      }
    }
    ScanSoundService.playSuccess();
    lastTouchedProductId = product.id;
  }

  Future<void> _loadUnits(int productId) async {
    try {
      final p = await _api.getProductDetail(productId, token: _authToken);
      final line = cart.where((c) => c.productId == productId);
      if (p.units.isNotEmpty && line.isNotEmpty) {
        line.first.units = p.units;
        notifyListeners();
      }
    } catch (_) {
      // The line simply stays in base pieces.
    }
  }

  /// Counts a cart line in [unit] (null = base pieces) and prices it again.
  Future<void> setLineUnit(int productId, ProductUnit? unit) async {
    final line = cart.where((c) => c.productId == productId);
    if (line.isEmpty) return;
    line.first.switchUnit(unit);
    notifyListeners();
    await _refreshQuote();
  }

  /// Adds a product straight to the cart — used by Browse/Product Detail,
  /// which already has the full Product object from the catalog fetch and
  /// doesn't need scanBarcode's redundant network round-trip. Same
  /// immediate-add-then-background-quote shape as scanBarcode, for the
  /// same reason (don't block the "added" feedback on a second call).
  Future<void> addProduct(Product product, {WeightPrompt? askWeight}) async {
    final qty = await _quantityFor(product, askWeight);
    if (qty == null) return; // the cashier cancelled the weight
    _addOrIncrement(product, qty);
    notifyListeners();
    unawaited(_refreshQuote());
  }

  // ---- Cart ------------------------------------------------------------

  Future<void> updateQuantity(int productId, double quantity) async {
    quantity = roundQuantity(quantity);
    if (quantity <= 0) {
      cart.removeWhere((c) => c.productId == productId);
    } else {
      final item = cart.firstWhere((c) => c.productId == productId);
      if (quantity > item.quantity) ScanSoundService.playSuccess();
      item.quantity = quantity;
    }
    await _refreshQuote();
  }

  /// Tries a code: sets it and re-quotes. Returns null when accepted, or the
  /// COUPON_* code that refused it (the code is then cleared again).
  Future<String?> applyCoupon(String code) async {
    couponCode = code.trim();
    couponRejectedCode = null;
    await _refreshQuote();
    final rejected = couponRejectedCode;
    couponRejectedCode = null;
    return rejected;
  }

  Future<void> removeCoupon() async {
    couponCode = null;
    couponRejectedCode = null;
    await _refreshQuote();
  }

  /// Sets (or with null removes) the cashier discount and prices the cart
  /// again. Returns null when accepted, or the code that refused it.
  Future<String?> setDiscount(double? percent) async {
    discountPercent = percent;
    _discountRejectedCode = null;
    await _refreshQuote();
    final rejected = _discountRejectedCode;
    _discountRejectedCode = null;
    return rejected;
  }

  Future<void> removeItem(int productId) async {
    cart.removeWhere((c) => c.productId == productId);
    await _refreshQuote();
  }

  /// Re-quotes against current cart. On a 409 (an item went unsellable
  /// between scan and now), the item is left in the cart and the error is
  /// surfaced — the cart screen decides how to prompt removal, this
  /// controller doesn't silently drop it. That's a UX call worth
  /// confirming with product, not something to bury in state logic.
  Future<void> _refreshQuote() async {
    if (cart.isEmpty) {
      quote = null;
      couponCode = null;
      discountPercent = null;
      notifyListeners();
      return;
    }
    _setBusy(true);
    try {
      quote = await _quoteDropping();
      lastError = null;
    } on ApiException catch (e) {
      lastError = e.message;
    } catch (e) {
      // Broad on purpose: this can now run un-awaited (see scanBarcode),
      // so there's no caller left to catch a NetworkException or anything
      // else — surface it via lastError instead of letting it become an
      // unhandled Future error.
      lastError = 'Could not refresh price';
    } finally {
      _setBusy(false);
    }
  }

  /// Prices the cart. A coupon or discount the server no longer takes for
  /// this cart is dropped (and remembered, so the cashier is told why) and
  /// the cart is priced again, so a stale total is never on screen.
  Future<Quote> _quoteDropping() async {
    while (true) {
      try {
        return await _api.quote(cart,
            storeId: _sessionAwareStoreId,
            token: _authToken,
            couponCode: couponCode,
            discountPercent: discountPercent,
            username: customer?.username);
      } on DiscountRejectedException catch (e) {
        if (discountPercent == null) rethrow;
        discountPercent = null;
        _discountRejectedCode = e.code;
      } on CouponRejectedException catch (e) {
        if (couponCode != null) {
          couponCode = null;
          couponRejectedCode = e.code;
        } else if (discountPercent != null) {
          // E.g. the discount leaves nothing to pay.
          discountPercent = null;
          _discountRejectedCode = e.code;
        } else {
          rethrow;
        }
      }
    }
  }

  // ---- Checkout ----------------------------------------------------

  /// Mints a UUID v7 the first time this is called for the current cart —
  /// v7, not v4: FRONTEND_CONTEXT.md is explicit orders.id is the DB's
  /// actual clustering key now, and v4's randomness fragments that index,
  /// while v7's embedded timestamp keeps inserts roughly time-ordered.
  /// NOTE: verify `.v7()` against the actually-installed `uuid` package
  /// version once `pub get` runs — the backend doc itself flags this API
  /// as one that "shifts" between package versions, and this couldn't be
  /// compiled/verified in this sandbox (no Flutter SDK — see SETUP.md).
  /// Reuses the same id on retry so a flaky-network retry is a safe no-op
  /// on the backend, per FRONTEND_CONTEXT.md's idempotent-create guarantee.
  ///
  /// Clears the cart on success — the invoice/order now holds the item
  /// list, the cart's job is done. Left untouched on failure so a 409
  /// (item went unsellable between quote and checkout) can be resolved
  /// and retried with the same items.
  Future<WahaOrder> checkout() async {
    // Reset if there's ANY existing order — idempotent retry only applies
    // when createOrder itself failed (threw) and order is still null.
    // An existing CREATED/PAID/FAILED order means this is a new checkout
    // and must get a fresh UUID, not reuse the old one.
    if (order != null) {
      orderId = null;
      order = null;
    }
    orderId ??= _uuid.v7();
    _setBusy(true);
    try {
      order = await _api.createOrder(
        orderId!,
        cart,
        storeId: _sessionAwareStoreId,
        username: customer?.username,
        token: _authToken,
        couponCode: couponCode,
        discountPercent: discountPercent,
      );
      _checkedOutItems = [for (final c in cart) c.copy()];
      _checkedOutCoupon = couponCode;
      _checkedOutDiscount = discountPercent;
      cart.clear();
      quote = null;
      couponCode = null;
      discountPercent = null;
      lastError = null;
      return order!;
    } on ApiException catch (e) {
      lastError = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  // ---- Pay ------------------------------------------------------------

  /// A decline (paid:false) is a normal return value, not a thrown error —
  /// callers check `.paid`, they don't wrap this in try/catch for that case.
  Future<PayResult> pay({String? simulateOutcome}) async {
    if (orderId == null) {
      throw StateError('pay() called before checkout()');
    }
    _setBusy(true);
    try {
      lastPayResult = await _api.pay(orderId!,
          simulateOutcome: simulateOutcome, token: _authToken);
      order = lastPayResult!.order;
      lastError = null;
      return lastPayResult!;
    } on ApiException catch (e) {
      lastError = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  /// Takes a cash payment: [tendered] is what the customer handed over (the
  /// server refuses less than the total and works out the change).
  /// Takes cash for the order. [amount] is one part of a split payment; left
  /// out, the cash covers everything still unpaid.
  Future<PayResult> payCash(double tendered, {double? amount}) async {
    if (orderId == null) {
      throw StateError('payCash() called before checkout()');
    }
    _setBusy(true);
    try {
      lastPayResult = await _api.pay(orderId!,
          method: 'cash',
          tendered: tendered,
          amount: amount,
          token: _authToken);
      order = lastPayResult!.order;
      lastError = null;
      return lastPayResult!;
    } on ApiException catch (e) {
      lastError = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  /// Puts [amount] (null = everything left) on a customer's account.
  Future<PayResult> payCredit(int customerId, {double? amount}) async {
    if (orderId == null) {
      throw StateError('payCredit() called before checkout()');
    }
    _setBusy(true);
    try {
      lastPayResult = await _api.pay(orderId!,
          method: 'credit',
          customerId: customerId,
          amount: amount,
          token: _authToken);
      order = lastPayResult!.order;
      lastError = null;
      return lastPayResult!;
    } on ApiException catch (e) {
      lastError = e.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<WahaOrder> refreshOrder() async {
    if (orderId == null) {
      throw StateError('refreshOrder() called before checkout()');
    }
    order = await _api.getOrder(orderId!,
        token: authService.isLoggedIn ? authService.token : null);
    notifyListeners();
    return order!;
  }

  /// Pushes an order this controller didn't fetch itself into `order` —
  /// for payment paths (terminal) that resolve the paid order through their
  /// own dialog rather than via pay()/refreshOrder(). Without this,
  /// KioskIdleGuard's `_isPaid` check (which reads `order.status` here)
  /// never learns the order was paid, and its idle timer keeps running
  /// straight through the paid screen.
  void setOrder(WahaOrder value) {
    order = value;
    notifyListeners();
  }

  /// True while InvoiceScreen has a blocking payment dialog open (terminal,
  /// QR/mobile) that can sit unresolved for a long time waiting on external
  /// hardware or a customer's phone. KioskIdleGuard checks this alongside
  /// its existing "already paid" check to suspend its own idle timer —
  /// without it, the idle countdown could still fire and call
  /// Navigator.pushNamedAndRemoveUntil while that dialog's own route and
  /// async flow are still in flight, corrupting Navigator state (the
  /// `!_debugLocked` assertion / black-screen crash seen in testing).
  bool _paymentInProgress = false;
  bool get paymentInProgress => _paymentInProgress;
  void setPaymentInProgress(bool value) {
    if (_paymentInProgress == value) return;
    _paymentInProgress = value;
    notifyListeners();
  }

  /// Starts a hosted-checkout session and returns the URL to open in the
  /// browser.
  Future<PaymentSessionResult> createPaymentSession(
      {required String provider, required String providerMode}) async {
    if (orderId == null) {
      throw StateError('createPaymentSession() called before checkout()');
    }
    return _api.createPaymentSession(orderId!,
        provider: provider, providerMode: providerMode, token: _authToken);
  }

  /// Going back from the payment screen: cancels the unpaid order on the
  /// server, then puts the same items (and coupon) back in the cart.
  /// Throws [OrderAlreadyPaidException] if the order got paid meanwhile (the
  /// cart is then NOT restored — that would sell the same goods twice), and
  /// any other [ApiException] if the server could not be reached; in both
  /// cases nothing changes here.
  Future<void> reopenCart({bool skipCancel = false}) async {
    final oid = orderId;
    final token = _authToken;
    if (!skipCancel && oid != null && token != null) {
      try {
        await _api.cancelOrder(token, oid);
      } on OrderNotFoundException {
        // Already gone on the server — fine.
      }
    }
    cart
      ..clear()
      ..addAll(_checkedOutItems);
    couponCode = _checkedOutCoupon;
    discountPercent = _checkedOutDiscount;
    orderId = null;
    order = null;
    lastPayResult = null;
    lastError = null;
    notifyListeners();
    unawaited(_refreshQuote());
  }

  // ---- Reset ------------------------------------------------------------

  /// Used by "New Order" on the success screen, and by the simulator's Home
  /// button. Blows away everything unconditionally — appropriate for a dev
  /// shortcut, but note a real customer-facing "start over" mid-flow would
  /// need to actually account for an abandoned cart, not just discard it
  /// silently the way this does.
  void reset() {
    cart.clear();
    customer = null;
    quote = null;
    couponCode = null;
    discountPercent = null;
    couponRejectedCode = null;
    orderId = null;
    order = null;
    lastPayResult = null;
    lastError = null;
    notifyListeners();
  }

  /// Puts a held cart back as the current cart and prices it again.
  void restoreCart(List<CartItem> items,
      {String? coupon, double? discount, PosUser? customer}) {
    cart
      ..clear()
      ..addAll(items);
    quote = null;
    couponCode = coupon;
    discountPercent = discount;
    this.customer = customer;
    couponRejectedCode = null;
    orderId = null;
    order = null;
    lastPayResult = null;
    lastError = null;
    notifyListeners();
    unawaited(_refreshQuote());
  }

  /// Clears just the cart/quote — distinct from reset(). Used by "Clear
  /// All" on the camera scan screen, before any order has been placed
  /// (orderId/order intentionally left alone; if an order somehow already
  /// exists this isn't the right call — reset() is).
  void clearCart() {
    cart.clear();
    customer = null;
    quote = null;
    couponCode = null;
    discountPercent = null;
    couponRejectedCode = null;
    lastError = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    busy = value;
    notifyListeners();
  }
}
