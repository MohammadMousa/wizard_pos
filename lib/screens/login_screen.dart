import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../router/app_router.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/local_prefs.dart';
import '../state/auth_service.dart';

/// Cashier sign-in. The terminal (this device) is set up once in Settings;
/// the cashier types a username and PIN. The PIN lives only in this
/// screen's text field and is cleared after every attempt.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  bool get _terminalReady =>
      LocalPrefs.terminalId != null && LocalPrefs.organizationId != null;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    if (_username.text.trim().isEmpty || _pin.text.isEmpty) {
      setState(() => _error = l10n.cashierLoginRequired);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final nav = Navigator.of(context);
    final api = context.read<ApiClient>();
    try {
      await authService.login(api, _username.text.trim(), _pin.text);
      if (!mounted) return;
      nav.pushNamedAndRemoveUntil(Routes.home, (r) => false);
    } on AccountLockedException catch (e) {
      if (mounted) setState(() => _error = loginFailureText(e));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      _pin.clear();
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final terminalId = LocalPrefs.terminalId;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () async {
              await Navigator.of(context).pushNamed(Routes.settings);
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(Icons.point_of_sale,
                        size: 40, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.cashierLoginTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    terminalId == null
                        ? l10n.terminalNotSetUp
                        : l10n.terminalSummary(terminalId),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: terminalId == null ? scheme.error : scheme.outline),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _username,
                    enabled: _terminalReady && !_submitting,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => _pinFocus.requestFocus(),
                    decoration: InputDecoration(
                      labelText: l10n.authUsername,
                      prefixIcon: const Icon(Icons.person_outline),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pin,
                    focusNode: _pinFocus,
                    enabled: _terminalReady && !_submitting,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    enableSuggestions: false,
                    autocorrect: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: l10n.authPinCode,
                      prefixIcon: const Icon(Icons.key_outlined),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(_error!,
                          style: TextStyle(color: scheme.onErrorContainer)),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: (_terminalReady && !_submitting) ? _submit : null,
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(l10n.cashierSignIn,
                            style: const TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
