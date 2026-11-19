import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/shift.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../state/auth_service.dart';
import '../state/shift_service.dart';
import '../state/store_config_service.dart';
import '../utils/money.dart';

/// The cash drawer of this terminal: open a shift with the opening cash, put
/// cash in or take it out with a reason, and close it by counting the drawer.
/// The backend works out what the drawer should hold and stores the
/// difference; nothing here is calculated on the device.
class ShiftScreen extends StatefulWidget {
  /// Tests only: start on the result page of an already closed shift.
  @visibleForTesting
  final Shift? closedForTest;

  const ShiftScreen({super.key, this.closedForTest});

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  final _float = TextEditingController(text: '0');
  bool _busy = false;
  late Shift? _closed = widget.closedForTest; // the shift just closed

  // One reference per "open shift" attempt, so a retry after a network
  // failure gives back the same shift instead of opening a second one.
  late String _clientRef = _newRef();

  static String _newRef() =>
      's${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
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

  Future<void> _close() async {
    final l10n = AppLocalizations.of(context)!;
    final counted = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.shiftCloseButton),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: counted,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.shiftCountedCash),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: note,
              maxLength: 500,
              decoration: InputDecoration(labelText: l10n.shiftNote),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.shiftCloseButton)),
        ],
      ),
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

  Widget _row(String label, double v, {bool bold = false}) {
    final style =
        TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(label, style: style)),
        Directionality(
            textDirection: TextDirection.ltr,
            child: Text(formatMoney(v, _currency), style: style)),
      ]),
    );
  }

  Widget _body(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    if (!shiftService.allowed) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.shiftNoPermission, textAlign: TextAlign.center)));
    }

    final closed = _closed;
    if (closed != null) {
      final diff = closed.variance ?? 0;
      final diffText = diff == 0
          ? l10n.shiftMatch
          : diff < 0
              ? l10n.shiftShort(formatMoney(-diff, _currency))
              : l10n.shiftOver(formatMoney(diff, _currency));
      return ListView(padding: const EdgeInsets.all(20), children: [
        Text(l10n.shiftClosedTitle,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _row(l10n.shiftExpected, closed.expectedCash),
        _row(l10n.shiftCounted, closed.countedCash ?? 0),
        const Divider(),
        Text(diffText,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: diff == 0 ? Colors.green.shade800 : scheme.error)),
        const SizedBox(height: 24),
        FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.shiftDone)),
      ]);
    }

    final status = shiftService.status;
    if (status == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!status.open) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        Text(l10n.shiftNoneOpen, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        TextField(
          controller: _float,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: l10n.shiftOpeningFloat,
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _busy ? null : _open, child: Text(l10n.shiftOpenButton)),
      ]);
    }

    final s = status.shift!;
    if (!status.mine) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.shiftOtherCashier(s.cashierName ?? '—'),
                  textAlign: TextAlign.center)));
    }

    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(l10n.shiftOpenedBy(s.cashierName ?? authService.displayName ?? '—'),
          style: TextStyle(color: scheme.outline)),
      const SizedBox(height: 12),
      _row(l10n.shiftOpeningFloat, s.openingFloat),
      _row(l10n.shiftCashSales, s.cashSales),
      _row(l10n.shiftRefunds, s.cashRefunds),
      _row(l10n.shiftPaidIn, s.paidIn),
      _row(l10n.shiftPaidOut, s.paidOut),
      const Divider(),
      _row(l10n.shiftExpected, s.expectedCash, bold: true),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(
            child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _movement('PAID_IN'),
                icon: const Icon(Icons.add),
                label: Text(l10n.shiftCashIn))),
        const SizedBox(width: 12),
        Expanded(
            child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _movement('PAID_OUT'),
                icon: const Icon(Icons.remove),
                label: Text(l10n.shiftCashOut))),
      ]),
      if (s.movements.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(l10n.shiftMovementsTitle,
            style: Theme.of(context).textTheme.titleSmall),
        for (final m in s.movements)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(m.isIn ? Icons.add_circle_outline : Icons.remove_circle_outline,
                color: m.isIn ? Colors.green.shade700 : scheme.error),
            title: Text(m.reason),
            trailing: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(formatMoney(m.amount, _currency))),
          ),
      ],
      const SizedBox(height: 24),
      FilledButton(
          style: FilledButton.styleFrom(backgroundColor: scheme.error),
          onPressed: _busy ? null : _close,
          child: Text(l10n.shiftCloseButton)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shiftTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: shiftService,
              builder: (context, _) => _body(l10n),
            ),
          ),
        ),
      ),
    );
  }
}
