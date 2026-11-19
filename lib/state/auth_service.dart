import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/auth_session.dart';
import '../models/store.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/device_info_service.dart';
import '../services/local_prefs.dart';
import 'locale_service.dart';
import 'permission_service.dart';
import 'store_config_service.dart';

/// Customer identity — Bearer-token auth, opaque token looked up
/// server-side. Kiosk: operator provisions device once, auto-login
/// on each launch. Shopping: guest() called first time no usable
/// cached session exists. Normal: anonymous until checkout gates it.
class AuthService extends ChangeNotifier {
  String? token;
  int? userId;
  int? deviceId;
  String? username;
  int? sessionStoreId;
  int? organizationId;
  int? defaultStoreId;
  String? mode;

  bool get isLoggedIn => token != null;
  bool get hasSelectedStore => sessionStoreId != null;
  bool get isDeviceSession => deviceId != null;

  void applyConfig(Map<String, String> config) {
    if (config.isNotEmpty) {
      storeConfigService
          .setPricesExcludeVat(config['prices_exclude_vat'] == 'true');
    }
    final appNameJson = config['appName'];
    if (appNameJson != null && appNameJson.isNotEmpty) {
      try {
        final nameMap = jsonDecode(appNameJson) as Map<String, dynamic>;
        storeConfigService.setAppName(nameMap);
      } catch (_) {}
    }
  }

  void _applySession(AuthSession session, {String? tokenOverride}) {
    if (tokenOverride != null) token = tokenOverride;
    userId = session.userId;
    deviceId = session.deviceId;
    username = session.username;
    sessionStoreId = session.storeId;
    if (session.organizationId != null) {
      organizationId = session.organizationId;
    }
    defaultStoreId = session.defaultStoreId;
    mode = session.mode;

    // Read defaultStoreId from properties map (takes precedence over top-level field,
    // since the backend is moving toward the properties map as the canonical source).
    final propsDefaultStore = session.properties?['defaultStoreId'];
    final defaultFromProps =
        propsDefaultStore != null ? int.tryParse(propsDefaultStore) : null;
    // Falls back to the session's own bound storeId last — the Kiosk device
    // login response has no defaultStoreId at all (a device is pinned to
    // one store, not "defaulted" to one), so without this fallback a fresh
    // device login would leave storeConfigService (and therefore the
    // displayed currency/name) resolving to whichever store happens to
    // come first from GET /api/stores, not the device's own store.
    final effectiveDefault =
        defaultFromProps ?? session.defaultStoreId ?? session.storeId;
    if (storeConfigService.storeId == null && effectiveDefault != null) {
      storeConfigService.setStoreId(effectiveDefault, persist: false);
    }

    // Read app name from properties and store it for the UI.
    final appNameJson = session.properties?['appName'];
    if (appNameJson != null) {
      try {
        final nameMap = jsonDecode(appNameJson) as Map<String, dynamic>;
        storeConfigService.setAppName(nameMap);
      } catch (_) {}
    }

    // Cache resolved permissions for this user+store context.
    permissionService.update(session.permissions);
  }

  // Waha Rules (Auth): no password stored locally, for any login type —
  // only the token, validated via GET /api/auth/me on the next start (see
  // resolveStartupAuth). A rejected/expired token means signing in again
  // by hand, never a silent replay of a cached password.
  Future<void> login(ApiClient api, String username, String password) async {
    final device = await DeviceInfoService.load();
    final session = await api.login(username, password,
        sessionProperties: {'mode': 'NORMAL', ...device});
    _applySession(session, tokenOverride: session.token);
    await LocalPrefs.setAuthToken(session.token!);
    notifyListeners();
  }

  /// Explicit sign-out. The local session is cleared first; a server-side
  /// failure does not undo that.
  Future<void> logout(ApiClient api) async {
    final t = token;
    _clearSessionMemory();
    await LocalPrefs.clearAuthToken();
    await LocalPrefs.clearAuthCredentials();
    notifyListeners();
    if (t != null) {
      try {
        await api.logout(t);
      } catch (_) {
        // Already logged out locally.
      }
    }
  }

  void _clearSessionMemory() {
    token = null;
    userId = null;
    deviceId = null;
    username = null;
    sessionStoreId = null;
    defaultStoreId = null;
    permissionService.clear();
  }

  /// Drops the session and every locally cached credential because they
  /// belong to a server the app is leaving. No server call — the caller
  /// does any best-effort logout on the old server first.
  Future<void> resetForServerChange() async {
    _clearSessionMemory();
    await LocalPrefs.clearAuthToken();
    await LocalPrefs.clearAuthCredentials();
    notifyListeners();
  }

  /// Takes over a session that was just created on the new server by a
  /// separate client. Persists the token only — never a password or PIN.
  Future<void> adoptSession(AuthSession session) async {
    _applySession(session, tokenOverride: session.token);
    await LocalPrefs.setAuthToken(session.token!);
    notifyListeners();
  }

  /// Keeps the token that was already on the device after a server change,
  /// because the new server accepted it. Nothing typed, nothing stored but
  /// the token itself.
  Future<void> adoptKeptToken(String keptToken, AuthSession session) async {
    token = keptToken;
    _applySession(session);
    await LocalPrefs.setAuthToken(keptToken);
    notifyListeners();
  }

  Future<void> selectStore(ApiClient api, int storeId) async {
    final t = token;
    if (t == null) throw StateError('selectStore() called while logged out');
    final device = await DeviceInfoService.load();
    final session = await api.selectStore(t, storeId,
        sessionProperties: {'mode': 'NORMAL', ...device});
    _applySession(session);
    notifyListeners();
  }

  /// Startup auth: validates the cached token via GET /api/auth/me. A
  /// rejected token is dropped and the person signs in again by hand; no
  /// credentials are ever replayed from storage. Then resolves the store.
  Future<void> resolveStartupAuth(ApiClient api) async {
    applyConfig(await api.getConfig());
    await LocalPrefs.clearAuthCredentials();

    final cachedToken = LocalPrefs.authToken;
    if (cachedToken != null) {
      try {
        final session =
            await api.me(cachedToken).timeout(const Duration(seconds: 5));
        token = cachedToken;
        _applySession(session);
        notifyListeners();
      } on UnauthorizedException {
        await LocalPrefs.clearAuthToken();
      } catch (_) {
        // Network/timeout — keep the token, optimistic it is still valid.
        token = cachedToken;
        notifyListeners();
      }
    }

    // Store currency is in-memory only and lost on every restart.
    await resolveDefaultStore(api);
    await _applyStartupLanguageSeed(api);
  }

  /// Applies the org's default_language right at startup, as soon as
  /// organizationId is known (from the login just above) — NOT on the
  /// Landing screen's later periodic timer, which is deliberately delayed to
  /// avoid piling onto this same startup network burst. That delay makes
  /// sense for the (heavier) landing-page-refresh check; it does not make
  /// sense for one small language field, so this reads it separately, here,
  /// right after login.
  Future<void> _applyStartupLanguageSeed(ApiClient api) async {
    final orgId = organizationId;
    if (orgId == null) return;
    try {
      final config = await api.getConfig(orgId: orgId);
      applyLanguageSeed(config);
      if (config.isNotEmpty) {
        storeConfigService
            .setPricesExcludeVat(config['prices_exclude_vat'] == 'true');
      }
    } catch (_) {
      // Network hiccup — the periodic check on Landing will pick it up later.
    }
  }

  /// Fetches the server's store list and resolves currency + display name in-memory.
  /// Honors the preferred store (from LocalPrefs). If it's a non-public store
  /// (parent/admin node), falls back to the admin store list when logged in.
  /// Never writes to LocalPrefs.
  Future<void> resolveDefaultStore(ApiClient api) async {
    if (storeConfigService.storeCurrency != null) return;
    try {
      final preferredId = storeConfigService.storeId;
      List<Store> stores = await api.getStores();

      Store? preferred = preferredId != null
          ? stores.where((s) => s.id == preferredId).firstOrNull
          : null;

      // Preferred store not in public list (e.g. admin/parent node) — try admin list.
      if (preferred == null && preferredId != null && token != null) {
        try {
          final adminStores = await api.getAdminStores(token!);
          preferred = adminStores.where((s) => s.id == preferredId).firstOrNull;
          if (stores.isEmpty) stores = adminStores;
        } catch (_) {}
      }

      final Store? s = preferred ?? (stores.isNotEmpty ? stores.first : null);
      if (s != null) {
        storeConfigService.applySessionStore(s.id,
            displayName: s.displayName?.cast<String, dynamic>(),
            slug: s.name,
            currency: s.currency);
      }
    } catch (_) {
      // Non-fatal — user hits StorePicker if they try to browse with no store.
    }
  }
}

final authService = AuthService();
