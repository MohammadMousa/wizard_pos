import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/product_images.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/order.dart';
import '../models/today_order.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/store_config_service.dart';
import '../theme/brand.dart';
import '../utils/locale_name.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import 'product_image.dart';

/// One of today's orders in full: its lines with photos, its totals and what
/// the cashier can do with it (print it again, return items).
class OrderDetailPane extends StatefulWidget {
  final TodayOrder order;
  final void Function(bool receipt)? onPrint;
  /// Null hides the button (unpaid order, or no permission to return).
  final VoidCallback? onReturn;

  const OrderDetailPane(
      {super.key, required this.order, this.onPrint, this.onReturn});

  @override
  State<OrderDetailPane> createState() => _OrderDetailPaneState();
}

class _OrderDetailPaneState extends State<OrderDetailPane> {
  WahaOrder? _order;
  Map<int, int?> _images = const {};
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _failed = false;
      _order = null;
    });
    try {
      final o = await context.read<ApiClient>().getOrder(widget.order.orderId,
          token: authService.isLoggedIn ? authService.token : null);
      if (!mounted) return;
      setState(() => _order = o);
      final images = await ProductImages.instance.lookUp(
          context.read<ApiClient>(), [for (final l in o.items) l.productId],
          token: authService.token);
      if (mounted) setState(() => _images = images);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = PosColors.of(context);
    final o = _order;
    if (_failed) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l10n.ordersLoadFailed, style: TextStyle(color: c.ink2)),
          const SizedBox(height: 8),
          TextButton(onPressed: _load, child: Text(l10n.ordersRefresh)),
        ]),
      );
    }
    if (o == null) return const Center(child: CircularProgressIndicator());

    final lang = localeService.locale.languageCode;
    final currency = o.currency ?? widget.order.currency;
    final head = widget.order;
    final number = head.displayId != null
        ? '#${head.displayId}'
        : (head.orderReference ?? head.orderId.substring(0, 8));
    final offerDiscount = o.discountAmount - (o.coupon?.discountAmount ?? 0);

    Widget sumRow(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(
                child: Text(label,
                    style: TextStyle(
                        color: bold ? c.ink : c.ink2,
                        fontWeight: bold ? FontWeight.w700 : null))),
            Text(value,
                style: bold
                    ? Brand.display(context, size: 18)
                    : TextStyle(color: c.ink)),
          ]),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.start,
              style: Brand.display(context, size: 20)),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            itemCount: o.items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final line = o.items[i];
              final name = localeName(line.name, lang);
              final net = line.lineTotal - line.discountAmount;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  ProductImage(
                    imageResourceId: _images[line.productId],
                    width: 48,
                    height: 48,
                    borderRadius: BorderRadius.circular(10),
                    label: name,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: c.ink)),
                        const SizedBox(height: 2),
                        Text(
                            l10n.ordersQtyAt(formatQuantity(line.quantity),
                                formatMoney(line.unitPrice, currency)),
                            style: TextStyle(fontSize: 12, color: c.ink3)),
                        if (line.offer != null) ...[
                          const SizedBox(height: 2),
                          Text(
                              offerLabel(
                                  line.offer!.name, lang, l10n.cartOffer,
                                  nameAr: line.offer!.nameAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: c.good,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (line.discountAmount > 0)
                        Text(formatMoney(line.lineTotal, currency),
                            style: TextStyle(
                                fontSize: 12,
                                color: c.ink3,
                                decoration: TextDecoration.lineThrough)),
                      Text(formatMoney(net, currency),
                          style: Brand.display(context, size: 15)),
                    ],
                  ),
                ]),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
          child: Column(children: [
            if (offerDiscount > 0.004)
              sumRow(l10n.cartDiscount, formatMoney(-offerDiscount, currency)),
            if (o.coupon != null)
              sumRow('${l10n.couponRowLabel} (${o.coupon!.code})',
                  formatMoney(-o.coupon!.discountAmount, currency)),
            if (storeConfigService.vatEnabled) ...[
              sumRow(l10n.cartSubtotal, formatMoney(o.subtotal, currency)),
              sumRow(l10n.cartTax, formatMoney(o.tax, currency)),
            ],
            sumRow(l10n.cartTotal, formatMoney(o.total, currency), bold: true),
          ]),
        ),
        if (widget.onPrint != null || widget.onReturn != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                if (widget.onPrint != null) ...[
                  OutlinedButton.icon(
                    onPressed: () => widget.onPrint!(false),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(l10n.ordersPrintInvoice),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => widget.onPrint!(true),
                    icon: const Icon(Icons.print_outlined),
                    label: Text(l10n.ordersPrintReceipt),
                  ),
                ],
                if (widget.onReturn != null)
                  FilledButton.icon(
                    onPressed: widget.onReturn,
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(l10n.ordersReturnItems),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

