import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../services/local_prefs.dart';
import '../services/trace_log.dart';
import '../state/auth_service.dart';
import '../state/store_config_service.dart';
import 'db/app_database.dart';
import 'local_catalog.dart';
import 'orders/local_order_service.dart';
import 'orders/order_push_service.dart';
import 'sync/catalog_sync.dart';
import 'sync/device_settings.dart';

/// The till's saved copy of the catalogue. Android and Linux only: in the
/// browser the app stays online-only and this does nothing.
class OfflineCatalog extends ChangeNotifier {
  AppDatabase? _db;
  bool _running = false;
  String? _lastError;
  DateTime? _lastRun;
  int _products = 0;

  bool get available => !kIsWeb;

  /// off, caching or full (see LocalPrefs.offlineMode). Always off in the
  /// browser, which has no saved copy.
  String get mode {
    if (!available) return 'off';
    try {
      return LocalPrefs.offlineMode;
    } catch (_) {
      return 'caching';
    }
  }

  bool get running => _running;
  String? get lastError => _lastError;
  DateTime? get lastRun => _lastRun;
  int get productCount => _products;

  AppDatabase get db => _db ??= AppDatabase();

  bool _ready = false;
  bool _offline = false;

  /// The last server call failed and the saved copy answered instead.
  bool get offline => _offline;
  void setOffline(bool v) {
    if (_offline == v) return;
    _offline = v;
    notifyListeners();
  }
  int _pending = 0;
  int _dead = 0;
  Timer? _pushTimer;

  LocalOrderService get orders => LocalOrderService(db);
  OrderPushService? _push;
  OrderPushService get push => _push ??= OrderPushService(db);

  /// Offline sales waiting to be sent, and those the server refused.
  int get pendingOrders => _pending;
  int get deadOrders => _dead;

  Future<void> refreshCounts() async {
    if (!available) return;
    try {
      _pending = await push.pendingCount();
      _dead = await push.deadCount();
    } catch (_) {}
    notifyListeners();
  }

  /// Sends waiting offline sales now (also runs every few minutes).
  Future<void> pushNow({bool force = false}) async {
    if (!available || !authService.isLoggedIn) return;
    try {
      final r = await push.run(AppConfig.apiBaseUrl, authService.token!, force: force);
      if (r.authStopped) _lastError = 'Sign in again to send offline sales';
    } catch (e) {
      TraceLog.log('Offline sale push failed: $e');
    }
    await refreshCounts();
  }

  void startPushTimer() {
    if (!available) return;
    _pushTimer ??= Timer.periodic(const Duration(minutes: 3), (_) => pushNow());
    _watchTimer ??= Timer.periodic(const Duration(seconds: 15), (_) => checkLink());
  }

  /// The server has taken this sale from the till.
  Future<bool> isSynced(String orderId) async {
    try {
      final o = await (db.select(db.localOrders)
            ..where((t) => t.orderId.equals(orderId)))
          .getSingleOrNull();
      return o == null || o.syncState == 'SYNCED';
    } catch (_) {
      return false;
    }
  }

  Timer? _watchTimer;
  bool _checking = false;

  /// Asks the server for a tiny answer so the offline banner follows the link
  /// by itself, not only on the next sale. Coming back online also sends the
  /// waiting sales.
  Future<void> checkLink() async {
    if (!available || _checking || mode == 'off') return;
    _checking = true;
    try {
      final r = await http
          .get(Uri.parse('${AppConfig.apiBaseUrl}/api/config'))
          .timeout(const Duration(seconds: 4));
      final up = r.statusCode < 500;
      final wasOffline = _offline;
      setOffline(!up);
      if (up && (wasOffline || _pending > 0)) unawaited(pushNow());
    } catch (_) {
      setOffline(true);
    } finally {
      _checking = false;
    }
  }

  /// A complete saved copy exists, so reads may fall back to it.
  bool get ready => available && _ready;

  /// The reader for the saved copy (only meaningful when [ready]).
  LocalCatalog get local => LocalCatalog(db);

  /// Checks whether the saved copy is complete. Call once at startup.
  Future<void> refreshReady() async {
    if (!available) return;
    try {
      _ready = await local.isReady();
      _products = await db.localProducts.count().getSingle();
      await refreshCounts();
    } catch (_) {
      _ready = false;
    }
    startPushTimer();
    notifyListeners();
  }

  /// Pulls the catalogue with the signed-in cashier's token. Never throws:
  /// a failure (no connection, 401) is kept in [lastError] and the saved copy
  /// stays as it was.
  Future<void> syncNow() async {
    if (!available || _running || !authService.isLoggedIn) return;
    _running = true;
    notifyListeners();
    try {
      final base = AppConfig.apiBaseUrl;
      final token = authService.token!;
      final sync = CatalogSync(db, CatalogSync.httpFeed(base, token),
          CatalogSync.httpRemovals(base, token));
      await pushNow();
      await sync.pull();
      final cfg = await fetchDeviceConfig(base, token);
      await saveDeviceSettings(db, cfg);
      final m = cfg['offlineMode']?.toString();
      if (m == 'off' || m == 'caching' || m == 'full') {
        await LocalPrefs.setOfflineMode(m!);
      }
      storeConfigService.setVatEnabled(cfg['vatEnabled']);
      storeConfigService
          .setMaxDiscountPercent(cfg['maxManualDiscountPercent']);
      _products = await db.localProducts.count().getSingle();
      _ready = await local.isReady();
      _lastError = null;
    } catch (e) {
      _lastError = '$e';
      TraceLog.log('Offline catalogue sync failed: $e');
    } finally {
      _lastRun = DateTime.now();
      _running = false;
      notifyListeners();
    }
  }
}

final offlineCatalog = OfflineCatalog();
