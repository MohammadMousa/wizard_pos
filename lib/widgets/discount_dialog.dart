import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/brand.dart';
import '../utils/quantity.dart';

/// What the cashier chose: a percent, or null to take the discount off.
class DiscountChoice {
  final double? percent;
  const DiscountChoice(this.percent);
}

/// Asks for a percent off the whole sale, up to the company's [max].
Future<DiscountChoice?> showDiscountDialog(BuildContext context,
    {required int max, double? current}) {
  return showDialog<DiscountChoice>(
    context: context,
    builder: (_) => _DiscountDialog(max: max, current: current),
  );
}

class _DiscountDialog extends StatefulWidget {
  final int max;
  final double? current;
  const _DiscountDialog({required this.max, required this.current});

  @override
  State<_DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends State<_DiscountDialog> {
  late final _entry = TextEditingController(
      text: widget.current == null ? '' : formatQuantity(widget.current!));
  String? _error;

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(_entry.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0 || v > widget.max) {
      setState(() => _error =
          AppLocalizations.of(context)!.discountInvalid('${widget.max}'));
      return;
    }
    Navigator.of(context).pop(DiscountChoice(v));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = PosColors.of(context);
    final quick = [5, 10, 15, 20].where((p) => p <= widget.max).toList();
    return AlertDialog(
      title: Text(l10n.discountTitle),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.discountLimit('${widget.max}'),
                style: TextStyle(color: c.ink2)),
            if (quick.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                for (final p in quick) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: EdgeInsets.zero,
                          foregroundColor: c.ink),
                      onPressed: () => Navigator.of(context)
                          .pop(DiscountChoice(p.toDouble())),
                      child: Text('$p%', textDirection: TextDirection.ltr),
                    ),
                  ),
                  if (p != quick.last) const SizedBox(width: 8),
                ],
              ]),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _entry,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                // Up to two decimals, as the server accepts.
                FilteringTextInputFormatter.allow(
                    RegExp(r'^\d{0,3}([.,]\d{0,2})?')),
              ],
              decoration: InputDecoration(
                  labelText: l10n.discountOther,
                  suffixText: '%',
                  errorText: _error),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.current != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: c.bad),
            onPressed: () =>
                Navigator.of(context).pop(const DiscountChoice(null)),
            child: Text(l10n.discountRemove),
          ),
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.couponApply)),
      ],
    );
  }
}
