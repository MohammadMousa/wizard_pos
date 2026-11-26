import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/today_order.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/permission_service.dart';
import '../theme/brand.dart';
import '../utils/money.dart';

/// Today's sales of this till (or, with the permission, of the whole
/// branch), newest first. A paid one can be printed again.
class TodayOrdersScreen extends StatefulWidget {
  const TodayOrdersScreen({super.key});

  @override
  State<TodayOrdersScreen> createState() => _TodayOrdersScreenState();
}

class _TodayOrdersScreenState extends State<TodayOrdersScreen> {
  static const _pageSize = 30;

  final List<TodayOrder> _orders = [];
  int _total = 0;
  int _page = 0;
  bool _wholeBranch = false;
  bool _loading = false;
  bool _failed = false;
  // Bumped on every reload so a slow, older reply cannot mix in.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() {
    setState(() {
      _orders.clear();
      _total = 0;
      _page = 0;
    });
    return _load(++_generation);
  }

  Future<void> _load(int generation) async {
    final token = authService.token;
    if (token == null) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final result = await context.read<ApiClient>().getTodayOrders(token,
          wholeBranch: _wholeBranch, page: _page, size: _pageSize);
      if (!mounted || generation != _generation) return;
      setState(() {
        _orders.addAll(result.items);
        _total = result.totalCount;
        _page++;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _openDocument(TodayOrder order, {required bool receipt}) {
    final lang = localeService.locale.languageCode;
    final path = '/api/invoices/${order.orderId}${receipt ? '/receipt' : ''}';
    launchUrl(Uri.parse('${AppConfig.apiBaseUrl}$path?toolbar=1&lang=$lang'),
        webOnlyWindowName: '_blank');
  }

  String _status(AppLocalizations l10n, String status) => switch (status) {
        'PAID' => l10n.orderStatusPaid,
        'CREATED' => l10n.orderStatusUnpaid,
        'CANCELLED' => l10n.orderStatusCancelled,
        'FAILED' => l10n.orderStatusFailed,
        _ => status,
      };

  Widget _tile(AppLocalizations l10n, TodayOrder o) {
    final c = PosColors.of(context);
    final paid = o.status == 'PAID';
    final time = o.createdAt == null
        ? ''
        : TimeOfDay.fromDateTime(o.createdAt!).format(context);
    final number = o.displayId != null
        ? '#${o.displayId}'
        : (o.orderReference ?? o.orderId.substring(0, 8));
    final details = [
      time,
      if (o.paymentMethods.isNotEmpty)
        [
          // The server names providers: "cash", "stripe", ...
          for (final m in o.paymentMethods)
            m.toLowerCase() == 'cash'
                ? l10n.ordersCash
                : '${m[0].toUpperCase()}${m.substring(1)}'
        ].join(' + '),
      if (o.cashierName != null) o.cashierName!,
      if ((o.customerName ?? '').isNotEmpty) o.customerName!,
    ].where((x) => x.isNotEmpty).join(' · ');

    Widget chip(String text, Color fg, Color bg) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(99)),
          child: Text(text,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(number,
                          textDirection: TextDirection.ltr,
                          style: Brand.display(context, size: 16)),
                      chip(_status(l10n, o.status), paid ? c.good : c.ink2,
                          paid ? c.goodBg : c.sheet2),
                      if (o.returned) chip(l10n.orderReturned, c.bad, c.badBg),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(details,
                      style: TextStyle(fontSize: 12, color: c.ink2)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(formatMoney(o.total, o.currency),
                style: Brand.display(context, size: 16)),
            if (paid)
              PopupMenuButton<bool>(
                tooltip: l10n.orderPrint,
                icon: const Icon(Icons.print_outlined),
                onSelected: (receipt) => _openDocument(o, receipt: receipt),
                itemBuilder: (_) => [
                  PopupMenuItem(value: true, child: Text(l10n.orderReceipt)),
                  PopupMenuItem(value: false, child: Text(l10n.orderInvoice)),
                ],
              )
            else
              const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = PosColors.of(context);
    final more = _orders.length < _total;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.topTodayOrders),
        actions: [
          IconButton(
              tooltip: l10n.ordersRefresh,
              icon: const Icon(Icons.refresh),
              onPressed: _loading ? null : _reload),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              if (permissionService.can('VIEW_ALL_ORDERS'))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                          value: false, label: Text(l10n.ordersThisTill)),
                      ButtonSegment(
                          value: true, label: Text(l10n.ordersBranch)),
                    ],
                    selected: {_wholeBranch},
                    onSelectionChanged: (v) {
                      _wholeBranch = v.first;
                      _reload();
                    },
                  ),
                ),
              Expanded(
                child: _orders.isEmpty
                    ? Center(
                        child: _loading
                            ? const CircularProgressIndicator()
                            : Text(
                                _failed
                                    ? l10n.ordersOutOfReach
                                    : l10n.ordersNone,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: c.ink2)),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final o in _orders) _tile(l10n, o),
                          if (_failed)
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(l10n.ordersOutOfReach,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: c.bad)),
                            ),
                          if (more)
                            Center(
                              child: TextButton(
                                onPressed: _loading
                                    ? null
                                    : () => _load(_generation),
                                child: Text(l10n.ordersMore),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
