import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/auth_session.dart';
import '../models/store.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import '../services/device_info_service.dart';
import '../services/local_prefs.dart';
import 'brand_service.dart';
import 'locale_service.dart';
import 'permission_service.dart';
import 'store_config_service.dart';
import 'subscription_service.dart';

/// The cashier's identity. The terminal (this device) is configured once in
/// LocalPrefs; a cashier signs in on it with a username and PIN and gets an
/// opaque token. Only the token is stored on the device — never a PIN or
/// password. A token stays valid until explicit sign-out or revocation.
class AuthService extends ChangeNotifier {
  String? token;
  int? employeeId;
  String? username;
  String? employeeName;
  String? employeeNameAr;
  String? roleName;
  int? terminalId;
  int? sessionStoreId;
  int? organizationId;

  bool get isLoggedIn => token != null;
  bool get hasSelectedStore => sessionStoreId != null;

  /// The name to show for the signed-in cashier.
  String? get displayName => employeeName ?? username;

  /// [displayName] in [languageCode]: the Arabic name when the till is in
  /// Arabic and the cashier has one.
  String? displayNameIn(String languageCode) {
    final ar = employeeNameAr?.trim() ?? '';
    return languageCode == 'ar' && ar.isNotEmpty ? ar : displayName;
  }

  void applyConfig(Map<String, String> config) {
    if (config.isNotEmpty) {
      storeConfigService
          .setPricesExcludeVat(config['prices_exclude_vat'] == 'true');
      storeConfigService.setVatEnabled(config['vatEnabled']);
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
    employeeNameAr = session.employeeNameAr;
    roleName = session.roleName;
    terminalId = session.terminalId;
    sessionStoreId = session.storeId;
    if (session.organizationId != null) organizationId = session.organizationId;

    // The terminal's branch is the store this device sells in. It is saved, so
    // a restart still knows it when the server is slow to confirm the session.
    if (session.terminalId != null && session.storeId != null) {
      storeConfigService.setStoreId(session.storeId!);
      LocalPrefs.setStoreId(session.storeId!);
    } else if (storeConfigService.storeId == null && session.storeId != null) {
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

    // Whether this company charges VAT, straight from the sign-in answer.
    storeConfigService.setVatEnabled(session.vatEnabled);
    storeConfigService.setMaxDiscountPercent(session.maxDiscountPercent);

    // Cache resolved permissions (UX only — the backend enforces them).
    permissionService.update(session.permissions);
    subscriptionService.apply(session.subscription);
  }

  /// Signs a cashier in on this terminal. Throws [StateError] if the device
  /// has no terminal configured yet (the login screen prevents that). The PIN
  /// is passed straight through and never kept.
  ///
  /// With a terminal credential on the device, only the username and PIN go
  /// out (the credential header says which terminal and company). Without one
  /// this is the first sign-in on the device: it also sends the device id and
  /// name (and the company code on a multi-company server) and the server
  /// registers the terminal in the cashier's branch.
  Future<void> login(ApiClient api, String username, String pin,
      {String? companyCode}) async {
    final device = await DeviceInfoService.load();
    final hasCredential = LocalPrefs.terminalToken != null;
    final session = await api.posLogin(username, pin,
        companyCode: hasCredential ? null : companyCode,
        deviceId: hasCredential ? null : LocalPrefs.deviceId,
        deviceName: hasCredential ? null : _deviceName(device),
        sessionProperties: {'mode': 'NORMAL', ...device});
    if (session.terminalToken != null) {
      await LocalPrefs.saveTerminal(
        token: session.terminalToken!,
        terminalId: session.terminalId,
        organizationId: session.organizationId,
        terminalNo: session.terminalNo,
        companyName: session.companyName,
        companyNameAr: session.companyNameAr,
        branchName: session.storeName,
        branchDisplayName: session.storeDisplayName,
        terminalName: session.terminalName,
      );
      if (companyCode != null && companyCode.isNotEmpty) {
        await LocalPrefs.setCompanyCode(companyCode);
      }
    } else {
      if (session.storeName != null && LocalPrefs.branchName == null) {
        await LocalPrefs.setBranchName(session.storeName!);
      }
      // Names can change in the portal: keep the latest ones the server sent.
      final display = session.storeDisplayName;
      if (display != null && display.isNotEmpty) {
        await LocalPrefs.setBranchDisplayName(display);
      }
      final terminal = session.terminalName;
      if (terminal != null && terminal.isNotEmpty) {
        await LocalPrefs.setTerminalName(terminal);
      }
    }
    await storeConfigService.resetForServerChange();
    _applySession(session, tokenOverride: session.token);
    await LocalPrefs.setAuthToken(session.token!);
    notifyListeners();
    await brandService.refresh(api);
    await resolveDefaultStore(api);
  }

  static String _deviceName(Map<String, String> device) {
    final model = device['model'];
    if (model != null && model.isNotEmpty) return model;
    return device['os'] ?? 'POS';
  }

  /// This device's terminal was revoked or deactivated: forget it and the
  /// cashier session, so the next screen is the activation one.
  Future<void> forgetTerminal() async {
    _clearSessionMemory();
    await LocalPrefs.clearAuthToken();
    await LocalPrefs.clearTerminal();
    await brandService.clear();
    subscriptionService.apply(null);
    await storeConfigService.resetForServerChange();
    notifyListeners();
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
    employeeNameAr = null;
    roleName = null;
    terminalId = null;
    sessionStoreId = null;
    permissionService.clear();
  }

  /// Drops the session because it belongs to a server the app is leaving.
  /// No server call — the caller does any best-effort sign-out first.
  Future<void> resetForServerChange() async {
    _clearSessionMemory();
    subscriptionService.apply(null);
    await brandService.clear();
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
        storeConfigService.setVatEnabled(config['vatEnabled']);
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
      List<Store> stores = await api.getStores(token: token);

      Store? preferred = preferredId != null
          ? stores.where((s) => s.id == preferredId).firstOrNull
          : null;

      // An activated terminal never guesses another branch.
      final Store? s = preferred ??
          (stores.isNotEmpty && LocalPrefs.terminalToken == null
              ? stores.first
              : null);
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
