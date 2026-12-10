import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/store_config_service.dart';
import '../utils/locale_name.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';

/// What the customer takes instead: a product and how many.
class NewExchangeItem {
  final Product product;
  double quantity;
  NewExchangeItem(this.product, this.quantity);
}

/// Picks the new goods for an exchange. Returns the list, or null when closed.
Future<List<NewExchangeItem>?> showExchangeDialog(BuildContext context,
    {String? currency}) {
  return showDialog<List<NewExchangeItem>>(
      context: context, builder: (_) => _ExchangeDialog(currency: currency));
}

class _ExchangeDialog extends StatefulWidget {
  final String? currency;
  const _ExchangeDialog({this.currency});
  @override
  State<_ExchangeDialog> createState() => _ExchangeDialogState();
}

class _ExchangeDialogState extends State<_ExchangeDialog> {
  final _q = TextEditingController();
  Timer? _debounce;
  int _gen = 0;
  List<Product> _results = [];
  final List<NewExchangeItem> _items = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    final q = v.trim();
    if (q.length < 2) {
      _gen++;
      setState(() => _results = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context.read<ApiClient>().searchProducts(
          q: q,
          storeId: storeConfigService.storeId,
          size: 12,
          token: authService.isLoggedIn ? authService.token : null);
      if (mounted && gen == _gen) setState(() => _results = page.products);
    } catch (e) {
      if (mounted && gen == _gen) setState(() => _error = e.toString());
    } finally {
      if (mounted && gen == _gen) setState(() => _loading = false);
    }
  }

  void _add(Product p) {
    final i = _items.indexWhere((e) => e.product.id == p.id);
    setState(() {
      if (i >= 0) {
        _items[i].quantity = roundQuantity(_items[i].quantity + 1);
      } else {
        _items.add(NewExchangeItem(p, 1));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = localeService.locale.languageCode;
    return AlertDialog(
      title: Text(l10n.exchangePickTitle),
      content: SizedBox(
        width: 480,
        height: 440,
        child: Column(children: [
          TextField(
            controller: _q,
            autofocus: true,
            onChanged: _onChanged,
            decoration: InputDecoration(
                hintText: l10n.exchangeSearchHint,
                prefixIcon: const Icon(Icons.search)),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Text(_error!),
          SizedBox(
            height: 140,
            child: ListView(children: [
              for (final p in _results)
                ListTile(
                  dense: true,
                  title: Text(localeName(p.name, lang)),
                  trailing: Text(formatMoney(p.price, widget.currency)),
                  onTap: () => _add(p),
                ),
            ]),
          ),
          const Divider(),
          Expanded(
            child: _items.isEmpty
                ? Center(child: Text(l10n.exchangeNoItems))
                : ListView(children: [
                    for (final it in _items)
                      ListTile(
                        dense: true,
                        title: Text(localeName(it.product.name, lang)),
                        subtitle: Text(formatMoney(it.product.price, widget.currency)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                              icon: const Icon(Icons.remove),
                              onPressed: () => setState(() {
                                    it.quantity = roundQuantity(it.quantity - 1);
                                    if (it.quantity <= 0) _items.remove(it);
                                  })),
                          Text(formatQuantity(it.quantity)),
                          IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: () => setState(() =>
                                  it.quantity = roundQuantity(it.quantity + 1))),
                        ]),
                      ),
                  ]),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel)),
        FilledButton(
            onPressed: _items.isEmpty
                ? null
                : () => Navigator.of(context).pop(_items),
            child: Text(l10n.exchangeConfirm)),
      ],
    );
  }
}
