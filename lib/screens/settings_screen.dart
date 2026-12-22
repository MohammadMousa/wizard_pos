import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../utils/terminal_identity.dart';
import '../config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import '../router/app_router.dart';
import '../services/app_info.dart';
import '../services/local_prefs.dart';
import '../state/auth_service.dart';
import '../state/dev_info_service.dart';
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
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _taps = 0;
  bool _unlocked = LocalPrefs.devToolsUnlocked;

  void _versionTap() {
    if (_unlocked) return;
    _taps++;
    if (_taps >= 10) {
      LocalPrefs.setDevToolsUnlocked(true);
      setState(() => _unlocked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = context.watch<LocaleService>().locale;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSettings),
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
                  child: GestureDetector(
                    onTap: _versionTap,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'wizard_pos ${AppInfo.version} (${AppInfo.buildNumber})',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_unlocked)
                  ListenableBuilder(
                    listenable: devInfoService,
                    builder: (context, _) => SwitchListTile(
                      title: const Text('Show info strip (host, build, mode)'),
                      subtitle: const Text('Developer tool. Tap the strip to wrap its text.'),
                      value: devInfoService.showFooter,
                      onChanged: devInfoService.setShowFooter,
                    ),
                  ),
                if (_unlocked)
                  SwitchListTile(
                    title: Text(l10n.settingsDemoCardReader),
                    subtitle: Text(l10n.settingsDemoCardReaderHint),
                    value: LocalPrefs.demoCardReader,
                    onChanged: (v) async {
                      await LocalPrefs.setDemoCardReader(v);
                      if (mounted) setState(() {});
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Read-only: which company, branch and terminal this device is. It is set
/// by activation or the first sign-in, never typed here. Deactivating (only
/// offered to a signed-in user who may open Settings) makes the device forget
/// its terminal; sales not yet sent stay in its local database.
class _TerminalSetupCard extends StatelessWidget {
  const _TerminalSetupCard();

  Future<void> _deactivate(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l10n.terminalDeactivateConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.terminalDeactivate)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final nav = Navigator.of(context);
    await authService.forgetTerminal();
    nav.pushNamedAndRemoveUntil(Routes.activate, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activated = LocalPrefs.terminalToken != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.terminalInfoTitle,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          activated
              ? terminalSummary(
                  l10n, Localizations.localeOf(context).languageCode)
              : l10n.terminalNotActivated,
          style: TextStyle(
              fontSize: 13, color: Theme.of(context).colorScheme.outline),
        ),
        if (activated && authService.isLoggedIn) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _deactivate(context),
            child: Text(l10n.terminalDeactivate),
          ),
        ],
      ],
    );
  }
}
