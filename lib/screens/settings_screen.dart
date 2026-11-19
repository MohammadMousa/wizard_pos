import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/app_info.dart';
import '../services/local_prefs.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/store_config_service.dart';
import '../widgets/server_connection_panel.dart';

/// Version, build and session details as plain text, for the Settings
/// header popup and for pasting into a bug report.
String sessionInfoText() {
  final username = authService.username ?? '—';
  final storeSlug = storeConfigService.storeSlug ?? '—';
  final host = AppConfig.apiBaseUrlLabel;
  final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
  final screen = view == null
      ? '—'
      : '${view.physicalSize.width.round()}x${view.physicalSize.height.round()} px '
          '@ ${view.devicePixelRatio.toStringAsFixed(2)}x = '
          '${(view.physicalSize.width / view.devicePixelRatio).round()}x'
          '${(view.physicalSize.height / view.devicePixelRatio).round()} dp';
  return 'user:    $username\n'
      'store:   $storeSlug\n'
      'host:    $host\n'
      'screen:  $screen\n'
      'version: ${AppInfo.version}\n'
      'build:   ${AppInfo.buildNumber}\n'
      'built:   ${AppInfo.buildTime}';
}

Future<void> showSessionInfoDialog(BuildContext context) async {
  final text = sessionInfoText();
  var copied = false;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Session info'),
        content: SingleChildScrollView(
          child: SelectableText(
            text,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              setDialogState(() => copied = true);
            },
            child: Text(copied ? 'Copied' : 'Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
}

/// Settings: language, server connection, app version. Kept small on
/// purpose — the cashier-facing terminal setup comes with the sign-in phase.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = context.watch<LocaleService>().locale;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.error_outline),
            tooltip: 'Session info',
            onPressed: () => showSessionInfoDialog(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(l10n.settingsLanguage,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                SegmentedButton<Locale>(
                  segments: const [
                    ButtonSegment(value: Locale('en'), label: Text('English')),
                    ButtonSegment(value: Locale('ar'), label: Text('العربية')),
                  ],
                  selected: {locale},
                  onSelectionChanged: (sel) => localeService.setLocale(sel.first),
                ),
                const Divider(height: 40),
                const _TerminalSetupCard(),
                const Divider(height: 40),
                const ServerConnectionPanel(),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'wizard_pos ${AppInfo.version} (${AppInfo.buildNumber})',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One-time terminal setup: which POS terminal (and organization) this device
/// is. Not secret; the cashier signs in separately on the login screen.
class _TerminalSetupCard extends StatefulWidget {
  const _TerminalSetupCard();

  @override
  State<_TerminalSetupCard> createState() => _TerminalSetupCardState();
}

class _TerminalSetupCardState extends State<_TerminalSetupCard> {
  final _terminal =
      TextEditingController(text: LocalPrefs.terminalId?.toString() ?? '');
  final _org =
      TextEditingController(text: LocalPrefs.organizationId?.toString() ?? '');

  @override
  void dispose() {
    _terminal.dispose();
    _org.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final t = int.tryParse(_terminal.text.trim());
    final o = int.tryParse(_org.text.trim());
    final messenger = ScaffoldMessenger.of(context);
    if (t == null || o == null || t <= 0 || o <= 0) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l10n.terminalInvalid),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))
          ],
        ),
      );
      return;
    }
    await LocalPrefs.setTerminal(terminalId: t, organizationId: o);
    messenger.showSnackBar(SnackBar(content: Text(l10n.terminalSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.terminalSetupTitle,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(l10n.terminalSetupHint,
            style: TextStyle(
                fontSize: 12, color: Theme.of(context).colorScheme.outline)),
        const SizedBox(height: 12),
        TextField(
          controller: _terminal,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: l10n.terminalIdLabel,
              border: const OutlineInputBorder(),
              isDense: true),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _org,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: l10n.organizationIdLabel,
              border: const OutlineInputBorder(),
              isDense: true),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton(onPressed: _save, child: Text(l10n.terminalSave)),
        ),
      ],
    );
  }
}
