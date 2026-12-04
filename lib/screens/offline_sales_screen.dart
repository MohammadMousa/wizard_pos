import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

import '../data/db/app_database.dart';
import '../data/offline_catalog.dart';
import '../l10n/generated/app_localizations.dart';
import '../utils/money.dart';

/// Sales made without a connection: the ones waiting to be sent and the ones
/// the server refused, with a button to send now or try a refused one again.
class OfflineSalesScreen extends StatefulWidget {
  const OfflineSalesScreen({super.key});

  @override
  State<OfflineSalesScreen> createState() => _OfflineSalesScreenState();
}

class _OfflineSalesScreenState extends State<OfflineSalesScreen> {
  List<LocalOrder> _rows = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!offlineCatalog.available) return;
    final db = offlineCatalog.db;
    final rows = await (db.select(db.localOrders)
          ..where((t) => t.syncState.isIn(['PENDING', 'DEAD']))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    if (mounted) setState(() => _rows = rows);
  }

  Future<void> _sendNow() async {
    setState(() => _busy = true);
    await offlineCatalog.pushNow(force: true);
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _retry(LocalOrder o) async {
    await offlineCatalog.push.retryDead(o.orderId);
    await _sendNow();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.offlineSalesTitle),
        actions: [
          TextButton.icon(
            onPressed: _busy ? null : _sendNow,
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(l10n.offlineSendNow),
          ),
        ],
      ),
      body: _rows.isEmpty
          ? Center(
              child: Text(l10n.offlineNone,
                  style: TextStyle(color: scheme.outline)))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final o = _rows[i];
                final dead = o.syncState == 'DEAD';
                return Card(
                  child: ListTile(
                    leading: Icon(
                        dead ? Icons.error_outline : Icons.schedule_send_outlined,
                        color: dead ? scheme.error : scheme.primary),
                    title: Text(
                        '${o.orderReference}  ·  ${formatMoneyText(o.totalAmount, o.currency)}'),
                    subtitle: Text(dead
                        ? '${l10n.offlineStateRefused}: ${o.lastErrorCode ?? ''}\n${l10n.offlineRefusedHint}'
                        : '${l10n.offlineStateWaiting}'
                            '${o.attempts > 0 ? ' (${o.attempts})' : ''}'),
                    isThreeLine: dead,
                    trailing: dead
                        ? TextButton(
                            onPressed: _busy ? null : () => _retry(o),
                            child: Text(l10n.offlineTryAgain))
                        : null,
                  ),
                );
              },
            ),
    );
  }
}
