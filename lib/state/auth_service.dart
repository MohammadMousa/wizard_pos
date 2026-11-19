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

/// The cashier's identity. The terminal (this device) is configured once in
/// LocalPrefs; a cashier signs in on it with a username and PIN and gets an
/// opaque token. Only the token is stored on the device — never a PIN or
/// password. A token stays valid until explicit sign-out or revocation.
class AuthService extends ChangeNotifier {
  String? token;
  int? employeeId;
  String? username;
  String? employeeName;
  String? roleName;
  int? terminalId;
  int? sessionStoreId;
  int? organizationId;

  bool get isLoggedIn => token != null;
  bool get hasSelectedStore => sessionStoreId != null;

  /// The name to show for the signed-in cashier.
  String? get displayName => employeeName ?? username;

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
    employeeId = session.employeeId;
    username = session.username ?? username;
    employeeName = session.employeeName;
    roleName = session.roleName;
    terminalId = session.terminalId;
    sessionStoreId = session.storeId;
    if (session.organizationId != null) organizationId = session.organizationId;

    // The terminal's branch is the store this device sells in.
    if (storeConfigService.storeId == null && session.storeId != null) {
      storeConfigService.setStoreId(session.storeId!, persist: false);
    }

    // The login reply already names the branch and its currency.
    if (session.storeId != null && session.currency != null) {
      storeConfigService.applySessionStore(session.storeId!,
          name: session.storeName,
          displayName: session.storeDisplayName,
          currency: session.currency);
    }

    final appNameJson = session.properties?['appName'];
    if (appNameJson != null) {
      try {
        final nameMap = jsonDecode(appNameJson) as Map<String, dynamic>;
        storeConfigService.setAppName(nameMap);
      } catch (_) {}
    }

    // Cache resolved permissions (UX only — the backend enforces them).
    permissionService.update(session.permissions);
  }

  /// Signs a cashier in on this terminal. Throws [StateError] if the device
  /// has no terminal configured yet (the login screen prevents that). The PIN
  /// is passed straight through and never kept.
  Future<void> login(ApiClient api, String username, String pin) async {
    final terminal = LocalPrefs.terminalId;
    final org = LocalPrefs.organizationId;
    if (terminal == null || org == null) {
      throw StateError('Terminal is not set up');
    }
    final device = await DeviceInfoService.load();
    final session = await api.posLogin(username, pin,
        organizationId: org,
        terminalId: terminal,
        sessionProperties: {'mode': 'NORMAL', ...device});
    await storeConfigService.resetForServerChange();
    _applySession(session, tokenOverride: session.token);
    await LocalPrefs.setAuthToken(session.token!);
    notifyListeners();
    await resolveDefaultStore(api);
  }

  /// Explicit sign-out. The local session is cleared first; a server-side
  /// failure does not undo that.
  Future<void> logout(ApiClient api) async {
    final t = token;
    _clearSessionMemory();
    await LocalPrefs.clearAuthToken();
    await storeConfigService.resetForServerChange();
    notifyListeners();
    if (t != null) {
      try {
        await api.posLogout(t);
      } catch (_) {
        // Already signed out locally.
      }
    }
  }

  void _clearSessionMemory() {
    token = null;
    employeeId = null;
    username = null;
    employeeName = null;
    roleName = null;
    terminalId = null;
    sessionStoreId = null;
    permissionService.clear();
  }

  /// Drops the session because it belongs to a server the app is leaving.
  /// No server call — the caller does any best-effort sign-out first.
  Future<void> resetForServerChange() async {
    _clearSessionMemory();
    await LocalPrefs.clearAuthToken();
    notifyListeners();
  }

  /// Keeps the token that was already on the device after a server change,
  /// because the new server accepted it.
  Future<void> adoptKeptToken(String keptToken, AuthSession session) async {
    token = keptToken;
    _applySession(session);
    await LocalPrefs.setAuthToken(keptToken);
    notifyListeners();
  }

  /// Startup: validates the cached token via GET /api/pos/auth/me. A rejected
  /// token is dropped and the cashier signs in again by hand; nothing is ever
  /// replayed from storage. Then resolves the store.
  Future<void> resolveStartupAuth(ApiClient api) async {
    applyConfig(await api.getConfig());

    final cachedToken = LocalPrefs.authToken;
    if (cachedToken != null) {
      try {
        final session =
            await api.posMe(cachedToken).timeout(const Duration(seconds: 5));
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

  /// Applies the organization's default_language as soon as the organization
  /// is known, and the VAT display setting.
  Future<void> _applyStartupLanguageSeed(ApiClient api) async {
    final orgId = organizationId ?? LocalPrefs.organizationId;
    if (orgId == null) return;
    try {
      final config = await api.getConfig(orgId: orgId);
      applyLanguageSeed(config);
      if (config.isNotEmpty) {
        storeConfigService
            .setPricesExcludeVat(config['prices_exclude_vat'] == 'true');
      }
    } catch (_) {
      // Network hiccup — nothing to do.
    }
  }

  /// Fetches the server's store list and resolves currency + display name
  /// for the session's branch, in memory. Never writes to LocalPrefs.
  Future<void> resolveDefaultStore(ApiClient api) async {
    if (storeConfigService.storeCurrency != null) return;
    try {
      final preferredId = storeConfigService.storeId ?? sessionStoreId;
      List<Store> stores = await api.getStores();

      Store? preferred = preferredId != null
          ? stores.where((s) => s.id == preferredId).firstOrNull
          : null;

      final Store? s = preferred ?? (stores.isNotEmpty ? stores.first : null);
      if (s != null) {
        storeConfigService.applySessionStore(s.id,
            displayName: s.displayName?.cast<String, dynamic>(),
            slug: s.name,
            currency: s.currency);
      }
    } catch (_) {
      // Non-fatal.
    }
  }
}

final authService = AuthService();
