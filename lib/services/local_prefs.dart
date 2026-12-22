import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/connection_settings.dart' show CustomConnection;

/// Thin persistence facade — every runtime-configurable service
/// (BrowsingModeService, StoreConfigService, LocaleService,
/// KioskTimerConfig, AuthService) goes through this instead of
/// talking to SharedPreferences directly, so key names live in one place.
///
/// Must be initialized (awaited) before runApp — see main.dart. This
/// exists specifically because self-service devices reboot: a kiosk that
/// loses power and comes back up needs to resume in whatever mode/store/
/// timers it was configured for, not silently revert to defaults. In
/// memory only was fine for a demo running in one sitting; it's not fine
/// for anything meant to survive unattended.
class LocalPrefs {
  LocalPrefs._();
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _p {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError(
          'LocalPrefs.init() must be awaited before use — see main.dart');
    }
    return prefs;
  }

  static const _kHeld = 'wizard.held_sales';
  static const _kMode = 'wizard.browsing_mode';
  static const _kStoreId = 'wizard.store_id';
  static const _kDefaultStoreId = 'wizard.default_store_id';
  static const _kLocale = 'wizard.locale';
  static const _kAuthToken = 'wizard.auth_token';
  static const _kAuthUsername = 'wizard.auth_username';
  static const _kAuthPassword = 'wizard.auth_password';
  static const _kBeforeWarn = 'wizard.kiosk_before_warn_s';
  static const _kBeforeCountdown = 'wizard.kiosk_before_countdown_s';
  static const _kAfterWarn = 'wizard.kiosk_after_warn_s';
  static const _kAfterCountdown = 'wizard.kiosk_after_countdown_s';

  /// Carts put on hold at this till (items only — no credentials, no money).
  static String? get heldSales => _p.getString(_kHeld);
  static Future<void> setHeldSales(String value) => _p.setString(_kHeld, value);

  /// The cashier's look of the till: dark theme, and products without photos.
  static bool get darkTheme => _p.getBool('wizard.dark_theme') ?? false;
  static Future<void> setDarkTheme(bool value) =>
      _p.setBool('wizard.dark_theme', value);
  /// False until the cashier switches the look: then the company's own
  /// default (light or dark) applies.
  static bool get darkThemeChosen => _p.containsKey('wizard.dark_theme');
  static String? get companyBrand => _p.getString('wizard.company_brand');
  static Future<void> setCompanyBrand(String? v) => v == null
      ? _p.remove('wizard.company_brand')
      : _p.setString('wizard.company_brand', v);
  static bool get compactCatalog =>
      _p.getBool('wizard.compact_catalog') ?? false;
  static Future<void> setCompactCatalog(bool value) =>
      _p.setBool('wizard.compact_catalog', value);

  /// Demo card reader: card payments are approved by the app itself after
  /// two seconds, with no reader. Off by default; for demos only.
  static bool get demoCardReader =>
      _p.getBool('wizard.demo_card_reader') ?? false;
  static Future<void> setDemoCardReader(bool v) =>
      _p.setBool('wizard.demo_card_reader', v);

  /// Developer info strip at the bottom of every screen (host, build, mode).
  static bool get showInfoFooter => _p.getBool('wizard.show_info_footer') ?? false;
  static Future<void> setShowInfoFooter(bool v) =>
      _p.setBool('wizard.show_info_footer', v);

  static String? get mode => _p.getString(_kMode);
  static Future<void> setMode(String value) => _p.setString(_kMode, value);

  static int? get storeId => _p.getInt(_kStoreId);
  static Future<void> setStoreId(int value) => _p.setInt(_kStoreId, value);

  static Future<void> clearStoreIds() async {
    await _p.remove(_kStoreId);
    await _p.remove(_kDefaultStoreId);
  }

  /// Forgets the cached landing pages' hashes/URLs so the next launch of any
  /// landing page downloads fresh from whichever server is now active.
  static Future<void> clearLandingCacheMeta() async {
    for (final k in _p.getKeys().toList()) {
      if (k.startsWith('wizard.landing_hash.') ||
          k.startsWith('wizard.landing_res_url.') ||
          k == _kLandingNormalKey) {
        await _p.remove(k);
      }
    }
  }

  // ---- Terminal setup -------------------------------------------------
  // Which POS terminal (and organization) this device is. Set once by whoever
  // installs the app; not secret. The cashier is a separate, signed-in person.
  static const _kTerminalId = 'wizard.terminal_id';
  static const _kOrganizationId = 'wizard.organization_id';
  static int? get terminalId => _p.getInt(_kTerminalId);
  static int? get organizationId => _p.getInt(_kOrganizationId);
  static Future<void> setTerminal(
      {required int terminalId, required int organizationId}) async {
    await _p.setInt(_kTerminalId, terminalId);
    await _p.setInt(_kOrganizationId, organizationId);
  }

  // The terminal credential the server gave this device (activation code or
  // first sign-in). It is the device's identity, not the cashier's: the PIN is
  // never stored. Kept next to the cashier token, in the same store.
  static String? get terminalToken => _p.getString('wizard.terminal_token');
  static int? get terminalNo => _p.getInt('wizard.terminal_no');
  static String? get companyName => _p.getString('wizard.company_name');
  static String? get branchName => _p.getString('wizard.branch_name');
  /// The branch's display name per language, e.g. {"en": "...", "ar": "..."}.
  static Map<String, dynamic>? get branchDisplayName {
    final raw = _p.getString('wizard.branch_display_name');
    if (raw == null) return null;
    try {
      final v = jsonDecode(raw);
      return v is Map ? Map<String, dynamic>.from(v) : null;
    } catch (_) {
      return null;
    }
  }

  /// The name the manager gave this terminal, e.g. "Counter 2", and its
  /// Arabic name when one was given.
  static String? get terminalName => _p.getString('wizard.terminal_name');
  static String? get terminalNameAr =>
      _p.getString('wizard.terminal_name_ar');
  static String? get companyNameAr => _p.getString('wizard.company_name_ar');
  static String? get companyCode => _p.getString('wizard.company_code');
  static Future<void> setCompanyCode(String v) =>
      _p.setString('wizard.company_code', v);
  static String? get deploymentMode => _p.getString('wizard.deployment_mode');
  static Future<void> setDeploymentMode(String v) =>
      _p.setString('wizard.deployment_mode', v);

  /// Random id of this install, sent so the server can recognise the device
  /// when it signs in again.
  static String get deviceId {
    final saved = _p.getString('wizard.device_id');
    if (saved != null) return saved;
    final r = Random.secure();
    final id = List.generate(16, (_) => r.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    _p.setString('wizard.device_id', id);
    return id;
  }

  static Future<void> setBranchName(String v) =>
      _p.setString('wizard.branch_name', v);
  static Future<void> setTerminalName(String v) =>
      _p.setString('wizard.terminal_name', v);
  static Future<void> setBranchDisplayName(Map<String, dynamic> v) =>
      _p.setString('wizard.branch_display_name', jsonEncode(v));

  static Future<void> saveTerminal({
    required String token,
    int? terminalId,
    int? organizationId,
    int? terminalNo,
    String? companyName,
    String? companyNameAr,
    String? branchName,
    Map<String, dynamic>? branchDisplayName,
    String? terminalName,
    String? terminalNameAr,
  }) async {
    await _p.setString('wizard.terminal_token', token);
    if (terminalId != null) await _p.setInt(_kTerminalId, terminalId);
    if (organizationId != null) {
      await _p.setInt(_kOrganizationId, organizationId);
    }
    if (terminalNo != null) await _p.setInt('wizard.terminal_no', terminalNo);
    if (companyName != null) await _p.setString('wizard.company_name', companyName);
    if (branchName != null) await _p.setString('wizard.branch_name', branchName);
    if (branchDisplayName != null && branchDisplayName.isNotEmpty) {
      await setBranchDisplayName(branchDisplayName);
    }
    if (terminalName != null && terminalName.isNotEmpty) {
      await _p.setString('wizard.terminal_name', terminalName);
    }
    if (terminalNameAr != null && terminalNameAr.isNotEmpty) {
      await _p.setString('wizard.terminal_name_ar', terminalNameAr);
    }
    if (companyNameAr != null && companyNameAr.isNotEmpty) {
      await _p.setString('wizard.company_name_ar', companyNameAr);
    }
  }

  /// Forgets this device's terminal (revoked, or deactivated in Settings).
  /// Unsent offline sales live in the local database and are not touched.
  static Future<void> clearTerminal() async {
    for (final k in [
      'wizard.terminal_token',
      'wizard.terminal_no',
      'wizard.company_name',
      'wizard.branch_name',
      'wizard.branch_display_name',
      'wizard.terminal_name',
      'wizard.terminal_name_ar',
      'wizard.company_name_ar',
      _kTerminalId,
      _kOrganizationId,
    ]) {
      await _p.remove(k);
    }
  }

  /// Whether this company charges VAT. Kept so the till still hides tax rows
  /// when it starts offline. Null until the server has said.
  /// The company's highest cashier discount, in percent (0 = off).
  static int get maxDiscountPercent =>
      _p.getInt('wizard.max_discount_percent') ?? 0;
  static Future<void> setMaxDiscountPercent(int v) =>
      _p.setInt('wizard.max_discount_percent', v);

  /// How the till uses its saved copy: off (server only), caching (server
  /// first, saved copy when it cannot be reached), full (saved copy first,
  /// sent in the background). The server's choice, kept for offline starts.
  static String get offlineMode =>
      _p.getString('wizard.offline_mode') ?? 'caching';
  static Future<void> setOfflineMode(String v) =>
      _p.setString('wizard.offline_mode', v);

  static bool? get vatEnabled => _p.getBool('wizard.vat_enabled');
  static Future<void> setVatEnabled(bool v) => _p.setBool('wizard.vat_enabled', v);

  static int? get defaultStoreId => _p.getInt(_kDefaultStoreId);
  static Future<void> setDefaultStoreId(int value) =>
      _p.setInt(_kDefaultStoreId, value);

  static const _kKioskUsername = 'wizard.kiosk_username';
  static String? get kioskUsername => _p.getString(_kKioskUsername);
  static Future<void> setKioskUsername(String value) =>
      _p.setString(_kKioskUsername, value);

  /// Persists the device username only — NOT the PIN. "Waha Rules" (Auth)
  /// forbids storing passwords/PINs locally for any login type; a device
  /// session is now validated on startup via its token (GET
  /// /api/kiosk/auth/me, see AuthService.resolveStartupAuth), never by
  /// replaying a cached PIN. Deliberately separate from setKioskUsername
  /// above, which is unrelated leftover state from IdentityService.
  static Future<void> setKioskUsernameCache(String username) =>
      _p.setString(_kKioskUsername, username);

  /// Purges the plaintext PIN a device upgrading from an older build may
  /// still have on disk (no getter/setter remains for it — key kept here
  /// as a literal only for this cleanup). Safe and cheap to call on every
  /// kiosk launch, unlike clearKioskCredentials below — this leaves the
  /// harmless username cache alone.
  static Future<void> purgeLegacyKioskPin() => _p.remove('wizard.kiosk_pin');

  static Future<void> clearKioskCredentials() async {
    await _p.remove(_kKioskUsername);
    await purgeLegacyKioskPin();
  }

  static String? get locale => _p.getString(_kLocale);
  static Future<void> setLocale(String value) => _p.setString(_kLocale, value);

  /// The customer auth session token — persisted so a login survives an
  /// app restart. Cleared on logout, not just overwritten, since `remove`
  /// and `setString(null)` aren't the same thing in SharedPreferences.
  static String? get subscriptionNotice =>
      _p.getString('wizard.subscription');
  static Future<void> setSubscriptionNotice(String? value) => value == null
      ? _p.remove('wizard.subscription')
      : _p.setString('wizard.subscription', value);

  static String? get authToken => _p.getString(_kAuthToken);
  static Future<void> setAuthToken(String value) =>
      _p.setString(_kAuthToken, value);
  static Future<void> clearAuthToken() => _p.remove(_kAuthToken);

  /// No password is cached anymore (Waha Rules, Auth — no credentials
  /// stored locally, any login type): a rejected/expired token means
  /// signing in again by hand, not a silent replay of a saved password.
  /// setAuthCredentials/authUsername/authPassword are gone; this clear
  /// stays, purely to purge the plaintext username/password an app
  /// upgrading from an older build may still have sitting on disk from
  /// before this rule was enforced.
  static Future<void> clearAuthCredentials() async {
    await _p.remove(_kAuthUsername);
    await _p.remove(_kAuthPassword);
  }

  static int? get beforeWarnSeconds => _p.getInt(_kBeforeWarn);
  static int? get beforeCountdownSeconds => _p.getInt(_kBeforeCountdown);
  static int? get afterWarnSeconds => _p.getInt(_kAfterWarn);
  static int? get afterCountdownSeconds => _p.getInt(_kAfterCountdown);

  static Future<void> setTimers({
    required int beforeWarnSeconds,
    required int beforeCountdownSeconds,
    required int afterWarnSeconds,
    required int afterCountdownSeconds,
  }) async {
    await _p.setInt(_kBeforeWarn, beforeWarnSeconds);
    await _p.setInt(_kBeforeCountdown, beforeCountdownSeconds);
    await _p.setInt(_kAfterWarn, afterWarnSeconds);
    await _p.setInt(_kAfterCountdown, afterCountdownSeconds);
  }

  // Dev-tools cluster visibility. Until the operator explicitly shows/hides
  // it (which persists from then on and always wins over this), defaults to
  // whatever this build was compiled with: visible if ENABLE_SIMULATOR=true
  // (that's a dev/test build in the first place — no reason to also make it
  // hunt for a secret 10-tap gesture just to see its own dev tools), hidden
  // otherwise (a real release build, where dev tools should not be casually
  // stumbled into). Reads the dart-define directly rather than importing
  // AppConfig, which itself imports this file.
  static const _kSimDevToolsVisible = 'wizard.sim_dev_tools_visible';
  static const _kEnableSimulatorCompileFlag =
      bool.fromEnvironment('ENABLE_SIMULATOR', defaultValue: false);
  static bool get simDevToolsVisible =>
      _p.getBool(_kSimDevToolsVisible) ?? _kEnableSimulatorCompileFlag;
  static Future<void> setSimDevToolsVisible(bool value) =>
      _p.setBool(_kSimDevToolsVisible, value);

  // Whether the Settings screen's "Developer Tools" section has been
  // unlocked (10-tap gesture). Persisted separately from
  // simDevToolsVisible (the floating overlay cluster) so it stays revealed
  // across visits to Settings until explicitly hidden via its own eye
  // button, instead of re-locking every time the screen is rebuilt.
  static const _kDevToolsUnlocked = 'wizard.dev_tools_unlocked';
  static bool get devToolsUnlocked => _p.getBool(_kDevToolsUnlocked) ?? false;
  static Future<void> setDevToolsUnlocked(bool value) =>
      _p.setBool(_kDevToolsUnlocked, value);

  // Runtime override that turns on the simulator dev-tools cluster even in a
  // build compiled with ENABLE_SIMULATOR=false, once the operator has
  // already unlocked Settings' Developer Tools panel via the 10-tap gesture.
  // Kept as its own flag (not folded into AppConfig.simulatorAvailable)
  // deliberately — that flag's own doc comment warns it must stay
  // compile-time-only so it can never leak app-wide (e.g. the cart screen's
  // own 10-tap reveal gesture). This override only ever affects whether the
  // SimulatorOverlay widget itself renders, nothing else.
  static const _kSimulatorForceEnabled = 'wizard.simulator_force_enabled';
  static bool get simulatorForceEnabled =>
      _p.getBool(_kSimulatorForceEnabled) ?? false;
  static Future<void> setSimulatorForceEnabled(bool value) =>
      _p.setBool(_kSimulatorForceEnabled, value);

  // Footer toast after a successful camera-scan add. Off by default — the
  // scan sound already confirms success, so the toast is opt-in extra
  // feedback rather than something shown to every customer.
  static const _kShowScanSuccessToast = 'wizard.show_scan_success_toast';
  static bool get showScanSuccessToast =>
      _p.getBool(_kShowScanSuccessToast) ?? false;
  static Future<void> setShowScanSuccessToast(bool value) =>
      _p.setBool(_kShowScanSuccessToast, value);

  // Cart's bottom nav bar (Home/Cart tabs) is hidden by default in Kiosk mode
  // — the reference design has nothing below the summary card and the
  // Buy&Pay/Cancel buttons there. This is an explicit opt-in to bring it back
  // for a deployment that wants it.
  static const _kShowCartMenuInKiosk = 'wizard.show_cart_menu_kiosk';
  static bool get showCartMenuInKiosk =>
      _p.getBool(_kShowCartMenuInKiosk) ?? false;
  static Future<void> setShowCartMenuInKiosk(bool value) =>
      _p.setBool(_kShowCartMenuInKiosk, value);

  // Off by default: the disconnect+reconnect InvoiceScreen runs before every
  // payment (see prepareTerminal) fixed a real stale-connection bug, but on
  // real hardware it's sometimes slow (seconds, occasionally much longer)
  // enough that the cashier cancels out of it before the terminal ever comes
  // back — a lost sale caused by the safeguard itself. Off skips that reset
  // and goes straight to payment; On restores the always-reset behavior as
  // a fallback if skipping it brings back the original stale-connection bug.
  static const _kResetTerminalBeforePayment = 'wizard.reset_terminal_before_payment';
  static bool get resetTerminalBeforePayment =>
      _p.getBool(_kResetTerminalBeforePayment) ?? false;
  static Future<void> setResetTerminalBeforePayment(bool value) =>
      _p.setBool(_kResetTerminalBeforePayment, value);

  // On by default: KioskIdleGuard's inactivity-driven redirect-home was
  // suspected as an ongoing source of Navigator-corruption crashes on real
  // hardware (see git history on kiosk_idle_guard.dart), so this defaulted
  // off while that was unconfirmed. Now confirmed working fine on real
  // kiosk hardware — the checkbox stays as a manual fallback in case a
  // specific device needs it disabled again, but the default is trusted.
  static const _kKioskTimersEnabled = 'wizard.kiosk_timers_enabled';
  static bool get kioskTimersEnabled =>
      _p.getBool(_kKioskTimersEnabled) ?? true;
  static Future<void> setKioskTimersEnabled(bool value) =>
      _p.setBool(_kKioskTimersEnabled, value);

  // Diagnostic-only, temporary: gates TraceLog (see lib/services/trace_log.dart)
  // and MainActivity.logTrace's native-side writes — false by default, since
  // this shouldn't write to disk forever on every kiosk in the field. Two
  // ways to turn it on: this persisted Settings toggle (works on a device
  // already installed, no rebuild needed), or a `--dart-define=LOGGING=true`
  // build (see main.dart, which seeds this same persisted value from that
  // define on first run — from then on this toggle is the durable control).
  // Remove alongside the rest of the trace-logging system once no longer needed.
  static const _kLoggingEnabled = 'wizard.logging_enabled';
  static bool get loggingEnabled => _p.getBool(_kLoggingEnabled) ?? false;
  static Future<void> setLoggingEnabled(bool value) =>
      _p.setBool(_kLoggingEnabled, value);

  // The dashboard's switch: organization property `enable_logging` ("true"
  // turns it on). Only the last value the server actually returned is kept,
  // so an unreachable server never flips it. Logging is on when EITHER this
  // OR the local Settings switch above is on; with both off there are no
  // logs at all (no trace file, no SDK lines, no uploads).
  static const _kRemoteLoggingEnabled = 'wizard.remote_logging_enabled';
  static bool get remoteLoggingEnabled =>
      _p.getBool(_kRemoteLoggingEnabled) ?? false;
  static Future<void> setRemoteLoggingEnabled(bool value) =>
      _p.setBool(_kRemoteLoggingEnabled, value);
  static bool get effectiveLoggingEnabled =>
      loggingEnabled || remoteLoggingEnabled;

  // Scheduled restart of the kiosk app — organization properties
  // `device_auto_restart_enabled`, `device_auto_restart_hours` (default 2) and
  // `device_auto_restart_wait_minutes` (default 3). Only the last values the
  // server actually returned are kept.
  static const _kAutoRestartEnabled = 'wizard.auto_restart_enabled';
  static const _kAutoRestartPeriod = 'wizard.auto_restart_period_hours';
  static bool get autoRestartEnabled => _p.getBool(_kAutoRestartEnabled) ?? false;
  static Future<void> setAutoRestartEnabled(bool value) =>
      _p.setBool(_kAutoRestartEnabled, value);
  static double get autoRestartPeriodHours =>
      _p.getDouble(_kAutoRestartPeriod) ?? 2.0;
  static Future<void> setAutoRestartPeriodHours(double value) =>
      _p.setDouble(_kAutoRestartPeriod, value);
  static const _kAutoRestartWait = 'wizard.auto_restart_wait_minutes';
  static int get autoRestartWaitMinutes => _p.getInt(_kAutoRestartWait) ?? 3;
  static Future<void> setAutoRestartWaitMinutes(int value) =>
      _p.setInt(_kAutoRestartWait, value);

  // Which shortcut buttons show in the simulator cluster — 'home', 'settings',
  // 'camera', 'productScan' (manual barcode entry/cached-code fire),
  // 'browse'. Null (never saved) means "use the default set" rather than
  // "empty" — see SimulatorService for what that default is; not baked in
  // here so the default can evolve without a stale empty list looking
  // identical to an intentional "hide everything" choice.
  static const _kSimPinnedButtons = 'wizard.sim_pinned_buttons';
  static List<String>? get simPinnedButtons =>
      _p.getStringList(_kSimPinnedButtons);
  static Future<void> setSimPinnedButtons(List<String> ids) =>
      _p.setStringList(_kSimPinnedButtons, ids);

  // Whether the session-info footer (username/store slug/host/app-mode
  // strip) is showing. A real, persisted setting — toggleable from the
  // simulator cluster's own button AND from a switch in Settings, both
  // reading/writing this same value, not just an in-memory simulator flag.
  // Off by default, same as the other diagnostic-only toggles here.
  static const _kShowSessionFooter = 'wizard.show_session_footer';
  static bool get showSessionFooter => _p.getBool(_kShowSessionFooter) ?? false;
  static Future<void> setShowSessionFooter(bool value) =>
      _p.setBool(_kShowSessionFooter, value);

  static const _kSimProductCodes = 'wizard.sim_product_codes';
  static List<String> get simProductCodes =>
      _p.getStringList(_kSimProductCodes) ?? [];
  static Future<void> setSimProductCodes(List<String> codes) =>
      _p.setStringList(_kSimProductCodes, codes);

  // How long the Kiosk waits for a card-present terminal (Geidea) response
  // before giving up and cancelling its own session — a client-side
  // watchdog, deliberately kept well under the backend's fixed 90s
  // PENDING→TIMEOUT window (TerminalSessionService.java) so the Kiosk
  // always cancels cleanly before that window can lapse out from under it.
  // Settings screen clamps the value it accepts to enforce that margin.
  static const _kTerminalTimeout = 'wizard.terminal_timeout_s';
  static const int defaultTerminalTimeoutSeconds = 60;
  /// The value saved on this device in Settings (ignored while the server
  /// property below is set).
  static int get localTerminalTimeoutSeconds =>
      _p.getInt(_kTerminalTimeout) ?? defaultTerminalTimeoutSeconds;

  // Organization property `terminal_timeout_seconds` — when the server
  // has it, it decides the timeout for every kiosk of the organization and the
  // local Settings value is ignored. Only the last value the server actually
  // returned is kept; absent or unusable means "no override".
  static const _kRemoteTerminalTimeout = 'wizard.remote_terminal_timeout_s';
  static int? get remoteTerminalTimeoutSeconds => _p.getInt(_kRemoteTerminalTimeout);
  static Future<void> setRemoteTerminalTimeoutSeconds(int? value) => value == null
      ? _p.remove(_kRemoteTerminalTimeout)
      : _p.setInt(_kRemoteTerminalTimeout, value);

  /// The timeout in force: the server's, if set, else this device's.
  static int get terminalTimeoutSeconds =>
      remoteTerminalTimeoutSeconds ?? localTerminalTimeoutSeconds;
  static Future<void> setTerminalTimeoutSeconds(int value) =>
      _p.setInt(_kTerminalTimeout, value);

  // The card-terminal payment attempt that has been handed to the terminal
  // but has not yet received a final answer, stored as
  // "<time since boot ms>|<boot count>|<ref>" (never the wall clock).
  // Cancelling on screen cannot stop a payment the terminal already has, so
  // a retry started inside the terminal timeout above could put a second
  // purchase on a terminal still busy with the first (see
  // GeideaTerminalBridge.pendingAttemptRemaining). Kept on disk, not in
  // memory, so an app restart or reboot mid-attempt does not wipe it.
  static const _kPendingTerminalAttempt = 'wizard.pending_terminal_attempt';
  static String? get pendingTerminalAttempt =>
      _p.getString(_kPendingTerminalAttempt);
  static Future<void> setPendingTerminalAttempt(String? value) => value == null
      ? _p.remove(_kPendingTerminalAttempt)
      : _p.setString(_kPendingTerminalAttempt, value);

  // Organization property `heartbeat_minutes` (0 = off, the default; max 1440):
  // how often an otherwise idle kiosk tells the server it is alive. Only the
  // last value the server actually returned is kept.
  static const _kHeartbeatMinutes = 'wizard.heartbeat_minutes';
  static int get heartbeatMinutes => _p.getInt(_kHeartbeatMinutes) ?? 0;
  static Future<void> setHeartbeatMinutes(int value) =>
      _p.setInt(_kHeartbeatMinutes, value);

  // Late card approvals still to be reported to the server (a JSON list, one
  // entry per payment). Kept on disk so a restart or a lost connection does
  // not drop a charge the kiosk already knows about; see LateApprovalService.
  static const _kLateApprovals = 'wizard.late_approvals';
  static List<String> get lateApprovals =>
      _p.getStringList(_kLateApprovals) ?? const [];
  static Future<void> setLateApprovals(List<String> value) => value.isEmpty
      ? _p.remove(_kLateApprovals)
      : _p.setStringList(_kLateApprovals, value);

  // Auto-cache: when on, every code the simulator fires (tap, long-press
  // manual entry, camera-via-simulator) gets appended to simProductCodes
  // automatically, up to simCacheLimit. Off by default — opt-in, since it
  // changes the saved-codes list as a side effect of just using the
  // simulator rather than requiring the explicit editor screen.
  static const _kSimAutoCache = 'wizard.sim_auto_cache';
  static bool get simAutoCache => _p.getBool(_kSimAutoCache) ?? false;
  static Future<void> setSimAutoCache(bool value) =>
      _p.setBool(_kSimAutoCache, value);

  static const _kSimCacheLimit = 'wizard.sim_cache_limit';
  static int get simCacheLimit => _p.getInt(_kSimCacheLimit) ?? 10;
  static Future<void> setSimCacheLimit(int value) =>
      _p.setInt(_kSimCacheLimit, value);

  // Custom Connection — an explicit override of the project/build default
  // server. The fields are kept while the switch is OFF and change only when
  // the user edits them. Persisted so kiosk devices survive reboots.
  static const _kCustomConnEnabled = 'wizard.custom_conn_enabled';
  // Screen factor (UI scaling): 'auto' | 'manual', plus the manual machine.
  static const _kScreenFactorMode = 'wizard.screen_factor_mode';
  static const _kScreenFactorMachine = 'wizard.screen_factor_machine';
  static String get screenFactorMode =>
      _p.getString(_kScreenFactorMode) ?? 'auto';
  static Future<void> setScreenFactorMode(String v) =>
      _p.setString(_kScreenFactorMode, v);
  static String get screenFactorMachine =>
      _p.getString(_kScreenFactorMachine) ?? 'largeKiosk';
  static Future<void> setScreenFactorMachine(String v) =>
      _p.setString(_kScreenFactorMachine, v);

  static const _kCustomConnScheme = 'wizard.custom_conn_scheme';
  static const _kCustomConnHost = 'wizard.custom_conn_host';
  static const _kCustomConnPort = 'wizard.custom_conn_port';
  static const _kCustomConnBasePath = 'wizard.custom_conn_base_path';

  static bool get customConnectionEnabled =>
      _p.getBool(_kCustomConnEnabled) ?? false;
  static Future<void> setCustomConnectionEnabled(bool value) =>
      _p.setBool(_kCustomConnEnabled, value);
  static String get customConnScheme =>
      _p.getString(_kCustomConnScheme) ?? 'http';
  static String get customConnHost => _p.getString(_kCustomConnHost) ?? '';
  static int? get customConnPort => _p.getInt(_kCustomConnPort);
  static String get customConnBasePath =>
      _p.getString(_kCustomConnBasePath) ?? '';

  static Future<void> setCustomConnection(CustomConnection c) async {
    await _p.setString(_kCustomConnScheme, c.scheme);
    await _p.setString(_kCustomConnHost, c.host);
    if (c.port == null) {
      await _p.remove(_kCustomConnPort);
    } else {
      await _p.setInt(_kCustomConnPort, c.port!);
    }
    await _p.setString(_kCustomConnBasePath, c.basePath);
  }

  // Old single-URL setting, read only by the one-time migration.
  static const _kLegacyApiBaseUrl = 'wizard.api_base_url';
  static String? get legacyApiBaseUrl => _p.getString(_kLegacyApiBaseUrl);
  static Future<void> clearLegacyApiBaseUrl() => _p.remove(_kLegacyApiBaseUrl);

  // Landing page cache — hash only; HTML bytes live in LandingCache files.
  // Separate key per page (KIOSK_LANDING, SHOPPING_LANDING, CLIENT_LANDING, ADMIN_LANDING).
  static String? landingHash(String pageKey) =>
      _p.getString('wizard.landing_hash.$pageKey');
  static Future<void> setLandingHash(String pageKey, String hash) =>
      _p.setString('wizard.landing_hash.$pageKey', hash);

  // Resource URL for each landing page key — relative path like
  // /resource/waha/pages/KIOSK_LANDING.html — stored so the WebView can load
  // via loadRequest() on the next cold start without waiting for the API.
  static String? landingResourceUrl(String pageKey) =>
      _p.getString('wizard.landing_res_url.$pageKey');
  static Future<void> setLandingResourceUrl(String pageKey, String url) =>
      _p.setString('wizard.landing_res_url.$pageKey', url);

  // Which page key was last used for BrowsingMode.normal — either
  // 'ADMIN_LANDING' or 'CLIENT_LANDING'. Saved after auth resolves so the
  // correct page is served on the very next cold start without waiting.
  static const _kLandingNormalKey = 'wizard.landing_normal_key';
  static String? get landingNormalKey => _p.getString(_kLandingNormalKey);
  static Future<void> setLandingNormalKey(String key) =>
      _p.setString(_kLandingNormalKey, key);
}
