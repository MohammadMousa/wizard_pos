import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/pos_user.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/store_config_service.dart';
import '../utils/money.dart';

/// Finds a customer (an ordinary user of the company) by name, phone or
/// username. Returns the chosen user, or null when closed.
Future<PosUser?> showCustomerPicker(BuildContext context) {
  return showDialog<PosUser>(
    context: context,
    builder: (_) => const _CustomerPicker(),
  );
}

class _CustomerPicker extends StatefulWidget {
  const _CustomerPicker();

  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  final _q = TextEditingController();
  Timer? _debounce;
  int _generation = 0;
  List<PosUser> _results = [];
  bool _loading = false;
  String? _error;
  bool _adding = false;
  bool _saving = false;
  String? _formError;
  String? _openUser;
  final Map<String, PosUserSummary?> _summaries = {};
  final _nName = TextEditingController();
  final _nPhone = TextEditingController();
  final _nEmail = TextEditingController();

  String? get _token => authService.isLoggedIn ? authService.token : null;

  Future<void> _save() async {
    final name = _nName.text.trim();
    final phone = _nPhone.text.trim();
    final email = _nEmail.text.trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (name.isEmpty || !(emailOk || digits.length >= 8)) {
      setState(() => _formError =
          AppLocalizations.of(context)!.customerContactHint);
      return;
    }
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final u = await context.read<ApiClient>().createPosUser(
          name: name,
          phone: phone,
          email: emailOk ? email : null,
          token: _token);
      if (mounted) Navigator.of(context).pop(u);
    } catch (e) {
      if (mounted) setState(() => _formError = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggle(PosUser u) async {
    if (_openUser == u.username) {
      setState(() => _openUser = null);
      return;
    }
    setState(() => _openUser = u.username);
    if (_summaries.containsKey(u.username)) return;
    try {
      final s = await context
          .read<ApiClient>()
          .getPosUserSummary(u.username, token: _token);
      if (mounted) setState(() => _summaries[u.username] = s);
    } catch (_) {
      if (mounted) setState(() => _summaries[u.username] = null);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    _nName.dispose();
    _nPhone.dispose();
    _nEmail.dispose();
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
      final list = await context.read<ApiClient>().searchPosUsers(q,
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
    final scheme = Theme.of(context).colorScheme;
    final searched = _q.text.trim().length >= 2;
    return AlertDialog(
      title: Text(l10n.customerTitle),
      content: SizedBox(
        width: 440,
        height: 460,
        child: Column(
          children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _q,
                  autofocus: true,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: l10n.customerSearchHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => setState(() {
                  _adding = !_adding;
                  _formError = null;
                }),
                icon: const Icon(Icons.add),
                label: Text(l10n.customerNew),
              ),
            ]),
            const SizedBox(height: 8),
            if (_adding) _form(l10n, scheme),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Text(_error!,
                              style: TextStyle(color: scheme.error)))
                      : _results.isEmpty
                          ? Center(
                              child: Text(
                                  searched
                                      ? l10n.customerNoMatch
                                      : l10n.customerTypeMore,
                                  style: TextStyle(color: scheme.outline)))
                          : ListView(
                              children: [
                                for (final u in _results)
                                  _row(u, l10n, scheme),
                              ],
                            ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel)),
      ],
    );
  }

  Widget _form(AppLocalizations l10n, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            controller: _nName,
            decoration: InputDecoration(labelText: '${l10n.customerName} *')),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: TextField(
                  controller: _nPhone,
                  keyboardType: TextInputType.phone,
                  decoration:
                      InputDecoration(labelText: l10n.customerPhone))),
          const SizedBox(width: 8),
          Expanded(
              child: TextField(
                  controller: _nEmail,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      InputDecoration(labelText: l10n.customerEmail))),
        ]),
        const SizedBox(height: 6),
        Text(_formError ?? l10n.customerContactHint,
            style: TextStyle(
                fontSize: 12,
                color: _formError != null ? scheme.error : scheme.outline)),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l10n.customerSaveUse),
          ),
        ),
      ]),
    );
  }

  Widget _row(PosUser u, AppLocalizations l10n, ColorScheme scheme) {
    final open = _openUser == u.username;
    final sum = _summaries[u.username];
    final loadingSum = open && !_summaries.containsKey(u.username);
    return Column(children: [
      ListTile(
        leading: const Icon(Icons.person_outline),
        title: Text(u.label),
        subtitle: Text([
          if (u.phone != null && u.phone!.isNotEmpty) u.phone!,
          if (u.email != null && u.email!.isNotEmpty) u.email!,
        ].join(' · ')),
        trailing: TextButton(
            onPressed: () => _toggle(u),
            child: Text(l10n.customerDetails)),
        onTap: () => Navigator.of(context).pop(u),
      ),
      if (open)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: loadingSum
              ? const LinearProgressIndicator()
              : sum == null
                  ? const SizedBox.shrink()
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${l10n.customerOrders}: ${sum.orderCount}   ·   '
                          '${l10n.customerSpent}: ${formatMoney(sum.totalSpent, storeConfigService.storeCurrency)}'),
                      if (sum.lastOrderAt != null)
                        Text('${l10n.customerLast}: ${sum.lastOrderAt!.split('T').first}'),
                      if (sum.lastOrders.isEmpty)
                        Text(l10n.customerNoOrders,
                            style: TextStyle(color: scheme.outline))
                      else ...[
                        const SizedBox(height: 4),
                        Text(l10n.customerRecent,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        for (final o in sum.lastOrders)
                          Text('${o.number}   ${o.date.split('T').first}   ${formatMoney(o.total, storeConfigService.storeCurrency)}'),
                      ],
                    ]),
        ),
    ]);
  }
}
