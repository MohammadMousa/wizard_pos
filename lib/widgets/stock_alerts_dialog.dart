import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/stock_alerts.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../utils/quantity.dart';

/// Low stock and expiring batches, for the cashier to see at a glance.
Future<void> showStockAlertsDialog(BuildContext context) => showDialog<void>(
    context: context, builder: (_) => const _StockAlertsDialog());

class _StockAlertsDialog extends StatefulWidget {
  const _StockAlertsDialog();
  @override
  State<_StockAlertsDialog> createState() => _StockAlertsDialogState();
}

class _StockAlertsDialogState extends State<_StockAlertsDialog> {
  List<LowStockItem>? _low;
  List<ExpiringBatch>? _batches;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    final lang = localeService.locale.languageCode;
    final token = authService.isLoggedIn ? authService.token : null;
    try {
      final low = await api.getLowStock(lang, token: token);
      final batches = await api.getExpiringBatches(lang, token: token);
      if (mounted) {
        setState(() {
          _low = low;
          _batches = batches;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final loaded = _low != null && _batches != null;
    return AlertDialog(
      title: Text(l10n.stockAlertsTitle),
      content: SizedBox(
        width: 460,
        height: 420,
        child: _error != null
            ? Center(child: Text(_error!))
            : !loaded
                ? const Center(child: CircularProgressIndicator())
                : (_low!.isEmpty && _batches!.isEmpty)
                    ? Center(child: Text(l10n.stockAlertsNone))
                    : ListView(children: [
                        if (_batches!.isNotEmpty) ...[
                          _head(l10n.stockExpiry, scheme),
                          for (final b in _batches!)
                            ListTile(
                              dense: true,
                              leading: Icon(
                                  b.expired
                                      ? Icons.error_outline
                                      : Icons.schedule,
                                  color: b.expired ? scheme.error : scheme.tertiary),
                              title: Text(b.name),
                              subtitle: Text([
                                if (b.batchNo != null) b.batchNo!,
                                if (b.expiryDate != null) b.expiryDate!,
                                '× ${formatQuantity(b.quantity)}',
                              ].join('  ·  ')),
                              trailing: Text(b.expired
                                  ? l10n.stockExpired
                                  : l10n.stockDaysLeft(b.daysLeft ?? 0)),
                            ),
                        ],
                        if (_low!.isNotEmpty) ...[
                          _head(l10n.stockLow, scheme),
                          for (final i in _low!)
                            ListTile(
                              dense: true,
                              leading: Icon(Icons.inventory_2_outlined,
                                  color: scheme.tertiary),
                              title: Text(i.name),
                              trailing: Text(
                                  '${formatQuantity(i.quantity)} / ${formatQuantity(i.minStock)}'),
                            ),
                        ],
                      ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.terminalClose)),
      ],
    );
  }

  Widget _head(String t, ColorScheme s) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
        child: Text(t,
            style: TextStyle(
                fontWeight: FontWeight.w800, fontSize: 12, color: s.outline)),
      );
}
