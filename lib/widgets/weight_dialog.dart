import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../utils/quantity.dart';

/// Asks the cashier for the weight of an item sold by weight, in kilograms
/// (up to three decimals). Returns the weight, or null if cancelled.
/// [initial] pre-fills the field when changing a weight already in the cart.
Future<double?> showWeightDialog(
  BuildContext context, {
  required String productName,
  double? initial,
  String? priceNote,
}) {
  return showDialog<double>(
    context: context,
    builder: (ctx) => _WeightDialog(
        productName: productName, initial: initial, priceNote: priceNote),
  );
}

class _WeightDialog extends StatefulWidget {
  final String productName;
  final double? initial;
  final String? priceNote;
  const _WeightDialog(
      {required this.productName, this.initial, this.priceNote});

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late final TextEditingController _c = TextEditingController(
      text: widget.initial == null ? '' : formatQuantity(widget.initial!));
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final v = parseWeight(_c.text);
    if (v == null) {
      setState(() => _error = AppLocalizations.of(context)!.weightInvalid);
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.weightTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.productName,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (widget.priceNote != null)
            Text(widget.priceNote!,
                style: TextStyle(
                    fontSize: 12, color: Theme.of(context).colorScheme.outline)),
          const SizedBox(height: 12),
          TextField(
            controller: _c,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              suffixText: l10n.weightUnit,
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.saleAddCode)),
      ],
    );
  }
}
