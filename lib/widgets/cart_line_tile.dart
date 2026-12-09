import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/cart_item.dart';
import '../models/product_unit.dart';
import '../models/quote.dart';
import '../state/locale_service.dart';
import '../state/store_config_service.dart';
import '../theme/brand.dart';
import '../utils/locale_name.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';

/// A line of the receipt: name and unit price with the line total beside
/// them, and under them a big stepper for the quantity. Prices come from the
/// last quote — never computed on-device. `line` is null until the first
/// quote lands (a background call — see OrderFlowController.scanBarcode), so
/// this renders a "calculating" placeholder rather than a blank price.
class CartLineTile extends StatelessWidget {
  final CartItem item;
  final QuoteLine? line;
  final String? currency;
  final ValueChanged<double> onQuantityChanged;
  final VoidCallback onRemove;
  final VoidCallback? onEditQuantity;
  final ValueChanged<ProductUnit?>? onUnitChanged;

  const CartLineTile({
    super.key,
    required this.item,
    required this.line,
    this.currency,
    required this.onQuantityChanged,
    required this.onRemove,
    this.onEditQuantity,
    this.onUnitChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    final unitPrice = line?.unitPrice;
    final lineTotal = line?.lineTotal;
    final discount = line?.discountAmount ?? 0.0;
    final hasDiscount = lineTotal != null && discount > 0;
    // Server-calculated: net = before-offer total minus the line's discount.
    final shownTotal = hasDiscount ? lineTotal - discount : lineTotal;
    final hasOffer = line?.offer != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localeName(item.name, localeService.locale.languageCode),
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unitPrice != null
                          ? '${formatMoney(unitPrice * (item.unit?.factor ?? 1), currency)} ${item.soldByWeight ? l10n.perKg : (item.unit?.displayNameIn(localeService.locale.languageCode) ?? l10n.perUnit)}${storeConfigService.vatEnabled ? ' · ${storeConfigService.pricesExcludeVat ? l10n.priceExcVat : l10n.priceIncVat}' : ''}'
                          : 'Calculating price…',
                      style: TextStyle(fontSize: 12, color: c.ink3),
                    ),
                    if (hasOffer) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.goodBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          offerLabel(line?.offer?.name,
                              localeService.locale.languageCode, l10n.cartOffer,
                              nameAr: line?.offer?.nameAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11,
                              color: c.good,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (hasDiscount)
                    Text(
                      formatMoney(lineTotal, currency),
                      style: TextStyle(
                        fontSize: 12,
                        color: c.ink3,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    shownTotal != null
                        ? formatMoney(shownTotal, currency)
                        : '—',
                    textAlign: TextAlign.end,
                    style: Brand.display(context, size: 16),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (item.soldByWeight)
                // Weighed goods: the weight is typed, there is no +/-.
                _StepButton(
                  width: 132,
                  onTap: onEditQuantity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.scale_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text(
                          '${formatQuantity(item.quantity)} ${l10n.weightUnit}',
                          style: Brand.display(context, size: 15)),
                    ],
                  ),
                )
              else ...[
                // − then + in both languages' reading order.
                _StepButton(
                  label: '−1',
                  onTap: () => onQuantityChanged(item.quantity - 1),
                  child: const Icon(Icons.remove, size: 20),
                ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onEditQuantity,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 40),
                    alignment: Alignment.center,
                    child: Text('${item.quantity.round()}',
                        style: Brand.display(context, size: 16)),
                  ),
                ),
                const SizedBox(width: 4),
                _StepButton(
                  label: '+1',
                  onTap: () => onQuantityChanged(item.quantity + 1),
                  child: const Icon(Icons.add, size: 20),
                ),
              ],
              if (item.units.isNotEmpty && onUnitChanged != null) ...[
                const SizedBox(width: 8),
                PopupMenuButton<int>(
                  tooltip: l10n.cartUnit,
                  onSelected: (id) => onUnitChanged!(
                      id == 0 ? null : item.units.firstWhere((u) => u.id == id)),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 0, child: Text(l10n.cartUnitPiece)),
                    for (final u in item.units)
                      PopupMenuItem(
                          value: u.id,
                          child: Text(
                              '${u.displayNameIn(localeService.locale.languageCode)} (×${formatQuantity(u.factor)})')),
                  ],
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: c.sheet2, borderRadius: BorderRadius.circular(12)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(item.unit?.displayNameIn(localeService.locale.languageCode) ??
                          l10n.cartUnitPiece),
                      const Icon(Icons.arrow_drop_down, size: 18),
                    ]),
                  ),
                ),
              ],
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: c.bad, minimumSize: const Size(44, 40)),
                onPressed: onRemove,
                child: Text(l10n.saleRemove),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double width;
  const _StepButton(
      {required this.child, required this.onTap, this.label, this.width = 48});

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.sheet2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(width: width, height: 40, child: Center(child: child)),
        ),
      ),
    );
  }
}
