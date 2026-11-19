import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../utils/cash.dart';
import '../utils/money.dart';

/// Asks how much cash the customer handed over and shows the change live.
/// Returns the amount received, or null if cancelled. The server validates
/// the amount and works out the change; this is only to help the cashier.
Future<double?> showCashPaymentDialog(
  BuildContext context, {
  required double total,
  required String? currency,
}) {
  return showDialog<double>(
    context: context,
    builder: (ctx) => _CashDialog(total: total, currency: currency),
  );
}

class _CashDialog extends StatefulWidget {
  final double total;
  final String? currency;
  const _CashDialog({required this.total, required this.currency});

  @override
  State<_CashDialog> createState() => _CashDialogState();
}

class _CashDialogState extends State<_CashDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.total.toStringAsFixed(2));

  @override
  void initState() {
    super.initState();
    _controller.selection =
        TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _tendered =>
      double.tryParse(_controller.text.trim().replaceAll(',', '.'));

  double? get _change {
    final t = _tendered;
    return t == null ? null : changeFor(t, widget.total);
  }

  void _setAmount(double v) {
    setState(() => _controller.text = v.toStringAsFixed(2));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final change = _change;
    final ok = change != null;

    return AlertDialog(
      title: Text(l10n.cashTitle),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(l10n.cashTotalDue),
                const Spacer(),
                Text(formatMoney(widget.total, widget.currency),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (ok) Navigator.of(context).pop(_tendered);
              },
              decoration: InputDecoration(
                labelText: l10n.cashReceived,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in cashQuickAmounts(widget.total))
                  OutlinedButton(
                    onPressed: () => _setAmount(a),
                    child: Text(a == roundMoney(widget.total)
                        ? l10n.cashExact
                        : a.toStringAsFixed(a == a.roundToDouble() ? 0 : 2)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(l10n.cashChange),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  ok
                      ? formatMoney(change, widget.currency)
                      : l10n.cashShort,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: ok ? Colors.green.shade800 : scheme.error,
                  ),
                )),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel)),
        FilledButton(
          onPressed: ok ? () => Navigator.of(context).pop(_tendered) : null,
          child: Text(l10n.cashConfirm),
        ),
      ],
    );
  }
}
