import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/today_order.dart';
import '../router/app_router.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/permission_service.dart';
import '../theme/brand.dart';
import '../utils/money.dart';
import '../utils/payment_label.dart';
import '../widgets/order_detail_pane.dart';

/// Today's sales of this till (or, with the permission, of the whole
/// branch), newest first. On a wide screen the chosen order shows on the
/// right with its items, printing and returns; on a narrow one it opens
/// as its own page.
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
  TodayOrder? _selected; // shown in the right pane on wide screens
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
      _selected = null;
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
        _selected ??= _orders.isEmpty ? null : _orders.first;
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

  bool _canReturn(TodayOrder o) =>
      o.status == 'PAID' && permissionService.can('CREATE_RETURNS');

  /// Opens the returns screen with this order, then shows fresh rows (the
  /// order may now be marked returned).
  Future<void> _return(TodayOrder o) async {
    await Navigator.of(context).pushNamed(Routes.returns, arguments: o.orderId);
    if (mounted) _reload();
  }

  Widget _detail(TodayOrder o) => OrderDetailPane(
        key: ValueKey(o.orderId),
        order: o,
        onPrint: o.status == 'PAID'
            ? (receipt) => _openDocument(o, receipt: receipt)
            : null,
        onReturn: _canReturn(o) ? () => _return(o) : null,
      );

  void _openOnItsOwn(TodayOrder o) {
    final l10n = AppLocalizations.of(context)!;
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => Scaffold(
              appBar: AppBar(title: Text(l10n.topTodayOrders)),
              body: _detail(o),
            )));
  }

  Widget _tile(AppLocalizations l10n, TodayOrder o, {required bool wide}) {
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
        // The server names providers: "cash", "terminal", "stripe", ...
        paymentProvidersLabel(o.paymentMethods, l10n),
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

    final selected = wide && _selected?.orderId == o.orderId;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: selected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: c.saffron, width: 2))
          : null,
      child: InkWell(
        onTap: () => wide ? setState(() => _selected = o) : _openOnItsOwn(o),
        child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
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
            if (!wide) ...[
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: c.ink3),
            ],
          ],
        ),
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
      body: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final list = Column(
          children: [
            if (permissionService.can('VIEW_ALL_ORDERS'))
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                        value: false, label: Text(l10n.ordersThisTill)),
                    ButtonSegment(value: true, label: Text(l10n.ordersBranch)),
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
                              _failed ? l10n.ordersOutOfReach : l10n.ordersNone,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.ink2)),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        for (final o in _orders) _tile(l10n, o, wide: wide),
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
                              onPressed:
                                  _loading ? null : () => _load(_generation),
                              child: Text(l10n.ordersMore),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        );
        if (!wide) {
          return Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760), child: list),
          );
        }
        final picked = _selected;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: (box.maxWidth * 0.4).clamp(360.0, 520.0), child: list),
            VerticalDivider(width: 1, color: c.rule),
            Expanded(
              child: picked == null
                  ? Center(
                      child: Text(l10n.ordersPickOne,
                          style: TextStyle(color: c.ink2)))
                  : _detail(picked),
            ),
          ],
        );
      }),
    );
  }
}
