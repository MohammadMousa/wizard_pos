import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

import '../data/offline_catalog.dart';
import '../data/sync/device_settings.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/credit_customer.dart';
import '../models/order.dart';
import '../models/payment_method.dart';
import '../services/api_client.dart';
import '../services/local_prefs.dart';
import '../services/api_exceptions.dart';
import '../state/auth_service.dart';
import '../state/permission_service.dart';
import '../state/locale_service.dart';
import '../state/order_flow_controller.dart';
import '../state/store_config_service.dart';
import '../utils/cash.dart';
import 'credit_customer_picker.dart';
import '../state/subscription_service.dart';
import '../utils/locale_name.dart';
import '../utils/money.dart';

/// Takes the money for [order] in a pop-up over the cart. The order has just
/// been created from the cart. Closing with "Back to cart" cancels the unpaid
/// order and puts the items back; a completed sale empties the cart.
///
/// [keepOrder] is for a sale already made by an exchange: closing the dialog
/// leaves the order for later instead of cancelling it.
Future<void> showPaymentDialog(BuildContext context,
    {required WahaOrder order, bool keepOrder = false}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PaymentDialog(order: order, keepOrder: keepOrder),
  );
}

enum _Phase { input, paying, waiting, unknown, paid }

class _PaymentDialog extends StatefulWidget {
  final WahaOrder order;
  final bool keepOrder;
  const _PaymentDialog({required this.order, this.keepOrder = false});

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  late final OrderFlowController _flow = context.read<OrderFlowController>();
  late WahaOrder _order = widget.order;
  final _entry = TextEditingController();
  bool _fresh = true; // the next key press replaces the suggested amount
  // Split payments: money already taken on this order, and a note about the
  // part just taken.
  late double _paidSoFar = widget.order.amountPaid;
  String? _partNote;

  _Phase _phase = _Phase.input;
  List<PaymentMethod> _methods = [];
  PaymentMethod? _method;
  bool _loadingMethods = true;
  String? _message; // a decline or a refused payment, shown above the buttons
  double? _changeGiven;
  // A QR / card / mobile payment in progress.
  String? _waitQr; // data for the QR code (null on the card reader)
  String? _waitText;
  String? _terminalId;
  double _waitAmount = 0;
  int _pollToken = 0;

  bool get _isCash => _method?.provider == 'CASH';
  bool get _isCredit => _method?.provider == 'CREDIT';
  CreditCustomer? _creditCustomer;
  CreditCustomer? _accountAfter; // the customer's account once paid

  String? get _currency =>
      _order.currency ?? storeConfigService.storeCurrency;

  @override
  void initState() {
    super.initState();
    _resetFields();
    _loadMethods();
  }

  double get _remaining => roundMoney(_order.total - _paidSoFar);

  /// Both fields start at what is still due; the cashier changes the amount
  /// to take just a part now.
  void _resetFields() {
    _entry.text = _remaining.toStringAsFixed(2);
    _fresh = true;
  }

  void _key(String k) {
    setState(() {
      var t = _fresh ? '' : _entry.text;
      _fresh = false;
      if (k == '<') {
        t = t.isEmpty ? '' : t.substring(0, t.length - 1);
      } else if (k == '.') {
        if (!t.contains('.')) t = t.isEmpty ? '0.' : '$t.';
      } else {
        if (t.contains('.') && t.length - t.indexOf('.') > 2) return;
        t = '$t$k';
      }
      _entry.text = t;
    });
  }

  @override
  void dispose() {
    _pollToken++;
    _entry.dispose();
    super.dispose();
  }

  Future<void> _loadMethods() async {
    try {
      final storeId = authService.sessionStoreId ?? storeConfigService.storeId;
      final all = await context
          .read<ApiClient>()
          .getPaymentMethods(
              mode: 'POS',
              storeId: storeId,
              token: authService.isLoggedIn ? authService.token : null);
      // Cash goes through the normal pay call; QR, card reader and mobile link
      // have their own flows below. (The browser-redirect and dev-only kinds
      // are not offered at the till.)
      const offered = {'CASH', 'QR_LINK', 'TERMINAL', 'PAYMENT_URL'};
      // On account only for a cashier allowed to sell on credit.
      final canCredit = permissionService.can('SELL_ON_CREDIT') &&
          subscriptionService.allows('CUSTOMER_CREDIT');
      _methods = all
          .where((m) =>
              offered.contains(m.provider) ||
              (m.provider == 'CREDIT' && canCredit))
          .toList();
    } catch (_) {
      _methods = [];
    }
    if (!mounted) return;
    setState(() {
      _method = _methods.isEmpty ? null : _methods.first;
      _loadingMethods = false;
    });
  }

  /// What the cashier typed (cash: what the customer handed over).
  double? get _entered {
    final v = double.tryParse(_entry.text.trim().replaceAll(',', '.'));
    return (v == null || v <= 0) ? null : roundMoney(v);
  }

  double? get _tendered => _entered;

  /// The part of the sale this payment covers: cash above what is due is
  /// change; the other methods cannot go over what is left.
  double? get _amountValue {
    final v = _entered;
    if (v == null) return null;
    if (_isCash) return v > _remaining ? _remaining : v;
    if (_isCredit) {
      final avail = _creditCustomer?.available;
      if (avail != null && v > avail + 0.004) return null;
    }
    return v > _remaining + 0.004 ? null : v;
  }

  double? get _change {
    final t = _tendered;
    if (t == null || !_isCash) return null;
    return t > _remaining ? changeFor(t, _remaining) : 0;
  }

  bool get _canComplete =>
      _phase == _Phase.input && _method != null && _amountValue != null;

  bool get _coversAll => (_entered ?? 0) >= _remaining - 0.004;

  String _methodName(PaymentMethod m) {
    final n = localeName(m.displayName, localeService.locale.languageCode);
    return n.isEmpty ? m.key : n;
  }

  void _paid(WahaOrder order, {double? change}) {
    _flow.setOrder(order);
    setState(() {
      _order = order;
      _changeGiven = change;
      _phase = _Phase.paid;
      _message = null;
    });
  }

  Future<void> _complete() async {
    if (!_canComplete) return;
    if (_isCredit) return _payCredit();
    if (!_isCash) return _startOther();
    final tendered = _tendered!;
    final amount = _amountValue!;
    final isLastPart = amount >= _remaining - 0.004;
    setState(() {
      _phase = _Phase.paying;
      _message = null;
    });
    try {
      final result = await _flow.payCash(tendered,
          amount: isLastPart ? null : amount);
      if (!mounted) return;
      _accountAfter = result.customer ?? _accountAfter;
      if (result.paid) {
        _paid(result.order, change: result.changeDue);
      } else if (result.partial) {
        // A part was taken; the order stays open for the rest.
        final l10n = AppLocalizations.of(context)!;
        _paidSoFar = result.amountPaid ?? roundMoney(_paidSoFar + amount);
        _flow.setOrder(result.order);
        final change = result.changeDue ?? 0;
        setState(() {
          _order = result.order;
          _phase = _Phase.input;
          _partNote = '${l10n.payPartNote} ${formatMoney(_remaining, _currency)}'
              '${change > 0 ? '  ·  ${l10n.payGiveChange} ${formatMoney(change, _currency)}' : ''}';
          _resetFields();
        });
      } else {
        setState(() {
          _phase = _Phase.input;
          _message = result.detail ?? AppLocalizations.of(context)!.paymentDeclined;
        });
      }
    } on OrderAlreadyPaidException {
      await _resolveUnknown();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.input;
          _message = e.message;
        });
      }
    } catch (_) {
      // No answer came back: the cash may already be recorded. Never retry
      // blind; ask the server first.
      await _resolveUnknown();
    }
  }

  /// Puts the amount on the chosen customer's account.
  Future<void> _payCredit() async {
    final l10n = AppLocalizations.of(context)!;
    final c = _creditCustomer;
    if (c == null) {
      setState(() => _message = l10n.creditNeedCustomer);
      return;
    }
    final amount = _amountValue!;
    final isLastPart = amount >= _remaining - 0.004;
    setState(() {
      _phase = _Phase.paying;
      _message = null;
    });
    try {
      final result = await _flow.payCredit(c.id,
          amount: isLastPart ? null : amount);
      if (!mounted) return;
      _accountAfter = result.customer ?? _accountAfter;
      if (result.paid) {
        _paid(result.order);
      } else if (result.partial) {
        _paidSoFar = result.amountPaid ?? roundMoney(_paidSoFar + amount);
        _flow.setOrder(result.order);
        setState(() {
          _order = result.order;
          _phase = _Phase.input;
          _partNote = '${l10n.payPartNote} ${formatMoney(_remaining, _currency)}';
          _resetFields();
        });
      } else {
        setState(() {
          _phase = _Phase.input;
          _message = result.detail ?? l10n.paymentDeclined;
        });
      }
    } on OrderAlreadyPaidException {
      await _resolveUnknown();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.input;
          _message = e.message;
        });
      }
    } catch (_) {
      await _resolveUnknown();
    }
  }

  Future<void> _chooseCreditCustomer() async {
    final c = await showCreditCustomerPicker(context, currency: _currency);
    if (c != null && mounted) setState(() => _creditCustomer = c);
  }

  /// After a payment call died without an answer: ask the server whether the
  /// order is paid. Only when it says "not paid" is the cashier let retry.
  Future<void> _resolveUnknown() async {
    if (!mounted) return;
    setState(() => _phase = _Phase.unknown);
    final api = context.read<ApiClient>();
    for (var i = 0; i < 3; i++) {
      try {
        final fresh = await api.getOrder(_order.orderId);
        if (!mounted) return;
        if (fresh.status == 'PAID') {
          _paid(fresh);
        } else {
          setState(() {
            _paidSoFar = fresh.amountPaid;
            _order = fresh;
            _phase = _Phase.input;
            _resetFields();
          });
        }
        return;
      } on OrderNotFoundException {
        if (mounted) setState(() => _phase = _Phase.input);
        return;
      } catch (_) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    // Still cannot tell: stay in the "not confirmed" state with a retry button.
  }

  /// QR link, card reader or mobile link: start it, then wait for the money.
  Future<void> _startOther() async {
    final l10n = AppLocalizations.of(context)!;
    final m = _method!;
    final amount = _amountValue!;
    final isLastPart = amount >= _remaining - 0.004;
    final part = isLastPart ? null : amount;
    final api = context.read<ApiClient>();
    final token = authService.isLoggedIn ? authService.token : null;
    setState(() {
      _phase = _Phase.paying;
      _message = null;
    });
    try {
      String? qr;
      String text;
      String? terminalId;
      if (m.provider == 'QR_LINK') {
        final s = await api.createPaymentSession(_order.orderId,
            provider: m.key,
            providerMode: 'QR_LINK',
            amount: part,
            token: token);
        qr = s.redirectUrl;
        text = l10n.payWaitQr;
      } else if (m.provider == 'TERMINAL') {
        final t = await api.createTerminalSession(_order.orderId,
            amount: part, token: token);
        terminalId = t.id;
        text = l10n.payWaitCard;
        if (LocalPrefs.demoCardReader) _demoTap(api, t.id, token);
      } else {
        final base = (m.paymentUrl ?? '').replaceAll(RegExp(r'/+$'), '');
        qr = '$base/invoice/${_order.orderId}';
        text = l10n.payWaitMobile;
      }
      if (!mounted) return;
      setState(() {
        _waitQr = qr;
        _waitText = text;
        _terminalId = terminalId;
        _waitAmount = amount;
        _phase = _Phase.waiting;
      });
      _poll(++_pollToken, _paidSoFar);
    } on OrderAlreadyPaidException {
      await _resolveUnknown();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.input;
          _message = '${l10n.payWaitStartFailed}: ${e.message}';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _phase = _Phase.input;
          _message = l10n.payWaitStartFailed;
        });
      }
    }
  }

  /// Demo card reader: approves the card session after two seconds, the way
  /// the reader app does after a tap. The server records it as a card
  /// payment; the notes mark it as a demo. If it fails, the cashier still
  /// sees the normal wait and can go back.
  void _demoTap(ApiClient api, String sessionId, String? token) {
    Future.delayed(const Duration(seconds: 2), () async {
      if (!mounted || _phase != _Phase.waiting) return;
      try {
        await api.confirmTerminalSession(sessionId,
            authCode: 'DEMO',
            notes: {'brand': 'DEMO', 'last4': '0000', 'demo': true},
            token: token);
      } catch (_) {}
    });
  }

  /// Checks the server every few seconds until the part is paid, the card
  /// reader gives up, or the cashier cancels.
  Future<void> _poll(int token, double paidBefore) async {
    final api = context.read<ApiClient>();
    final auth = authService.isLoggedIn ? authService.token : null;
    while (mounted && token == _pollToken && _phase == _Phase.waiting) {
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted || token != _pollToken) return;
      try {
        if (_terminalId != null) {
          final t = await api.getTerminalSession(_terminalId!, token: auth);
          if (t.status == 'CANCELLED' || t.status == 'TIMEOUT') {
            if (mounted && token == _pollToken) {
              setState(() {
                _phase = _Phase.input;
                _message = AppLocalizations.of(context)!.payWaitFailed;
              });
            }
            return;
          }
          if (t.status != 'CONFIRMED') continue;
        }
        final fresh = await api.getOrder(_order.orderId);
        if (!mounted || token != _pollToken) return;
        if (fresh.status == 'PAID') {
          _paid(fresh);
          return;
        }
        if (fresh.amountPaid > paidBefore + 0.004) {
          final l10n = AppLocalizations.of(context)!;
          _flow.setOrder(fresh);
          setState(() {
            _order = fresh;
            _paidSoFar = fresh.amountPaid;
            _phase = _Phase.input;
            _partNote =
                '${l10n.payPartNote} ${formatMoney(_remaining, _currency)}';
            _resetFields();
          });
          return;
        }
      } catch (_) {
        // A missed answer is fine; the next round asks again.
      }
    }
  }

  Future<void> _cancelWait() async {
    _pollToken++;
    final id = _terminalId;
    if (id != null) {
      try {
        await context.read<ApiClient>().cancelTerminalSession(id,
            token: authService.isLoggedIn ? authService.token : null);
      } catch (_) {}
    }
    if (mounted) setState(() => _phase = _Phase.input);
  }

  Widget _waitBody(AppLocalizations l10n, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summaryCard(l10n),
        const SizedBox(height: 18),
        Center(
          child: Text(
              '${l10n.payWaitAmount} ${formatMoney(_waitAmount, _currency)}',
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        ),
        const SizedBox(height: 12),
        if (_waitQr != null)
          Center(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: QrImageView(data: _waitQr!, size: 200),
            ),
          )
        else
          Center(child: Icon(Icons.contactless, size: 72, color: scheme.primary)),
        const SizedBox(height: 12),
        Center(child: Text(_waitText ?? '', textAlign: TextAlign.center)),
        const SizedBox(height: 12),
        const Center(child: CircularProgressIndicator(strokeWidth: 3)),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: _cancelWait,
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          child: Text(l10n.payWaitCancel),
        ),
      ],
    );
  }

  /// "Back to cart": cancels the unpaid order and restores the items.
  Future<void> _backToCart() async {
    final l10n = AppLocalizations.of(context)!;
    final nav = Navigator.of(context);
    if (widget.keepOrder) {
      nav.pop();
      return;
    }
    try {
      await _flow.reopenCart();
      if (mounted) nav.pop();
    } on OrderAlreadyPaidException {
      // The server would not cancel it: either it really is paid, or a
      // payment attempt is still open on it. Only a paid order keeps the
      // cashier here; an unpaid one is left behind and the cart restored.
      try {
        final fresh = await context.read<ApiClient>().getOrder(_order.orderId);
        if (!mounted) return;
        if (fresh.status == 'PAID') {
          _paid(fresh);
          return;
        }
        if (fresh.amountPaid > 0) {
          setState(() => _message = l10n.payLeaveFailed);
          return;
        }
        await _flow.reopenCart(skipCancel: true);
        if (mounted) nav.pop();
      } catch (_) {
        if (mounted) setState(() => _message = l10n.payLeaveFailed);
      }
    } catch (_) {
      if (mounted) setState(() => _message = l10n.payLeaveFailed);
    }
  }

  void _newSale() {
    _flow.reset();
    Navigator.of(context).pop();
  }

  /// Opens the printable receipt or invoice in a new tab (system browser on
  /// the tills), with the print / PDF / image toolbar.
  /// True once the server knows this sale (a sale made on the till first is
  /// sent right after payment; this waits for that when it has not happened).
  Future<bool> _serverHasSale() async {
    if (_order.displayId != null || _order.orderReference == null) return true;
    await offlineCatalog.pushNow(force: true);
    return offlineCatalog.isSynced(_order.orderId);
  }

  /// The customer's e-receipt page: the server's own link, or for a sale
  /// still on the till the same address built from the saved settings.
  Future<String> _eReceiptUrl() async {
    final lang = localeService.locale.languageCode;
    var url = _order.invoiceUrl;
    if (url == null) {
      var base = AppConfig.apiBaseUrl;
      if (offlineCatalog.available) {
        try {
          final st = await readDeviceSettings(offlineCatalog.db);
          if ((st?.invoiceBaseUrl ?? '').isNotEmpty) base = st!.invoiceBaseUrl!;
        } catch (_) {}
      }
      url = '$base/api/invoices/${_order.orderId}';
    }
    final sep = url.contains('?') ? '&' : '?';
    // offline=1: the page waits for a sale that is still on its way.
    return '$url${sep}lang=$lang&offline=1';
  }

  Future<void> _openDoc(String kind) async {
    final lang = localeService.locale.languageCode;
    if (!await _serverHasSale()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(AppLocalizations.of(context)!.payReceiptNotYet)));
      }
      return;
    }
    final path = kind == 'receipt'
        ? '/api/invoices/${_order.orderId}/receipt'
        : '/api/invoices/${_order.orderId}';
    launchUrl(Uri.parse('${AppConfig.apiBaseUrl}$path?toolbar=1&lang=$lang'),
        webOnlyWindowName: '_blank');
  }

  Future<String>? _urlFuture;

  Future<void> _openEReceipt() async =>
      launchUrl(Uri.parse(await _eReceiptUrl()), webOnlyWindowName: '_blank');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final busy = _phase == _Phase.paying;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _phase == _Phase.paid ? l10n.payPaidTitle : l10n.payDialogTitle,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if ((_phase == _Phase.input || _phase == _Phase.unknown) &&
                      _paidSoFar <= 0)
                    IconButton.filledTonal(
                      tooltip: l10n.payLeaveBack,
                      icon: const Icon(Icons.close),
                      onPressed: _phase == _Phase.input ? _backToCart : null,
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _phase == _Phase.paid
                    ? _paidBody(l10n, scheme)
                    : _phase == _Phase.waiting
                        ? _waitBody(l10n, scheme)
                        : _inputBody(l10n, scheme, busy),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Text(label,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
            const Spacer(),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                    fontSize: bold ? 20 : 14)),
          ],
        ),
      );

  Widget _summaryCard(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          _summaryRow(l10n.payItemsCount, '${_order.items.length}'),
          if (_order.discountAmount > 0)
            _summaryRow(l10n.cartDiscount,
                formatMoney(-_order.discountAmount, _currency)),
          if (storeConfigService.vatEnabled) ...[
            _summaryRow(
                l10n.cartSubtotal, formatMoney(_order.subtotal, _currency)),
            _summaryRow(l10n.cartTax, formatMoney(_order.tax, _currency)),
          ],
          const Divider(height: 16),
          _summaryRow(l10n.cashTotalDue, formatMoney(_order.total, _currency),
              bold: _paidSoFar <= 0),
          if (_paidSoFar > 0) ...[
            _summaryRow(l10n.payPaidSoFar, formatMoney(_paidSoFar, _currency)),
            _summaryRow(l10n.payRemaining, formatMoney(_remaining, _currency),
                bold: true),
          ],
        ],
      ),
    );
  }

  Widget _inputBody(AppLocalizations l10n, ColorScheme scheme, bool busy) {
    if (_phase == _Phase.unknown) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _summaryCard(l10n),
          const SizedBox(height: 16),
          Text(l10n.payUnknownTitle,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 6),
          Text(l10n.payUnknownBody),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: _resolveUnknown, child: Text(l10n.payCheckAgain)),
        ],
      );
    }
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 640;
      final left = _entryPanel(l10n, scheme, busy);
      final right = _sidePanel(l10n, scheme);
      if (wide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: left),
            const SizedBox(width: 20),
            Expanded(flex: 4, child: right),
          ],
        );
      }
      return Column(children: [right, const SizedBox(height: 16), left]);
    });
  }

  IconData _iconFor(PaymentMethod m) => switch (m.provider) {
        'CASH' => Icons.payments_outlined,
        'QR_LINK' => Icons.qr_code_2,
        'TERMINAL' => Icons.credit_card,
        'CREDIT' => Icons.account_balance_wallet_outlined,
        'PAYMENT_URL' => Icons.smartphone,
        _ => Icons.payment,
      };

  Widget _sidePanel(AppLocalizations l10n, ColorScheme scheme) {
    final customer = _flow.customer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: scheme.primary, borderRadius: BorderRadius.circular(10)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.cashTotalDue,
                  style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: 0.8))),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(formatMoney(_order.total, _currency),
                    style: TextStyle(
                        color: scheme.onPrimary,
                        fontSize: 34,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 6),
              Text(
                  '${l10n.payCustomerLabel}: ${customer?.label ?? l10n.payWalkIn}',
                  style: TextStyle(color: scheme.onPrimary)),
              Text('${l10n.payItemsCount}: ${_order.items.length}',
                  style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: 0.8))),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _band(l10n.payPaidSoFar, formatMoney(_paidSoFar, _currency),
            scheme.surfaceContainerHighest.withValues(alpha: 0.6), null),
        const SizedBox(height: 8),
        _band(l10n.payRemaining, formatMoney(_remaining, _currency),
            scheme.tertiaryContainer, scheme.onTertiaryContainer),
        if (_partNote != null) ...[
          const SizedBox(height: 10),
          Text(_partNote!,
              style: TextStyle(
                  color: scheme.primary, fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }

  Widget _band(String label, String value, Color bg, Color? fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          Text(label, style: TextStyle(color: fg)),
          const Spacer(),
          Text(value,
              style: TextStyle(fontWeight: FontWeight.w800, color: fg)),
        ]),
      );

  Widget _entryPanel(AppLocalizations l10n, ColorScheme scheme, bool busy) {
    if (_loadingMethods) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
    }
    if (_method == null) {
      return Text(l10n.payNoMethods, style: TextStyle(color: scheme.error));
    }
    final change = _change;
    final label = _coversAll ? l10n.payCompleteSale : l10n.payAddPayment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.payHowToPay,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.outline)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in _methods)
              _methodTile(m, scheme, busy),
          ],
        ),
        if (_isCredit) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : _chooseCreditCustomer,
            icon: const Icon(Icons.person_search_outlined),
            label: Text(_creditCustomer == null
                ? l10n.creditChooseCustomer
                : '${l10n.creditCustomerLabel}: ${_creditCustomer!.displayNameIn(localeService.locale.languageCode)}'
                    '${_creditCustomer!.available == null ? '' : '  ·  ${l10n.creditAvailable} ${formatMoney(_creditCustomer!.available!, _currency)}'}'),
          ),
        ],
        const SizedBox(height: 14),
        Text('${l10n.payAmountFor} · ${_methodName(_method!)}',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.outline)),
        const SizedBox(height: 6),
        Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: scheme.primary, width: 1.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(_entry.text.isEmpty ? '0' : _entry.text,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in cashQuickAmounts(_remaining))
              _chip(
                  a == roundMoney(_remaining)
                      ? l10n.cashExact
                      : a.toStringAsFixed(a == a.roundToDouble() ? 0 : 2),
                  busy
                      ? null
                      : () => setState(() {
                            _entry.text = a.toStringAsFixed(2);
                            _fresh = true;
                          }),
                  scheme),
          ],
        ),
        const SizedBox(height: 10),
        for (final row in const [
          ['7', '8', '9'],
          ['4', '5', '6'],
          ['1', '2', '3'],
          ['.', '0', '<'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            // A number pad reads 7-8-9 in every language.
            child: Row(textDirection: TextDirection.ltr, children: [
              for (final k in row) ...[
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: FilledButton.tonal(
                      onPressed: busy ? null : () => _key(k),
                      style: FilledButton.styleFrom(
                          backgroundColor:
                              scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurface),
                      child: k == '<'
                          ? const Icon(Icons.backspace_outlined)
                          : Text(k,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                if (k != row.last) const SizedBox(width: 8),
              ],
            ]),
          ),
        if (_isCash && change != null && change > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _band(l10n.cashChange, formatMoney(change, _currency),
                scheme.secondaryContainer, scheme.onSecondaryContainer),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_message!,
                style: TextStyle(
                    color: scheme.error, fontWeight: FontWeight.w600)),
          ),
        Row(
          children: [
            if (_paidSoFar <= 0) ...[
              OutlinedButton(
                onPressed: busy ? null : _backToCart,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                child: Text(l10n.payLeaveBack),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton.icon(
                onPressed: _canComplete ? _complete : null,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(_coversAll ? Icons.check : Icons.add),
                label: Text(label,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _chip(String text, VoidCallback? onTap, ColorScheme scheme) =>
      ActionChip(
        label: Text(text),
        onPressed: onTap,
        backgroundColor: scheme.primaryContainer.withValues(alpha: 0.5),
        side: BorderSide.none,
      );

  Widget _methodTile(PaymentMethod m, ColorScheme scheme, bool busy) {
    final selected = _method == m;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: busy
          ? null
          : () => setState(() {
                _method = m;
                _message = null;
              }),
      child: Container(
        constraints: const BoxConstraints(minWidth: 110, minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 1.6 : 1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(_iconFor(m),
              size: 20, color: selected ? scheme.primary : scheme.outline),
          const SizedBox(width: 8),
          Flexible(
            child: Text(_methodName(m),
                style: TextStyle(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
          ),
        ]),
      ),
    );
  }

  Widget _paidBody(AppLocalizations l10n, ColorScheme scheme) {
    final change = _changeGiven ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.check_circle, size: 64, color: scheme.primary),
        const SizedBox(height: 8),
        Center(
          child: Text(formatMoney(_order.total, _currency),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        ),
        if (_order.displayId != null || _order.orderReference != null)
          Center(
            child: Text(
                _order.displayId != null
                    ? '#${_order.displayId}'
                    : _order.orderReference!,
                style: TextStyle(color: scheme.outline)),
          ),
        if (_accountAfter != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
                [
                  '${l10n.creditOnAccountTo} ${_accountAfter!.displayNameIn(localeService.locale.languageCode)}',
                  '${l10n.creditOwes} ${formatMoney(_accountAfter!.owed, _currency)}',
                  if (_accountAfter!.available != null)
                    '${l10n.creditAvailable} ${formatMoney(_accountAfter!.available!, _currency)}',
                ].join('  ·  '),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.onTertiaryContainer)),
          ),
        ],
        if (change > 0) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(l10n.cashChangeDueTitle,
                    style: TextStyle(color: scheme.onSecondaryContainer)),
                Text(formatMoney(change, _currency),
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSecondaryContainer)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        FutureBuilder<String>(
          future: _urlFuture ??= _eReceiptUrl(),
          builder: (context, snap) => !snap.hasData
              ? const SizedBox.shrink()
              : Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(6),
                      child: QrImageView(
                          data: snap.data!, size: 110, backgroundColor: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.payEReceiptTitle,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(l10n.payEReceiptScan,
                              style: TextStyle(color: scheme.outline)),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _openEReceipt,
                            icon: const Icon(Icons.qr_code_2),
                            label: Text(l10n.payEReceiptOpen),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openDoc('receipt'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.print_outlined),
                label: Text(l10n.printReceipt, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openDoc('invoice'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.description_outlined),
                label: Text(l10n.printInvoice, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _newSale,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          icon: const Icon(Icons.add_shopping_cart),
          label: Text(l10n.payNewSale,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
