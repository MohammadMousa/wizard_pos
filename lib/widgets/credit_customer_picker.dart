import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/credit_customer.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../utils/money.dart';

/// Finds the customer a sale goes on account to. Returns null when closed.
Future<CreditCustomer?> showCreditCustomerPicker(BuildContext context,
    {String? currency}) {
  return showDialog<CreditCustomer>(
    context: context,
    builder: (_) => _CreditCustomerPicker(currency: currency),
  );
}

String creditCustomerName(CreditCustomer c, String lang) =>
    c.displayNameIn(lang);

class _CreditCustomerPicker extends StatefulWidget {
  final String? currency;
  const _CreditCustomerPicker({this.currency});

  @override
  State<_CreditCustomerPicker> createState() => _CreditCustomerPickerState();
}

class _CreditCustomerPickerState extends State<_CreditCustomerPicker> {
  final _q = TextEditingController();
  Timer? _debounce;
  int _generation = 0;
  List<CreditCustomer> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      _generation++;
      setState(() {
        _results = [];
        _loading = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    final gen = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<ApiClient>().searchCreditCustomers(q,
          token: authService.isLoggedIn ? authService.token : null);
      if (mounted && gen == _generation) setState(() => _results = list);
    } catch (e) {
      if (mounted && gen == _generation) {
        setState(() {
          _results = [];
          _error = e.toString();
        });
      }
    } finally {
      if (mounted && gen == _generation) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = localeService.locale.languageCode;
    return AlertDialog(
      title: Text(l10n.creditPickTitle),
      content: SizedBox(
        width: 420,
        height: 360,
        child: Column(children: [
          TextField(
            controller: _q,
            autofocus: true,
            onChanged: _onChanged,
            decoration: InputDecoration(
                hintText: l10n.creditSearchHint,
                prefixIcon: const Icon(Icons.search)),
          ),
          const SizedBox(height: 8),
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                        _error ??
                            (_q.text.trim().length < 2
                                ? l10n.customerTypeMore
                                : l10n.customerNoMatch),
                        textAlign: TextAlign.center))
                : ListView(children: [
                    for (final c in _results)
                      ListTile(
                        enabled: c.canBuyOnAccount,
                        title: Text(creditCustomerName(c, lang)),
                        subtitle: Text([
                          if ((c.phone ?? '').isNotEmpty) c.phone!,
                          c.available == null
                              ? l10n.creditNoLimit
                              : '${l10n.creditAvailable}: ${formatMoney(c.available!, widget.currency)}',
                        ].join('  ·  ')),
                        trailing: c.owed > 0
                            ? Text(
                                '${l10n.creditOwes} ${formatMoney(c.owed, widget.currency)}')
                            : null,
                        onTap: () => Navigator.of(context).pop(c),
                      ),
                  ]),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel)),
      ],
    );
  }
}
