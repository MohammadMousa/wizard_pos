import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/generated/app_localizations.dart';
import '../data/product_images.dart';
import '../models/return_order.dart';
import '../models/today_order.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/hardware_scanner_service.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/store_config_service.dart';
import '../utils/locale_name.dart';
import '../theme/brand.dart';
import '../utils/money.dart';
import '../utils/payment_label.dart';
import '../widgets/exchange_dialog.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/product_image.dart';
import '../state/order_flow_controller.dart';

/// A customer brings goods back: find the invoice (scan the code on the
/// receipt, or type its number), choose what comes back and why, and the
/// server records the return and works out the refund. Money figures shown
/// before the refund are an estimate; the server's are the real ones.
class ReturnsScreen extends StatefulWidget {
  /// When set, this order opens straight away instead of the search box.
  final String? orderId;
  const ReturnsScreen({super.key, this.orderId});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

/// The six reasons the backend accepts, with their wire names.
const _reasons = <String>[
  'CHANGED_MIND',
  'DAMAGED',
  'EXPIRED',
  'WRONG_ITEM',
  'PRICE_ISSUE',
  'OTHER',
];

final _uuid = RegExp(
    r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}');

class _ReturnsScreenState extends State<ReturnsScreen> {
  final _input = TextEditingController();
  bool _busy = false;
  String? _message; // shown under the search box
  List<InvoiceHit> _hits = const [];

  ReturnableOrder? _order;
  Map<int, int?> _images = const {}; // productId -> photo

  // Today's paid receipts, listed under the search on wide screens: this
  // till's, or the whole branch's when this till has none yet.
  List<TodayOrder>? _receipts;
  bool _receiptsBranch = false;
  bool _receiptsAsked = false; // loaded once the wide layout first shows
  final Map<int, double> _qty = {}; // productId -> quantity to return
  final Map<int, bool> _restock = {};
  String _reason = 'CHANGED_MIND';
  final _note = TextEditingController();

  // One reference per refund attempt: pressing Refund again after a lost
  // answer sends the same one, so the server gives back the same return.
  String _clientRef = _newRef();
  ReturnResult? _done;
  ExchangeResult? _exchange; // set when the return was an exchange
  double _exchangeDue = 0; // still to pay on the new sale
  List<NewExchangeItem>? _retryItems; // an exchange that got no answer
  String? _unknown; // set when a refund attempt got no answer

  static String _newRef() =>
      'r${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  @override
  void initState() {
    super.initState();
    HardwareScannerService.instance.addListener(_onScan);
    final id = widget.orderId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _lookup(id);
      });
    }
  }

  @override
  void dispose() {
    HardwareScannerService.instance.removeListener(_onScan);
    _input.dispose();
    _note.dispose();
    super.dispose();
  }

  String? get _currency => storeConfigService.storeCurrency;

  void _onScan(String code) {
    if (!mounted || _order != null || _done != null) return;
    _input.text = code;
    _find();
  }

  Future<void> _find() => _lookup(_input.text.trim());

  /// Opens an order id or receipt link, or searches by invoice number.
  Future<void> _lookup(String text) async {
    final l10n = AppLocalizations.of(context)!;
    final api = context.read<ApiClient>();
    final token = authService.token;
    if (text.isEmpty || token == null) return;
    setState(() {
      _busy = true;
      _message = null;
      _hits = const [];
    });
    try {
      final id = _uuid.firstMatch(text)?.group(0);
      if (id != null) {
        await _open(api, token, id.toLowerCase());
      } else {
        final hits = await api.searchInvoices(token, text);
        if (!mounted) return;
        if (hits.isEmpty) {
          setState(() => _message = l10n.returnsNotFound);
        } else if (hits.length == 1) {
          await _open(api, token, hits.first.orderId);
        } else {
          setState(() => _hits = hits);
        }
      }
    } on OrderNotFoundException {
      if (mounted) setState(() => _message = l10n.returnsNotFound);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _message =
            e.statusCode == 403 ? l10n.returnsNoSearchRights : e.message);
      }
    } catch (_) {
      if (mounted) setState(() => _message = l10n.returnsConnection);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(ApiClient api, String token, String orderId) async {
    final l10n = AppLocalizations.of(context)!;
    final o = await api.orderReturns(token, orderId);
    if (!mounted) return;
    if (!o.isPaid) {
      setState(() => _message = l10n.returnsNotPaid);
      return;
    }
    if (!o.hasReturnable) {
      setState(() => _message = l10n.returnsNothingLeft);
      return;
    }
    // Photos for the lines; they arrive a moment after the lines.
    ProductImages.instance
        .lookUp(api, [for (final l in o.lines) l.productId], token: token)
        .then((m) {
      if (mounted) setState(() => _images = m);
    });
    setState(() {
      _order = o;
      _hits = const [];
      _qty.clear();
      _restock.clear();
      _clientRef = _newRef();
      _unknown = null;
    });
  }

  void _setQty(ReturnLine l, double q) {
    final max = l.returnableQuantity;
    final v = q.clamp(0.0, max).toDouble();
    setState(() {
      if (v <= 0) {
        _qty.remove(l.productId);
      } else {
        _qty[l.productId] = v;
      }
      _clientRef = _newRef(); // a different selection is a different return
      _unknown = null;
    });
  }

  String _fmtQty(double q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toString();

  double get _estimate {
    final o = _order;
    if (o == null) return 0;
    var sum = 0.0;
    for (final l in o.lines) {
      final q = _qty[l.productId];
      if (q != null) sum += l.estimate(q);
    }
    return sum;
  }

  String _reasonLabel(AppLocalizations l10n, String r) => switch (r) {
        'CHANGED_MIND' => l10n.reasonChangedMind,
        'DAMAGED' => l10n.reasonDamaged,
        'EXPIRED' => l10n.reasonExpired,
        'WRONG_ITEM' => l10n.reasonWrongItem,
        'PRICE_ISSUE' => l10n.reasonPriceIssue,
        _ => l10n.reasonOther,
      };

  Future<void> _typeQty(ReturnLine l) async {
    final l10n = AppLocalizations.of(context)!;
    final c = TextEditingController(text: _fmtQty(_qty[l.productId] ?? 0));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.saleQuantityTitle),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(decimal: l.soldByWeight),
          onSubmitted: (_) =>
              Navigator.of(ctx).pop(double.tryParse(c.text.trim().replaceAll(',', '.'))),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx)
                  .pop(double.tryParse(c.text.trim().replaceAll(',', '.'))),
              child: Text(l10n.saleQuantitySet)),
        ],
      ),
    );
    c.dispose();
    if (v == null) return;
    // Whole pieces for ordinary goods; the server refuses decimals there.
    _setQty(l, l.soldByWeight ? v : v.roundToDouble());
  }

  Future<void> _refund() async {
    // After an exchange with no answer, trying again repeats the exchange
    // (same reference), never a plain refund.
    if (_unknown != null && _retryItems != null) return _startExchange();
    final l10n = AppLocalizations.of(context)!;
    final o = _order!;
    final chosen = o.lines.where((l) => (_qty[l.productId] ?? 0) > 0).toList();
    if (chosen.isEmpty) {
      await _info(l10n.returnsNothingSelected);
      return;
    }
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.returnsConfirmTitle),
        content: Text(l10n.returnsConfirmBody(
            formatMoney(_estimate, _currency), chosen.length)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.returnsRefundButton)),
        ],
      ),
    );
    if (go != true || !mounted) return;
    await _send(o, chosen);
  }

  /// Exchange: pick the new goods, then return and sell in one step.
  Future<void> _startExchange() async {
    final l10n = AppLocalizations.of(context)!;
    final o = _order!;
    final chosen = o.lines.where((l) => (_qty[l.productId] ?? 0) > 0).toList();
    if (chosen.isEmpty) {
      await _info(l10n.returnsNothingSelected);
      return;
    }
    final items =
        _retryItems ?? await showExchangeDialog(context, currency: _currency);
    if (items == null || items.isEmpty || !mounted) return;
    final api = context.read<ApiClient>();
    _retryItems = items;
    setState(() {
      _busy = true;
      _unknown = null;
    });
    try {
      final r = await api.exchangeOrder(authService.token!, o.orderId,
          reason: _reason,
          note: _note.text,
          clientRef: _clientRef,
          returnLines: [
            for (final l in chosen)
              {
                'productId': l.productId,
                'quantity': _qty[l.productId],
                'restock': _restock[l.productId] ?? true,
              }
          ],
          newItems: [
            for (final i in items)
              {'productId': i.product.id, 'quantity': i.quantity}
          ]);
      _retryItems = null;
      if (mounted) {
        setState(() {
          _exchange = r;
          _exchangeDue = r.amountDue;
          _done = r.returned;
        });
      }
    } on ApiException catch (e) {
      if (mounted) await _info(e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _unknown = AppLocalizations.of(context)!.returnsUnknown);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Takes the rest of the new sale's price with the normal payment screen.
  Future<void> _payExchange() async {
    final ex = _exchange!;
    final flow = context.read<OrderFlowController>();
    flow.orderId = ex.newOrder.orderId;
    flow.order = ex.newOrder;
    await showPaymentDialog(context, order: ex.newOrder, keepOrder: true);
    if (!mounted) return;
    try {
      final fresh = await context.read<ApiClient>().getOrder(ex.newOrder.orderId);
      if (mounted && fresh.status == 'PAID') setState(() => _exchangeDue = 0);
    } catch (_) {}
  }

  Future<void> _send(ReturnableOrder o, List<ReturnLine> chosen) async {
    final api = context.read<ApiClient>();
    setState(() {
      _busy = true;
      _unknown = null;
    });
    try {
      final r = await api.createReturn(authService.token!, o.orderId,
          reason: _reason,
          note: _note.text,
          clientRef: _clientRef,
          lines: [
            for (final l in chosen)
              {
                'productId': l.productId,
                'quantity': _qty[l.productId],
                'restock': _restock[l.productId] ?? true,
              }
          ]);
      if (mounted) setState(() => _done = r);
    } on ApiException catch (e) {
      if (mounted) await _info(e.message);
    } catch (_) {
      // No answer: the refund may have been recorded. Retrying with the same
      // reference is safe — the server answers with the same return.
      if (mounted) {
        setState(() => _unknown = AppLocalizations.of(context)!.returnsUnknown);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _info(String text) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonOk))
        ],
      ),
    );
  }

  Future<void> _loadReceipts() async {
    final token = authService.token;
    if (token == null || !mounted) return;
    final api = context.read<ApiClient>();
    Future<List<TodayOrder>> paid(bool branch) async => [
          for (final o in (await api.getTodayOrders(token,
                  wholeBranch: branch, size: 50))
              .items)
            if (o.status == 'PAID') o
        ];
    try {
      var list = await paid(false);
      var branch = false;
      if (list.isEmpty) {
        try {
          list = await paid(true);
          branch = true;
        } catch (_) {
          // No right to see the branch: stay with this till's (none).
        }
      }
      if (mounted) {
        setState(() {
          _receipts = list;
          _receiptsBranch = branch;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _receipts = const []);
    }
  }

  Future<void> _openReceipt(TodayOrder o) async {
    if (_busy) return;
    setState(() {
      _done = null;
      _message = null;
    });
    await _lookup(o.orderId);
  }

  /// "Today's receipts": number, time, how it was paid, items and total.
  List<Widget> _receiptChildren(AppLocalizations l10n) {
    final list = _receipts;
    final c = PosColors.of(context);
    final head = Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(
          _receiptsBranch ? l10n.returnsReceiptsBranch : l10n.returnsReceipts,
          style: Brand.display(context, size: 15)),
    );
    if (list == null) {
      return [
        head,
        const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
                child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2)))),
      ];
    }
    if (list.isEmpty) {
      return [
        head,
        Text(l10n.returnsNoReceipts, style: TextStyle(color: c.ink3)),
      ];
    }
    return [
      head,
      for (final o in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: _order?.orderId == o.orderId ? c.goodBg : c.sheet2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: _order?.orderId == o.orderId
                  ? BorderSide(color: c.good, width: 1.5)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openReceipt(o),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text(
                              o.displayId != null
                                  ? '#${o.displayId}'
                                  : (o.orderReference ??
                                      o.orderId.substring(0, 8)),
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                  color: c.ink, fontWeight: FontWeight.w700)),
                          if (o.returned) ...[
                            const SizedBox(width: 6),
                            Text(l10n.orderReturned,
                                style: TextStyle(
                                    color: c.bad,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ]),
                        Text(
                            [
                              if (o.createdAt != null)
                                TimeOfDay.fromDateTime(o.createdAt!)
                                    .format(context),
                              paymentProvidersLabel(o.paymentMethods, l10n),
                              if (o.itemCount != null)
                                l10n.returnsItemCount(o.itemCount!),
                            ].where((x) => x.isNotEmpty).join(' · '),
                            style: TextStyle(color: c.ink2, fontSize: 12)),
                      ],
                    ),
                  ),
                  Text(formatMoney(o.total, o.currency ?? _currency),
                      style: TextStyle(
                          color: c.ink, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ),
    ];
  }

  void _again() {
    setState(() {
      _order = null;
      _done = null;
      _exchange = null;
      _exchangeDue = 0;
      _retryItems = null;
      _unknown = null;
      _qty.clear();
      _restock.clear();
      _note.clear();
      _input.clear();
      _message = null;
      _reason = 'CHANGED_MIND';
      _clientRef = _newRef();
    });
    if (_receiptsAsked) _loadReceipts(); // a return may have changed one
  }

  // ── Pages ─────────────────────────────────────────────────────────────

  Widget _findPage(AppLocalizations l10n) => ListView(
      padding: const EdgeInsets.all(20), children: _findChildren(l10n));

  List<Widget> _findChildren(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    return [
      Text(l10n.returnsFindHint),
      const SizedBox(height: 12),
      TextField(
        controller: _input,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _find(),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          prefixIcon: const Icon(Icons.qr_code_scanner),
          suffixIcon: IconButton(
              icon: const Icon(Icons.search),
              tooltip: l10n.returnsFind,
              onPressed: _busy ? null : _find),
        ),
      ),
      if (_busy) const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Center(child: CircularProgressIndicator())),
      if (_message != null) ...[
        const SizedBox(height: 12),
        Text(_message!, style: TextStyle(color: scheme.error)),
      ],
      if (_hits.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(l10n.returnsPickInvoice,
            style: Theme.of(context).textTheme.titleSmall),
        for (final h in _hits)
          ListTile(
            title: Text(h.invoiceNumber),
            subtitle: Text(h.issuedAt ?? ''),
            trailing: Text(formatMoney(h.total, h.currency ?? _currency)),
            onTap: () async {
              setState(() => _busy = true);
              try {
                await _open(context.read<ApiClient>(), authService.token!,
                    h.orderId);
              } on ApiException catch (e) {
                if (mounted) setState(() => _message = e.message);
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
          ),
      ],
    ];
  }

  Widget _linePage(AppLocalizations l10n) => ListView(
      padding: const EdgeInsets.all(16), children: _lineChildren(l10n));

  List<Widget> _lineChildren(AppLocalizations l10n) {
    final o = _order!;
    final scheme = Theme.of(context).colorScheme;
    final lang = localeService.locale.languageCode;
    final cashNote = o.paidInCash ? l10n.returnsRefundCash : l10n.returnsRefundOriginal;

    return [
      Text(l10n.returnsOrderLabel(o.invoiceNumber ?? '—'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      // How the money goes back: decided by how the sale was paid.
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(o.paidInCash ? Icons.payments_outlined : Icons.credit_card,
              size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(cashNote)),
        ]),
      ),
      if (o.onAccount != null && o.onAccount!.name.isNotEmpty) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: scheme.tertiaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.account_balance_wallet_outlined,
                size: 20, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.returnsOnAccountNote(o.onAccount!.name))),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      for (final l in o.lines)
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ProductImage(
                  imageResourceId: _images[l.productId],
                  width: 44,
                  height: 44,
                  borderRadius: BorderRadius.circular(10),
                  label: localeName(l.name, lang),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(localeName(l.name, lang).isEmpty
                              ? (l.barcode ?? '#${l.productId}')
                              : localeName(l.name, lang),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        l.returnedQuantity > 0
                            ? '${l10n.returnsReturnable(_fmtQty(l.returnableQuantity))} · ${l10n.returnsAlready(_fmtQty(l.returnedQuantity))}'
                            : l10n.returnsReturnable(_fmtQty(l.returnableQuantity)),
                        style: TextStyle(fontSize: 12, color: scheme.outline),
                      ),
                    ],
                  ),
                ),
              ]),
              if (l.returnableQuantity > 0) ...[
                const SizedBox(height: 8),
                Row(children: [
                  IconButton.outlined(
                    icon: const Icon(Icons.remove),
                    onPressed: (_qty[l.productId] ?? 0) <= 0
                        ? null
                        : () => _setQty(l, (_qty[l.productId] ?? 0) - 1),
                  ),
                  InkWell(
                    onTap: () => _typeQty(l),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(_fmtQty(_qty[l.productId] ?? 0),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  IconButton.outlined(
                    icon: const Icon(Icons.add),
                    onPressed: (_qty[l.productId] ?? 0) >= l.returnableQuantity
                        ? null
                        : () => _setQty(l, (_qty[l.productId] ?? 0) + 1),
                  ),
                  const Spacer(),
                  if ((_qty[l.productId] ?? 0) > 0)
                    Text(l10n.returnsAbout(formatMoney(
                        l.estimate(_qty[l.productId]!), _currency))),
                ]),
                if ((_qty[l.productId] ?? 0) > 0)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.returnsRestock),
                    value: _restock[l.productId] ?? true,
                    onChanged: (v) =>
                        setState(() => _restock[l.productId] = v ?? true),
                  ),
              ],
            ]),
          ),
        ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _reason,
        decoration: InputDecoration(
            labelText: l10n.returnsReason, border: const OutlineInputBorder()),
        items: [
          for (final r in _reasons)
            DropdownMenuItem(value: r, child: Text(_reasonLabel(l10n, r)))
        ],
        onChanged: (v) => setState(() {
          _reason = v ?? _reason;
          _clientRef = _newRef();
        }),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _note,
        maxLength: 500,
        decoration: InputDecoration(
            labelText: l10n.returnsNote, border: const OutlineInputBorder()),
      ),
      if (_unknown != null) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(8)),
          child: Text(_unknown!,
              style: TextStyle(color: scheme.onErrorContainer)),
        ),
      ],
      const SizedBox(height: 12),
      Row(children: [
        Text(l10n.returnsAbout(formatMoney(_estimate, _currency)),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Spacer(),
        if (_unknown == null)
          OutlinedButton(
            onPressed: _busy ? null : _startExchange,
            child: Text(l10n.exchangeButton),
          ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: _busy ? null : _refund,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_unknown != null
                  ? l10n.returnsTryAgain
                  : l10n.returnsRefundButton),
        ),
      ]),
    ];
  }

  /// What is left after the credit paid the new sale: money to take or give.
  List<Widget> _exchangeBlock(
      AppLocalizations l10n, ColorScheme scheme, String? cur) {
    final ex = _exchange!;
    return [
      Text(l10n.exchangeCreditApplied(formatMoney(ex.creditApplied, cur)),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
      const SizedBox(height: 12),
      if (_exchangeDue > 0.004) ...[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(12)),
          child: Text(l10n.exchangeTakeMoney(formatMoney(_exchangeDue, cur)),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: scheme.onTertiaryContainer)),
        ),
        const SizedBox(height: 8),
        FilledButton(
            onPressed: _payExchange, child: Text(l10n.exchangeTakePayment)),
      ] else if (ex.refundDue > 0.004)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12)),
          child: Text(
              ex.returned.isCash
                  ? l10n.returnsGiveCash(formatMoney(ex.refundDue, cur))
                  : '${formatMoney(ex.refundDue, cur)} · ${l10n.returnsPending}',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.green.shade900)),
        )
      else
        Text(l10n.exchangeEven,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
    ];
  }

  Widget _donePage(AppLocalizations l10n) {
    final r = _done!;
    final scheme = Theme.of(context).colorScheme;
    final cur = r.currency ?? _currency;
    return ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.check_circle_rounded, color: Colors.green, size: 72),
      const SizedBox(height: 12),
      Text(l10n.returnsDoneTitle,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(l10n.returnsCreditNote(r.creditNoteNumber),
          textAlign: TextAlign.center, style: TextStyle(color: scheme.outline)),
      const SizedBox(height: 20),
      if (_exchange != null) ..._exchangeBlock(l10n, scheme, cur),
      if (_exchange == null && r.credited != null && r.credited!.amount > 0) ...[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(12)),
          child: Text(
              l10n.returnsCreditedToAccount(
                  formatMoney(r.credited!.amount, cur), r.credited!.name),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: scheme.onTertiaryContainer)),
        ),
        const SizedBox(height: 12),
      ],
      if (_exchange != null)
        const SizedBox.shrink()
      else if (r.credited != null && r.total - r.credited!.amount < 0.005)
        const SizedBox.shrink()
      else if (r.isCash)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12)),
          child: Text(
              l10n.returnsGiveCash(formatMoney(
                  r.total - (r.credited?.amount ?? 0), cur)),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.green.shade900)),
        )
      else ...[
        Text(formatMoney(r.total, cur),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(l10n.returnsPending, textAlign: TextAlign.center),
      ],
      const SizedBox(height: 24),
      if (r.creditNoteUrl != null)
        OutlinedButton.icon(
          icon: const Icon(Icons.receipt_long_outlined),
          label: Text(l10n.returnsViewCreditNote),
          onPressed: () => launchUrl(
              Uri.parse(
                  '${r.creditNoteUrl}?lang=${localeService.locale.languageCode}'),
              mode: LaunchMode.externalApplication),
        ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: _again, child: Text(l10n.returnsAnother)),
      const SizedBox(height: 8),
      FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.shiftDone)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.returnsTitle)),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          if (_done != null || box.maxWidth < 900) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: _done != null
                    ? _donePage(l10n)
                    : _order != null
                        ? _linePage(l10n)
                        : _findPage(l10n),
              ),
            );
          }
          // Wide: finding the receipt on the left, the return on the right.
          final c = PosColors.of(context);
          if (!_receiptsAsked) {
            _receiptsAsked = true;
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadReceipts());
          }
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: (box.maxWidth * 0.36).clamp(340.0, 460.0),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          ..._findChildren(l10n),
                          ..._receiptChildren(l10n),
                        ]),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: _order != null
                        ? ListView(
                            padding: const EdgeInsets.all(20),
                            children: _lineChildren(l10n))
                        : Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.assignment_return_outlined,
                                      size: 48, color: c.ink3),
                                  const SizedBox(height: 12),
                                  Text(l10n.returnsStartHint,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: c.ink2)),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
