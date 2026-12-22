import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../utils/terminal_identity.dart';
import '../l10n/generated/app_localizations.dart';
import '../router/app_router.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/local_prefs.dart';
import '../state/auth_service.dart';
import '../state/brand_service.dart';
import '../state/locale_service.dart';
import '../widgets/company_mark.dart';

/// Cashier sign-in: a username and a PIN.
///
/// On a device that already has its terminal, that is all, and the company
/// and branch are shown (read-only). On a first launch the server decides:
/// one company per server asks for nothing more, a multi-company server also
/// asks for the company code. The first successful sign-in registers the
/// device, so there is no separate setup. A device code (from the portal) is
/// the other way in. The PIN lives only in this screen's text field and is
/// cleared after every attempt.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _company = TextEditingController(text: LocalPrefs.companyCode ?? '');
  final _username = TextEditingController();
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  bool _submitting = false;
  String? _error;

  /// First launch only: what the server says about its company setup.
  bool _loadingDeployment = false;
  bool _deploymentFailed = false;
  bool? _singleTenant;
  String? _serverCompanyName;

  bool get _activated => LocalPrefs.terminalToken != null;
  Timer? _brandDebounce;

  void _onBrand() {
    if (mounted) setState(() {});
  }

  /// As the company code is typed, the sign-in takes on that company's name,
  /// logo and look.
  void _onCompanyTyped(String code) {
    _brandDebounce?.cancel();
    _brandDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted || code.trim().isEmpty) return;
      brandService.refresh(context.read<ApiClient>(), code: code);
    });
  }

  @override
  void initState() {
    super.initState();
    brandService.addListener(_onBrand);
    if (!_activated) {
      final cached = LocalPrefs.deploymentMode;
      if (cached != null) _singleTenant = cached == 'single_tenant';
      _loadDeployment();
    }
  }

  @override
  void dispose() {
    brandService.removeListener(_onBrand);
    _brandDebounce?.cancel();
    _company.dispose();
    _username.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  Future<void> _loadDeployment() async {
    setState(() {
      _loadingDeployment = true;
      _deploymentFailed = false;
    });
    try {
      final d = await context.read<ApiClient>().getDeployment();
      await LocalPrefs.setDeploymentMode(
          d.singleTenant ? 'single_tenant' : 'multi_tenant');
      if (!mounted) return;
      setState(() {
        _singleTenant = d.singleTenant;
        _serverCompanyName = d.companyName;
      });
    } catch (_) {
      // An older server has no such call: treat it as a multi-company one
      // only if nothing is known; a cached answer keeps the form usable.
      if (mounted && _singleTenant == null) {
        setState(() => _deploymentFailed = true);
      }
    } finally {
      if (mounted) setState(() => _loadingDeployment = false);
    }
  }

  bool get _needsCompany => !_activated && _singleTenant == false;
  bool get _formReady => _activated || _singleTenant != null;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    if (_username.text.trim().isEmpty || _pin.text.isEmpty) {
      setState(() => _error = l10n.cashierLoginRequired);
      return;
    }
    if (_needsCompany && _company.text.trim().isEmpty) {
      setState(() => _error = l10n.signInCompanyRequired);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final nav = Navigator.of(context);
    final api = context.read<ApiClient>();
    try {
      await authService.login(api, _username.text.trim(), _pin.text,
          companyCode: _needsCompany ? _company.text.trim() : null);
      if (!mounted) return;
      nav.pushNamedAndRemoveUntil(Routes.home, (r) => false);
    } on AccountLockedException catch (e) {
      if (!mounted) return;
      final secs = e.retryAfterSeconds;
      setState(() => _error = e.isIpThrottle
          ? e.message
          : secs == null
              ? l10n.signInLockedLater
              : l10n.signInLockedIn(formatMmSs(secs)));
    } on InvalidCredentialsException catch (e) {
      if (!mounted) return;
      final n = e.attemptsRemaining;
      setState(() => _error =
          n == null ? l10n.signInInvalid : l10n.signInInvalidLeft(n));
    } on TerminalSetupException catch (e) {
      if (!mounted) return;
      if (e.needsCodeActivation) {
        // Revoked device, or the company wants codes: go to the code screen.
        nav.pushNamedAndRemoveUntil(Routes.activate, (r) => false,
            arguments: e.code == 'TERMINAL_REVOKED' ? 'revoked' : 'selfOff');
      } else {
        setState(() => _error = _setupText(l10n, e));
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on NetworkException {
      if (mounted) setState(() => _error = l10n.signInServerUnreachable);
    } finally {
      _pin.clear();
      if (mounted) setState(() => _submitting = false);
    }
  }

  static String _setupText(AppLocalizations l10n, TerminalSetupException e) {
    switch (e.code) {
      case 'COMPANY_REQUIRED':
        return l10n.signInCompanyRequired;
      case 'ACCOUNT_BRANCH_AMBIGUOUS':
        return l10n.signInErrBranchAmbiguous;
      case 'ACCOUNT_BRANCH_MISSING':
        return l10n.signInErrBranchMissing;
      case 'TOO_MANY_TERMINALS':
        return l10n.signInErrTooManyTerminals;
      case 'NO_FREE_DEVICE_NUMBER':
        return l10n.signInErrNoNumber;
      default:
        return e.message;
    }
  }

  /// Company, branch and terminal number under the title once the device is
  /// activated; the company name (when the server has only one) before.
  String? get _subtitle {
    if (_activated) {
      final l10n = AppLocalizations.of(context)!;
      if (LocalPrefs.companyName == null && LocalPrefs.branchName == null) {
        return null;
      }
      return terminalSummary(
          l10n, Localizations.localeOf(context).languageCode);
    }
    final name = _serverCompanyName;
    if (_singleTenant == true && name != null && name.isNotEmpty) {
      return AppLocalizations.of(context)!.signInWelcome(name);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final enabled = _formReady && !_submitting;
    final subtitle = _subtitle;
    final lang = Localizations.localeOf(context).languageCode;
    final brandName = brandService.nameIn(lang).isNotEmpty
        ? brandService.nameIn(lang)
        : (_activated ? '' : (_serverCompanyName ?? ''));

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.language_outlined),
            tooltip: l10n.settingsLanguage,
            onPressed: () => localeService.setLocale(
                Locale(Localizations.localeOf(context).languageCode == 'ar'
                    ? 'en'
                    : 'ar')),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.signInServerSettings,
            onPressed: () async {
              await Navigator.of(context).pushNamed(Routes.settings);
              if (!mounted) return;
              setState(() {});
              if (!_activated) _loadDeployment();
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
                  if (brandName.isEmpty)
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(Icons.point_of_sale,
                          size: 40, color: scheme.onPrimaryContainer),
                    )
                  else
                    const Center(child: CompanyLogo(size: 84)),
                  const SizedBox(height: 16),
                  // The company is the main name; the till is the small one.
                  Text(
                    brandName.isEmpty ? l10n.cashierLoginTitle : brandName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (brandName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(l10n.cashierLoginTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.outline)),
                  ],
                  if (subtitle != null && brandName.isEmpty) ...[
                    const SizedBox(height: 4),
                    Text(subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.outline)),
                  ],
                  const SizedBox(height: 24),
                  if (_deploymentFailed && !_formReady) ...[
                    Text(l10n.signInServerUnreachable,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.error)),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loadingDeployment ? null : _loadDeployment,
                      child: Text(l10n.signInRetry),
                    ),
                  ] else if (!_formReady)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    if (_needsCompany) ...[
                      TextField(
                        controller: _company,
                        enabled: enabled,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        onChanged: _onCompanyTyped,
                        decoration: InputDecoration(
                          labelText: l10n.signInCompanyCode,
                          prefixIcon: const Icon(Icons.business_outlined),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _username,
                      enabled: enabled,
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
                      enabled: enabled,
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
                  ],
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
                    onPressed: enabled ? _submit : null,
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
                  if (!_activated) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context)
                              .pushNamed(Routes.activate),
                      child: Text(l10n.activateUseCode),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Center(child: WizardMark()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
