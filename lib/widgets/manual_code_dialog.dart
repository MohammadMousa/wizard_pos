import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';

/// Asks the cashier to type a barcode by hand (a damaged label, or no
/// scanner). Returns the entered code, or null if cancelled.
Future<String?> showManualCodeDialog(
  BuildContext context, {
  required String title,
}) {
  final controller = TextEditingController();
  final l10n = AppLocalizations.of(context)!;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.text,
        decoration: InputDecoration(hintText: l10n.saleEnterBarcode),
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          child: Text(l10n.saleAddCode),
        ),
      ],
    ),
  );
}
