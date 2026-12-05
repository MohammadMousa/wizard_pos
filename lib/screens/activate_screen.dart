import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../utils/terminal_identity.dart';
import '../config/app_config.dart';
import '../config/connection_settings.dart';
import '../l10n/generated/app_localizations.dart';
import '../router/app_router.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/device_info_service.dart';
import '../services/local_prefs.dart';
import 'camera_scan_screen.dart';

/// Activates this device with the one-time code from the portal (typed, or
/// read from the QR the portal shows). Opens by itself when the terminal was
/// revoked, or when the company turned self-registration off.
class ActivateScreen extends StatefulWidget {
  /// 'revoked' or 'selfOff' shows an explaining banner on top.
  final String? reason;
  const ActivateScreen({super.key, this.reason});

  @override
  State<ActivateScreen> createState() => _ActivateScreenState();
}

class _ActivateScreenState extends State<ActivateScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  TerminalActivation? _done;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// Letters and digits only, capitals: "abcd-efgh" becomes "ABCDEFGH".
  static String cleanCode(String raw) =>
      raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  Future<void> _scan() async {
    final l10n = AppLocalizations.of(context)!;
    final value = await Navigator.of(context).push<String>(MaterialPageRoute(
        builder: (_) => CameraScanScreen(
            title: l10n.activateScanTitle, showClearAll: false)));
    if (value == null || !mounted) return;
    var code = value;
    try {
      // The portal's QR is {"serverUrl": "...", "code": "..."}.
      final j = jsonDecode(value);
      if (j is Map) {
        code = (j['code'] ?? '').toString();
        await _useServerFromQr(j['serverUrl']?.toString());
      }
    } catch (_) {}
    if (!mounted) return;
    _code.text = cleanCode(code);
    _activate();
  }

  /// Points the app at the server named in the QR when it differs from the
  /// one in use, so a new device needs no typing at all.
  Future<void> _useServerFromQr(String? url) async {
    if (url == null || url.isEmpty) return;
    final trimmed = url.replaceAll(RegExp(r'/+$'), '');
    if (trimmed == AppConfig.apiBaseUrl) return;
    final conn = CustomConnection.fromUrl(trimmed);
    if (conn == null || !conn.isUsable) return;
    await AppConfig.connection.save(enabled: true, custom: conn);
  }

  Future<void> _activate() async {
    final l10n = AppLocalizations.of(context)!;
    final code = cleanCode(_code.text);
    if (code.isEmpty || _busy) return;
    final api = context.read<ApiClient>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final device = await DeviceInfoService.load();
      final r = await api.activateTerminal(code,
          deviceId: LocalPrefs.deviceId,
          deviceName: device['model'] ?? device['os'] ?? 'POS');
      await LocalPrefs.saveTerminal(
        token: r.terminalToken,
        terminalId: r.terminalId,
        organizationId: r.organizationId,
        terminalNo: r.terminalNo,
        companyName: r.companyName,
        companyNameAr: r.companyNameAr,
        branchName: r.storeName,
        branchDisplayName: r.storeDisplayName,
        terminalName: r.terminalName,
        terminalNameAr: r.terminalNameAr,
      );
      if (mounted) setState(() => _done = r);
    } on TerminalSetupException catch (e) {
      if (mounted) setState(() => _error = _codeText(l10n, e));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on NetworkException {
      if (mounted) setState(() => _error = l10n.signInServerUnreachable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _codeText(AppLocalizations l10n, TerminalSetupException e) {
    switch (e.code) {
      case 'CODE_EXPIRED':
        return l10n.activateErrExpired;
      case 'CODE_USED':
        return l10n.activateErrUsed;
      case 'RATE_LIMITED':
        return l10n.activateErrRate;
      default:
        return l10n.activateErrInvalid;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final done = _done;

    final banner = widget.reason == 'revoked'
        ? l10n.activateRevoked
        : widget.reason == 'selfOff'
            ? l10n.activateSelfOff
            : null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.signInServerSettings,
            onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: done != null
                  ? _doneView(l10n, scheme, done)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: scheme.primaryContainer,
                          child: Icon(Icons.qr_code_2,
                              size: 40, color: scheme.onPrimaryContainer),
                        ),
                        const SizedBox(height: 16),
                        Text(l10n.activateTitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        if (banner != null)
                          _notice(banner, scheme.tertiaryContainer,
                              scheme.onTertiaryContainer),
                        Text(l10n.activateHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.outline)),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _code,
                          enabled: !_busy,
                          autofocus: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.characters,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 24, letterSpacing: 4),
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _activate(),
                          decoration: InputDecoration(
                            labelText: l10n.activateCodeLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          _notice(_error!, scheme.errorContainer,
                              scheme.onErrorContainer),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _busy ? null : _activate,
                          style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16)),
                          child: _busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                              : Text(l10n.activateButton,
                                  style: const TextStyle(fontSize: 16)),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _scan,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: Text(l10n.activateScan),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context)
                                  .pushNamedAndRemoveUntil(
                                      Routes.login, (r) => false),
                          child: Text(l10n.activateUseSignIn),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(String text, Color bg, Color fg) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(color: fg)),
      );

  Widget _doneView(
      AppLocalizations l10n, ColorScheme scheme, TerminalActivation r) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.check_circle, size: 72, color: scheme.primary),
        const SizedBox(height: 16),
        Text(l10n.activateDone,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          terminalSummary(l10n, Localizations.localeOf(context).languageCode),
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.outline),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .pushNamedAndRemoveUntil(Routes.login, (r) => false),
          style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16)),
          child: Text(l10n.activateStart, style: const TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
