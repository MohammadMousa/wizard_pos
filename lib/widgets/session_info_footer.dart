import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../data/offline_catalog.dart';
import '../services/app_info.dart';
import '../services/local_prefs.dart';
import '../state/auth_service.dart';
import '../state/dev_info_service.dart';
import '../state/store_config_service.dart';

/// Puts a thin info strip under the whole app when the developer switch is on
/// (user, version, store, terminal, host, build, mode). Tap the strip to wrap
/// the text onto more lines.
class SessionInfoFooter extends StatefulWidget {
  final Widget child;
  const SessionInfoFooter({super.key, required this.child});

  @override
  State<SessionInfoFooter> createState() => _SessionInfoFooterState();
}

class _SessionInfoFooterState extends State<SessionInfoFooter> {
  bool _wrapped = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [devInfoService, AppConfig.connection, authService, storeConfigService, offlineCatalog]),
      builder: (context, _) {
        if (!devInfoService.showFooter) return widget.child;
        final text = 'user:${authService.username ?? '—'}  '
            'ver:${AppInfo.version}  '
            'store:${storeConfigService.storeSlug ?? '—'}  '
            'terminal:${LocalPrefs.terminalId ?? '—'}  '
            'org:${LocalPrefs.organizationId ?? '—'}  '
            'host:${AppConfig.apiBaseUrlLabel}  '
            'build:${AppInfo.buildNumber}  mode:pos  '
            'queue:${offlineCatalog.pendingOrders}/${offlineCatalog.deadOrders}  '
            'catalog:${offlineCatalog.available ? (offlineCatalog.running ? 'syncing' : '${offlineCatalog.productCount} products${offlineCatalog.lastError != null ? ' (error)' : ''}') : 'off (web)'}';
        return Column(
          children: [
            Expanded(child: widget.child),
            Material(
              color: Colors.black87,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _wrapped = !_wrapped),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 28),
                  alignment: Alignment.center,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text(
                    text,
                    textDirection: TextDirection.ltr,
                    maxLines: _wrapped ? null : 1,
                    softWrap: _wrapped,
                    overflow:
                        _wrapped ? TextOverflow.visible : TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
