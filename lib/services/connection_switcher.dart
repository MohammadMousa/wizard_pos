import 'dart:async';

import '../config/app_config.dart';
import '../config/connection_settings.dart';
import '../models/auth_session.dart';
import '../state/auth_service.dart';
import '../state/order_flow_controller.dart';
import '../state/store_config_service.dart';
import 'api_client.dart';

class SwitchResult {
  final bool ok;

  /// Which step failed, for the message: 'address' | 'server'.
  final String? failedStep;
  final String message;
  const SwitchResult.success(this.message)
      : ok = true,
        failedStep = null;
  const SwitchResult.failure(this.failedStep, this.message) : ok = false;
}

/// Moves the app to a different server without ever breaking the one that
/// works: the candidate is tested with a separate client, and only if it
/// answers is anything on the app changed. Any failure returns early and
/// leaves the current connection, session and cart untouched.
///
/// The cashier's token is kept only if the new server accepts it; otherwise
/// the app is signed out and the cashier signs in again. The terminal and
/// organization ids saved on the device belong to the old server, so a
/// different server needs them set again in Settings.
class ConnectionSwitcher {
  ConnectionSwitcher._();

  /// [customEnabled] = the switch position being applied. With it true,
  /// [custom] becomes the active server; with it false the app returns to
  /// the project default (and the saved custom fields are kept as they are).
  static Future<SwitchResult> apply({
    required bool customEnabled,
    required CustomConnection custom,
    required ApiClient activeApi,
    required OrderFlowController order,
  }) async {
    String targetUrl;
    if (customEnabled) {
      final err = custom.validate();
      if (err != null) return SwitchResult.failure('address', err);
      targetUrl = custom.url;
    } else {
      targetUrl = AppConfig.defaultApiBaseUrl;
    }

    // Same server as now — nothing to do, just record the choice.
    if (targetUrl == AppConfig.apiBaseUrl) {
      await _record(customEnabled, custom);
      return const SwitchResult.success('Already using this server');
    }

    // Is there a Wizard server there? Separate client, no token.
    final probeClient = ApiClient(baseUrl: targetUrl);
    final reachError = await probeClient.probe();
    if (reachError != null) return SwitchResult.failure('server', reachError);

    final kept = authService.token;
    AuthSession? session;
    if (kept != null) {
      try {
        session =
            await probeClient.posMe(kept).timeout(const Duration(seconds: 5));
      } catch (_) {
        session = null; // refused or unreachable: sign out below
      }
    }

    await storeConfigService.resetForServerChange();
    order.reset();
    await _record(customEnabled, custom);
    if (kept != null && session != null) {
      await authService.adoptKeptToken(kept, session);
    } else {
      await authService.resetForServerChange();
    }

    try {
      final config = await activeApi.getConfig();
      authService.applyConfig(config);
      if (authService.isLoggedIn) await authService.resolveDefaultStore(activeApi);
    } catch (_) {}

    final where = customEnabled ? targetUrl : 'the app default ($targetUrl)';
    return SwitchResult.success(kept != null && session != null
        ? 'Connected to $where, kept the current sign-in'
        : 'Connected to $where, signed out');
  }

  static Future<void> _record(bool enabled, CustomConnection custom) =>
      AppConfig.connection.save(enabled: enabled, custom: custom);
}
