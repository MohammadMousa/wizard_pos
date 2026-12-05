import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/shift.dart';
import '../models/today_order.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../state/auth_service.dart';
import '../state/shift_service.dart';
import '../state/store_config_service.dart';
import '../theme/brand.dart';
import '../utils/money.dart';
import '../utils/payment_label.dart';
import '../utils/terminal_identity.dart';

/// The cash drawer of this terminal: open a shift with the opening cash, put
/// cash in or take it out with a reason, and close it by counting the drawer.
/// The backend works out what the drawer should hold and stores the
/// difference; the drawer figures are never calculated on the device. Only
/// the "sales this shift" summary is read from this till's order list.
class ShiftScreen extends StatefulWidget {
  /// Tests only: start on the result page of an already closed shift.
  @visibleForTesting
  final Shift? closedForTest;

  const ShiftScreen({super.key, this.closedForTest});

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  static const _quickFloats = [0, 200, 500, 1000];

  final _float = TextEditingController(text: '0');
  bool _busy = false;
  late Shift? _closed = widget.closedForTest; // the shift just closed

  // This till's paid sales since the shift opened, newest first.
  List<TodayOrder>? _sales;
  int? _salesFor; // shift id the sales were read for
  bool _salesUnavailable = false; // the order list could not be read
  Timer? _tick; // keeps "open for 2 h 5 min" current

  // One reference per "open shift" attempt, so a retry after a network
  // failure gives back the same shift instead of opening a second one.
  late String _clientRef = _newRef();

  static String _newRef() =>
      's${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _float.dispose();
    super.dispose();
  }

  String? get _currency => storeConfigService.storeCurrency;

  Future<void> _refresh() async {
    setState(() => _busy = true);
    try {
      await shiftService.refresh(context.read<ApiClient>());
    } catch (_) {
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    _loadSales();
  }

  /// Reads this till's orders back to the shift's opening time. Quietly
  /// leaves the summary out if the server cannot be reached.
  Future<void> _loadSales() async {
    final status = shiftService.status;
    final s = status?.shift;
    final token = authService.token;
    if (s == null || !status!.open || !status.mine || token == null) return;
    final opened = DateTime.tryParse(s.openedAt ?? '')?.toLocal();
    if (opened == null) return;
    final api = context.read<ApiClient>();
    final found = <TodayOrder>[];
    try {
      for (var page = 0; page < 10; page++) {
        final r = await api.getTodayOrders(token, page: page, size: 50);
        var older = false;
        for (final o in r.items) {
          final at = o.createdAt;
          if (at != null && at.isBefore(opened)) {
            older = true;
            continue;
          }
          if (o.status == 'PAID') found.add(o);
        }
        if (older || (page + 1) * 50 >= r.totalCount) break;
      }
      if (mounted) {
        setState(() {
          _sales = found;
          _salesFor = s.id;
          _salesUnavailable = false;
        });
      }
    } catch (_) {
      // The drawer figures still show; only the summary is left out.
      if (mounted) setState(() => _salesUnavailable = true);
    }
  }

  Future<void> _error(Object e) async {
    final l10n = AppLocalizations.of(context)!;
    final msg = e is ApiException ? e.message : e.toString();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonOk))
        ],
      ),
    );
  }

  double? _parse(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context)!;
    final f = _parse(_float.text);
    if (f == null || f < 0) {
      await _error(l10n.shiftInvalidAmount);
      return;
    }
    setState(() => _busy = true);
    try {
      await shiftService.open(context.read<ApiClient>(),
          openingFloat: f, clientRef: _clientRef);
      _clientRef = _newRef();
      _loadSales();
    } catch (e) {
      if (mounted) await _error(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Amount + reason, for cash put in or taken out.
  Future<void> _movement(String type) async {
    final l10n = AppLocalizations.of(context)!;
    final amount = TextEditingController();
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(type == 'PAID_IN' ? l10n.shiftCashIn : l10n.shiftCashOut),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.shiftAmount),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reason,
                maxLength: 200,
                decoration: InputDecoration(labelText: l10n.shiftReason),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.commonOk)),
        ],
      ),
    );
    final a = _parse(amount.text);
    final r = reason.text.trim();
    amount.dispose();
    reason.dispose();
    if (ok != true || !mounted) return;
    if (a == null || a <= 0) {
      await _error(l10n.shiftInvalidAmount);
      return;
    }
    if (r.isEmpty) {
      await _error(l10n.shiftReasonRequired);
      return;
    }
    setState(() => _busy = true);
    try {
      await shiftService.movement(context.read<ApiClient>(),
          type: type, amount: a, reason: r);
    } catch (e) {
      if (mounted) await _error(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// "Short by 10.00", "Over by 5.00" or "Matches exactly".
  String _differenceText(AppLocalizations l10n, double diff) {
    if (diff.abs() < 0.005) return l10n.shiftMatch;
    return diff < 0
        ? l10n.shiftShort(formatMoney(-diff, _currency))
        : l10n.shiftOver(formatMoney(diff, _currency));
  }

  Future<void> _close(Shift s) async {
    final l10n = AppLocalizations.of(context)!;
    final counted = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setInner) {
        final c = PosColors.of(ctx);
        final value = _parse(counted.text);
        final diff = value == null ? null : value - s.expectedCash;
        final diffColor = diff == null
            ? c.ink2
            : diff.abs() < 0.005
                ? c.good
                : c.bad;
        return AlertDialog(
          title: Text(l10n.shiftCloseButton),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.shiftConfirmClose,
                    style: TextStyle(color: c.ink2, fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: counted,
                  autofocus: true,
                  onChanged: (_) => setInner(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l10n.shiftCountedCash),
                ),
                const SizedBox(height: 12),
                _row(l10n.shiftExpected, formatMoney(s.expectedCash, _currency)),
                _row(l10n.shiftCounted,
                    value == null ? '—' : formatMoney(value, _currency)),
                const Divider(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: diff == null
                        ? c.sheet2
                        : diff.abs() < 0.005
                            ? c.goodBg
                            : c.badBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(children: [
                    Expanded(
                        child: Text(l10n.shiftDifference,
                            style: TextStyle(
                                color: diffColor,
                                fontWeight: FontWeight.w600))),
                    Text(diff == null ? '—' : _differenceText(l10n, diff),
                        style: TextStyle(
                            color: diffColor, fontWeight: FontWeight.w800)),
                  ]),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  maxLength: 500,
                  decoration: InputDecoration(labelText: l10n.shiftNote),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.commonCancel)),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.bad),
                onPressed: value == null || value < 0
                    ? null
                    : () => Navigator.of(ctx).pop(true),
                child: Text(l10n.shiftCloseButton)),
          ],
        );
      }),
    );
    final c = _parse(counted.text);
    final n = note.text;
    counted.dispose();
    note.dispose();
    if (ok != true || !mounted) return;
    if (c == null || c < 0) {
      await _error(l10n.shiftInvalidAmount);
      return;
    }
    setState(() => _busy = true);
    try {
      final closed = await shiftService.close(context.read<ApiClient>(),
          countedCash: c, note: n);
      if (mounted) setState(() => _closed = closed);
    } catch (e) {
      if (mounted) await _error(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---- Building blocks --------------------------------------------------

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    final c = PosColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color: bold ? c.ink : c.ink2,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500))),
        Text(value,
            style: TextStyle(
                color: color ?? c.ink,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
      ]),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
            padding: padding ?? const EdgeInsets.all(20), child: child),
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Brand.display(context, size: 16)),
      );

  /// A small centred card for the one-message states.
  Widget _centred(Widget child) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _card(padding: const EdgeInsets.all(28), child: child),
          ),
        ),
      );

  String _time(String? iso) {
    final at = DateTime.tryParse(iso ?? '')?.toLocal();
    return at == null ? '' : TimeOfDay.fromDateTime(at).format(context);
  }

  // ---- States -----------------------------------------------------------

  Widget _openForm(AppLocalizations l10n) {
    final c = PosColors.of(context);
    final who = [
      authService.displayNameIn(Localizations.localeOf(context).languageCode) ??
          '',
      terminalLabel(l10n),
    ].where((s) => s.isNotEmpty).join(' · ');
    return _centred(Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: c.goodBg,
          child: Icon(Icons.point_of_sale, size: 30, color: c.good),
        ),
        const SizedBox(height: 14),
        Text(l10n.shiftOpenTitle,
            textAlign: TextAlign.center,
            style: Brand.display(context, size: 22)),
        const SizedBox(height: 4),
        Text(l10n.shiftNoneOpen,
            textAlign: TextAlign.center, style: TextStyle(color: c.ink2)),
        if (who.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(who,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.ink3, fontSize: 13)),
        ],
        const SizedBox(height: 22),
        TextField(
          controller: _float,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: Brand.display(context, size: 20),
          decoration: InputDecoration(
            labelText: l10n.shiftOpeningFloat,
            suffixText: currencySymbol(_currency),
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _busy ? null : _open(),
        ),
        const SizedBox(height: 10),
        Row(children: [
          for (final q in _quickFloats) ...[
            if (q != _quickFloats.first) const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _float.text = '$q'),
                child: Text('$q'),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          onPressed: _busy ? null : _open,
          icon: const Icon(Icons.lock_open),
          label: Text(l10n.shiftOpenButton,
              style: const TextStyle(fontSize: 16)),
        ),
      ],
    ));
  }

  Widget _drawerCard(AppLocalizations l10n, Shift s) {
    final c = PosColors.of(context);
    final opened = DateTime.tryParse(s.openedAt ?? '')?.toLocal();
    final open = opened == null ? null : DateTime.now().difference(opened);
    final sales = _salesFor == s.id ? _sales : null;
    final salesTotal = sales?.fold<double>(0, (t, o) => t + o.total);
    // Everything paid that was not cash (split sales count their card part).
    final cardSales =
        salesTotal == null ? null : (salesTotal - s.cashSales).clamp(0, 1e12);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
              // The shift is this cashier's own: their name in the screen's
              // language.
              l10n.shiftOpenedBy(authService.displayNameIn(
                      Localizations.localeOf(context).languageCode) ??
                  s.cashierName ??
                  '—'),
              style: Brand.display(context, size: 16)),
          if (opened != null) ...[
            const SizedBox(height: 2),
            Text(
                l10n.shiftOpenedAt(
                    TimeOfDay.fromDateTime(opened).format(context),
                    l10n.shiftDuration(
                        open!.inHours, open.inMinutes.remainder(60))),
                style: TextStyle(color: c.ink2, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: c.sheet2, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.shiftExpected,
                    style: TextStyle(color: c.ink2, fontSize: 13)),
                const SizedBox(height: 4),
                Text(formatMoney(s.expectedCash, _currency),
                    style: Brand.display(context, size: 34)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _row(l10n.shiftOpeningFloat, formatMoney(s.openingFloat, _currency)),
          _row(l10n.shiftCashSales, formatMoney(s.cashSales, _currency)),
          _row(l10n.shiftRefunds, formatMoney(-s.cashRefunds, _currency)),
          _row(l10n.shiftPaidIn, formatMoney(s.paidIn, _currency)),
          _row(l10n.shiftPaidOut, formatMoney(-s.paidOut, _currency)),
          if (sales != null) ...[
            const Divider(height: 20),
            _row(l10n.shiftCardSales,
                formatMoney(cardSales!.toDouble(), _currency)),
            _row(l10n.shiftSalesCount, '${sales.length}'),
          ],
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48)),
                    onPressed: _busy ? null : () => _movement('PAID_IN'),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.shiftCashIn))),
            const SizedBox(width: 12),
            Expanded(
                child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48)),
                    onPressed: _busy ? null : () => _movement('PAID_OUT'),
                    icon: const Icon(Icons.remove),
                    label: Text(l10n.shiftCashOut))),
          ]),
          const SizedBox(height: 12),
          FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: c.bad, minimumSize: const Size(0, 52)),
              onPressed: _busy ? null : () => _close(s),
              icon: const Icon(Icons.lock_outline),
              label: Text(l10n.shiftCloseButton)),
        ],
      ),
    );
  }

  Widget _activityCard(AppLocalizations l10n, Shift s,
      {required bool scrolls}) {
    final c = PosColors.of(context);
    final sales = _salesFor == s.id ? _sales : null;

    Widget line(
            {required String time,
            required String title,
            String? subtitle,
            required String amount,
            Color? amountColor,
            IconData? icon,
            Color? iconColor}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            SizedBox(
                width: 72,
                child: Text(time,
                    style: TextStyle(color: c.ink3, fontSize: 12))),
            if (icon != null) ...[
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: c.ink, fontWeight: FontWeight.w600)),
                  if (subtitle != null && subtitle.isNotEmpty)
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.ink2, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(amount,
                style: TextStyle(
                    color: amountColor ?? c.ink,
                    fontWeight: FontWeight.w700)),
          ]),
        );

    Widget empty(String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(text, style: TextStyle(color: c.ink3)),
        );

    final children = <Widget>[
      _title(l10n.shiftMovementsTitle),
      if (s.movements.isEmpty)
        empty(l10n.shiftNoMovements)
      else
        for (final m in s.movements.reversed)
          line(
            time: _time(m.at),
            icon: m.isIn ? Icons.add_circle_outline : Icons.remove_circle_outline,
            iconColor: m.isIn ? c.good : c.bad,
            title: m.isIn ? l10n.shiftPaidIn : l10n.shiftPaidOut,
            subtitle: m.reason,
            amount: formatMoney(m.isIn ? m.amount : -m.amount, _currency),
            amountColor: m.isIn ? c.good : c.bad,
          ),
      if (!(_salesUnavailable && sales == null)) ...[
      const Divider(height: 28),
      _title(l10n.shiftSalesTitle),
      if (sales == null)
        const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
                child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2))))
      else if (sales.isEmpty)
        empty(l10n.shiftNoSales)
      else
        for (final o in sales.take(10))
          line(
            time: o.createdAt == null
                ? ''
                : TimeOfDay.fromDateTime(o.createdAt!).format(context),
            title: o.displayId != null
                ? '#${o.displayId}'
                : (o.orderReference ?? o.orderId.substring(0, 8)),
            subtitle: paymentProvidersLabel(o.paymentMethods, l10n),
            amount: formatMoney(o.total, o.currency ?? _currency),
          ),
      ],
    ];

    return _card(
      child: scrolls
          ? ListView(children: children)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children),
    );
  }

  Widget _body(AppLocalizations l10n) {
    final c = PosColors.of(context);
    if (!shiftService.allowed) {
      return _centred(
          Text(l10n.shiftNoPermission, textAlign: TextAlign.center));
    }

    final closed = _closed;
    if (closed != null) {
      final diff = closed.variance ?? 0;
      final good = diff.abs() < 0.005;
      return _centred(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.shiftClosedTitle,
              textAlign: TextAlign.center,
              style: Brand.display(context, size: 22)),
          const SizedBox(height: 16),
          _row(l10n.shiftExpected, formatMoney(closed.expectedCash, _currency)),
          _row(l10n.shiftCounted,
              formatMoney(closed.countedCash ?? 0, _currency)),
          const Divider(),
          Text(_differenceText(l10n, diff),
              textAlign: TextAlign.center,
              style: Brand.display(context,
                  size: 20, color: good ? c.good : c.bad)),
          const SizedBox(height: 24),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.shiftDone)),
        ],
      ));
    }

    final status = shiftService.status;
    if (status == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!status.open) return _openForm(l10n);

    final s = status.shift!;
    if (!status.mine) {
      return _centred(Text(l10n.shiftOtherCashier(s.cashierName ?? '—'),
          textAlign: TextAlign.center));
    }

    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth >= 900) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: SingleChildScrollView(child: _drawerCard(l10n, s)),
              ),
              const SizedBox(width: 20),
              Expanded(
                  flex: 6, child: _activityCard(l10n, s, scrolls: true)),
            ],
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _drawerCard(l10n, s),
          const SizedBox(height: 16),
          _activityCard(l10n, s, scrolls: false),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shiftTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: shiftService,
          builder: (context, _) => _body(l10n),
        ),
      ),
    );
  }
}
