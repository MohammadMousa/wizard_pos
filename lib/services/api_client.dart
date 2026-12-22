import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/account_user.dart';
import '../models/auth_session.dart';
import '../models/return_order.dart';
import '../models/shift.dart';
import '../models/cart_item.dart';
import '../models/category.dart';
import '../models/company_brand.dart';
import '../models/order.dart';
import '../models/credit_customer.dart';
import '../models/pay_result.dart';
import '../models/stock_alerts.dart';
import '../models/payment_method.dart';
import '../data/local_catalog.dart';
import '../data/offline_catalog.dart';
import '../models/pos_user.dart';
import '../models/product.dart';
import '../models/product_page.dart';
import '../models/quote.dart';
import '../models/store.dart';
import '../models/today_order.dart';
import 'api_exceptions.dart';
import 'app_info.dart';
import 'local_prefs.dart';
import '../state/store_config_service.dart';
import '../state/subscription_service.dart';
import '../state/locale_service.dart';
import '../l10n/generated/app_localizations.dart';

class ApiClient {
  final http.Client _http;

  /// When set, this client talks to that server instead of the active one —
  /// used only to test and sign in to a candidate server before switching to
  /// it (see ConnectionSwitcher). The shared app client leaves it null.
  final String? _baseUrl;

  ApiClient({http.Client? httpClient, String? baseUrl})
      : _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl;

  Uri _uri(String path) =>
      Uri.parse('${_baseUrl ?? AppConfig.apiBaseUrl}$path');

  /// Reachability check for a candidate server: unauthenticated
  /// GET /api/config, 5s, no retry. Unlike [getConfig] it says *why* it
  /// failed. Returns null on success, otherwise a short human message.
  /// The raw exception text of the last failed [probe], for a "Details" view.
  String? lastProbeRaw;

  Future<String?> probe() async {
    lastProbeRaw = null;
    try {
      final resp = await _http
          .get(_uri('/api/config'))
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) {
        return 'Server answered HTTP ${resp.statusCode} — not a Waha server, or wrong base path';
      }
      final body = jsonDecode(resp.body);
      if (body is! Map) {
        return 'Server answered, but not with Waha config — wrong address?';
      }
      return null;
    } on FormatException catch (e) {
      lastProbeRaw = e.toString();
      return 'Server answered, but not with Waha config — wrong address?';
    } catch (e) {
      final t = e.toString();
      lastProbeRaw = t;
      if (t.contains('TimeoutException')) {
        return 'No answer within 5 seconds — check host, port and network';
      }
      if (t.contains('HandshakeException') || t.contains('CERTIFICATE')) {
        return 'Secure connection failed — check HTTPS vs HTTP and the certificate';
      }
      if (t.contains('Connection refused')) {
        return 'Connection refused — nothing is listening on that host/port';
      }
      if (t.contains('Failed host lookup')) {
        return 'Host not found — check the name or IP';
      }
      return 'Cannot reach the server ($t)';
    }
  }

  /// Called when the server says this terminal's credential is revoked,
  /// disabled or unknown (401 TERMINAL_REVOKED on any call). main wires it to
  /// forget the terminal and show the activation screen.
  static void Function()? onTerminalRevoked;

  /// The device's terminal credential goes on every call to the app's own
  /// server — never to a candidate server being probed (`_baseUrl` set).
  String? get _terminalToken {
    if (_baseUrl != null) return null;
    try {
      return LocalPrefs.terminalToken;
    } catch (_) {
      return null;
    }
  }

  Map<String, String> _headers({String? token}) => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (_terminalToken != null) 'X-Terminal-Token': _terminalToken!,
      };

  /// `{"error": "CODE", "message": "..."}` from the terminal calls.
  String? _errorCode(http.Response resp) {
    try {
      final body = jsonDecode(resp.body);
      return body is Map ? body['error'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  /// A revoked terminal is the same answer on every call: tell the app, then
  /// fail this call.
  void _checkRevoked(http.Response resp) {
    if (resp.statusCode == 401 && _baseUrl == null && _errorCode(resp) == 'TERMINAL_REVOKED') {
      onTerminalRevoked?.call();
      throw TerminalSetupException(
          401, _extractMessage(resp), 'TERMINAL_REVOKED');
    }
  }

  static const _refusalCodes = {
    'SUBSCRIPTION_SUSPENDED',
    'SUBSCRIPTION_RESTRICTED',
    'PLAN_LIMIT_REACHED',
    'FEATURE_NOT_IN_PLAN',
  };

  SubscriptionRefusedException _refusal(int status, String code) {
    final l10n = lookupAppLocalizations(localeService.locale);
    return SubscriptionRefusedException(
        status,
        switch (code) {
          'SUBSCRIPTION_SUSPENDED' => l10n.subSuspended,
          'SUBSCRIPTION_RESTRICTED' => l10n.subRestrictedRefusal,
          'PLAN_LIMIT_REACHED' => l10n.subLimitReached,
          _ => l10n.subFeatureMissing,
        },
        code);
  }

  /// A subscription or plan refusal reads the same on every call.
  void _checkRefused(http.Response resp) {
    if (resp.statusCode != 403 && resp.statusCode != 409) return;
    final code = _errorCode(resp);
    if (code == null || !_refusalCodes.contains(code)) return;
    if (code == 'SUBSCRIPTION_SUSPENDED' && _baseUrl == null) {
      subscriptionService.markSuspended();
    }
    throw _refusal(resp.statusCode, code);
  }

  /// No new sale while the company is suspended. Asks the server first, so a
  /// lifted suspension is picked up at once; without a connection the last
  /// answer stands.
  Future<void> _guardNewSale(String? token) async {
    if (!subscriptionService.suspended) return;
    await refreshSubscription(token);
    if (subscriptionService.suspended) {
      throw _refusal(403, 'SUBSCRIPTION_SUSPENDED');
    }
  }

  /// Quiet when it fails: the saved state stays.
  Future<void> refreshSubscription(String? token) async {
    if (token == null) return;
    try {
      final session = await posMe(token);
      subscriptionService.apply(session.subscription);
    } catch (_) {}
  }

  /// Every non-2xx body is {"message": "..."}. Pulls that out, falling back
  /// to a generic string if the body doesn't parse.
  String _extractMessage(http.Response resp) {
    try {
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      return body['message'] as String? ??
          'Request failed (${resp.statusCode})';
    } catch (_) {
      return 'Request failed (${resp.statusCode})';
    }
  }

  /// Turns a failed login response into the specific exception: locked
  /// (429/423 or code ACCOUNT_LOCKED), wrong credentials with tries left, or
  /// the plain 401 an older backend sends. Reads snake_case and camelCase.
  ApiException _loginFailure(http.Response resp) {
    final msg = _extractMessage(resp);
    Map<String, dynamic> body = const {};
    try {
      body = jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {}
    int? intOf(String a, String b) {
      final v = body[a] ?? body[b];
      return v is num ? v.toInt() : null;
    }

    final code = body['code'];
    if (code == 'ACCOUNT_LOCKED' ||
        code == 'TOO_MANY_REQUESTS' ||
        resp.statusCode == 429 ||
        resp.statusCode == 423) {
      return AccountLockedException(resp.statusCode, msg,
          code: code is String ? code : null,
          retryAfterSeconds:
              intOf('retry_after_seconds', 'retryAfterSeconds') ??
                  int.tryParse(resp.headers['retry-after'] ?? ''));
    }
    if (resp.statusCode == 401) {
      return InvalidCredentialsException(401, msg,
          attemptsRemaining: intOf('attempts_remaining', 'attemptsRemaining'),
          maxAttempts: intOf('max_attempts', 'maxAttempts'));
    }
    return UnknownApiException(resp.statusCode, msg);
  }

  // Bounds every request the same way getConfig() already bounds itself.
  // Without this, a TCP connection that hangs rather than refuses (typical
  // of a real public IP behind a firewall/NAT, unlike a local address that
  // fails instantly) leaves `await request()` unresolved forever — no
  // exception ever fires, so callers' try/catch never triggers. On kiosk
  // startup that means main.dart's `await resolveStartupAuth(...)` (via
  // kioskLogin) never returns, runApp() is never called, and the native
  // splash stays up indefinitely — indistinguishable from a native crash,
  // but reproducible on any device/hardware pointed at an unreachable host.
  //
  // Retries once on any failure (timeout or otherwise) before giving up.
  // Real-world symptom this fixes: the first request in a fresh app
  // session pays for DNS + TCP + TLS setup, which can occasionally cross
  // the 8s bound on real kiosk/phone WiFi even though the backend itself
  // is healthy — the user was manually doing this exact retry by hand
  // (tapping "try again" and it working instantly the second time). One
  // bounded retry here does that automatically, in the one place every
  // endpoint already routes through, instead of patching each call site.
  // Does not retry a successful response with a non-2xx status — those
  // aren't exceptions here, each caller's own statusCode check handles
  // them; this only covers connection/timeout-class failures.
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response resp;
    try {
      resp = await request().timeout(const Duration(seconds: 8));
    } catch (first) {
      // With a saved copy to fall back on there is no point waiting twice.
      if (offlineCatalog.ready) throw NetworkException(first);
      try {
        return await _sendChecked(request);
      } catch (e) {
        if (e is TerminalSetupException) rethrow;
        throw NetworkException(e);
      }
    }
    _checkRevoked(resp);
    _checkRefused(resp);
    return resp;
  }

  Future<http.Response> _sendChecked(
      Future<http.Response> Function() request) async {
    final resp = await request().timeout(const Duration(seconds: 8));
    _checkRevoked(resp);
    _checkRefused(resp);
    return resp;
  }

  // ---- Auth --------------------------------------------------------

  // POST /api/pos/auth/login — a cashier signs in on a provisioned POS
  // terminal. The terminal (and organization) are configured once on this
  // device; the cashier types only a username and PIN. The PIN is sent and
  // forgotten — never stored.
  Future<AuthSession> posLogin(String username, String pinCode,
      {int? organizationId,
      int? terminalId,
      String? companyCode,
      String? deviceId,
      String? deviceName,
      Map<String, String>? sessionProperties}) async {
    final resp = await _send(
      () => _http.post(
        _uri('/api/pos/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'username': username,
          'pinCode': pinCode,
          if (organizationId != null) 'organizationId': organizationId,
          if (terminalId != null) 'terminalId': terminalId,
          // First sign-in on a device with no terminal credential: the
          // server registers the terminal in the cashier's branch.
          if (companyCode != null && companyCode.isNotEmpty)
            'companyCode': companyCode,
          if (deviceId != null) 'deviceId': deviceId,
          if (deviceName != null) 'deviceName': deviceName,
          'appVersion': AppInfo.version,
          if (sessionProperties != null) 'sessionProperties': sessionProperties,
        }),
      ),
    );
    if (resp.statusCode == 200) {
      return AuthSession.fromJson(jsonDecode(resp.body) as Map<String, dynamic>,
          usernameOverride: username);
    }
    final code = _errorCode(resp);
    if (code != null && _terminalCodes.contains(code)) {
      throw TerminalSetupException(resp.statusCode, _extractMessage(resp), code);
    }
    if (resp.statusCode == 403 || resp.statusCode == 409) {
      // Wrong terminal / cashier not assigned to its branch: a plain message.
      throw UnknownApiException(resp.statusCode, _extractMessage(resp));
    }
    throw _loginFailure(resp);
  }

  static const _terminalCodes = {
    'CODE_INVALID',
    'CODE_EXPIRED',
    'CODE_USED',
    'RATE_LIMITED',
    'COMPANY_REQUIRED',
    'ACCOUNT_BRANCH_AMBIGUOUS',
    'ACCOUNT_BRANCH_MISSING',
    'SELF_REGISTRATION_OFF',
    'TERMINAL_REVOKED',
    'TOO_MANY_TERMINALS',
    'NO_FREE_DEVICE_NUMBER',
  };

  // POST /api/pos/activate (public) — trades a one-time device code from the
  // portal for this terminal's credential.
  Future<TerminalActivation> activateTerminal(String code,
      {required String deviceId, required String deviceName}) async {
    final resp = await _send(() => _http.post(
          _uri('/api/pos/activate'),
          headers: _headers(),
          body: jsonEncode({
            'code': code,
            'deviceId': deviceId,
            'deviceName': deviceName,
            'appVersion': AppInfo.version,
          }),
        ));
    if (resp.statusCode == 200) {
      return TerminalActivation.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final err = _errorCode(resp);
    throw TerminalSetupException(resp.statusCode, _extractMessage(resp),
        err ?? (resp.statusCode == 429 ? 'RATE_LIMITED' : 'CODE_INVALID'));
  }

  // GET /api/public/deployment — one company on this server, or many.
  Future<Deployment> getDeployment() async {
    final resp = await _send(
        () => _http.get(_uri('/api/public/deployment'), headers: _headers()));
    if (resp.statusCode != 200) {
      throw UnknownApiException(resp.statusCode, _extractMessage(resp));
    }
    return Deployment.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  // GET /api/pos/auth/me — validates the cached token on app start
  Future<AuthSession> posMe(String token) async {
    final resp = await _send(
      () => _http.get(_uri('/api/pos/auth/me'), headers: {
        ..._headers(token: token),
        'X-App-Version': AppInfo.version,
      }),
    );
    if (resp.statusCode == 200) {
      return AuthSession.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/pos/auth/logout
  Future<void> posLogout(String token) async {
    final resp = await _send(
      () => _http.post(_uri('/api/pos/auth/logout'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) return;
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // ---- Cashier shifts (the drawer of this terminal) ---------------------

  Never _shiftFailure(http.Response resp) {
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // GET /api/pos/shifts/current — { open, shift?, mine? }
  Future<ShiftStatus> shiftCurrent(String token) async {
    final resp = await _send(() => _http.get(_uri('/api/pos/shifts/current'),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return ShiftStatus.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    _shiftFailure(resp);
  }

  // POST /api/pos/shifts/open — [clientRef] makes a retry safe (same shift back)
  Future<Shift> shiftOpen(String token,
      {required double openingFloat, required String clientRef}) async {
    final resp = await _send(() => _http.post(_uri('/api/pos/shifts/open'),
        headers: _headers(token: token),
        body: jsonEncode(
            {'openingFloat': openingFloat, 'clientRef': clientRef})));
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      return Shift.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    _shiftFailure(resp);
  }

  // POST /api/pos/shifts/current/movements — type PAID_IN | PAID_OUT
  Future<Shift> shiftMovement(String token,
      {required String type,
      required double amount,
      required String reason}) async {
    final resp = await _send(() => _http.post(
        _uri('/api/pos/shifts/current/movements'),
        headers: _headers(token: token),
        body: jsonEncode({'type': type, 'amount': amount, 'reason': reason})));
    if (resp.statusCode == 200) {
      return Shift.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    _shiftFailure(resp);
  }

  // POST /api/pos/shifts/current/close — returns the closed shift with its
  // expected cash, counted cash and the difference.
  Future<Shift> shiftClose(String token,
      {required double countedCash, String? note}) async {
    final resp =
        await _send(() => _http.post(_uri('/api/pos/shifts/current/close'),
            headers: _headers(token: token),
            body: jsonEncode({
              'countedCash': countedCash,
              if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
            })));
    if (resp.statusCode == 200) {
      return Shift.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    _shiftFailure(resp);
  }

  // ---- Customer returns -------------------------------------------------

  // GET /api/orders/{id}/returns — what the order took and what can still be
  // returned. Needs the CREATE_RETURNS permission for the order's branch.
  Future<ReturnableOrder> orderReturns(String token, String orderId) async {
    final resp = await _send(() => _http.get(
        _uri('/api/orders/$orderId/returns'),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return ReturnableOrder.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    if (resp.statusCode == 404) throw OrderNotFoundException(404, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/orders/{id}/returns — [clientRef] makes a retry safe: the same
  // reference gives the same return back (alreadySaved) instead of refunding
  // twice. Each line is {productId, quantity, restock}.
  Future<ReturnResult> createReturn(String token, String orderId,
      {required String reason,
      String? note,
      required String clientRef,
      required List<Map<String, dynamic>> lines}) async {
    final resp = await _send(() => _http.post(
        _uri('/api/orders/$orderId/returns'),
        headers: _headers(token: token),
        body: jsonEncode({
          'reason': reason,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          'clientRef': clientRef,
          'lines': lines,
        })));
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      return ReturnResult.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/orders/{id}/exchange — return items and sell new ones in one
  // step; the credit note pays the new sale. The same [clientRef] again gives
  // the same result (alreadySaved).
  Future<ExchangeResult> exchangeOrder(String token, String orderId,
      {required String reason,
      String? note,
      required String clientRef,
      required List<Map<String, dynamic>> returnLines,
      required List<Map<String, dynamic>> newItems}) async {
    await _guardNewSale(token);
    final resp = await _send(() => _http.post(
        _uri('/api/orders/$orderId/exchange'),
        headers: _headers(token: token),
        body: jsonEncode({
          'reason': reason,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          'clientRef': clientRef,
          'returnLines': returnLines,
          'newItems': newItems,
        })));
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      return ExchangeResult.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // GET /api/pos/orders/lookup?invoice= — find the order to return by the
  // invoice number (or order id). Branch-limited; 404 means no such order.
  Future<List<InvoiceHit>> searchInvoices(String token, String number) async {
    final resp = await _send(() => _http.get(
        _uri('/api/pos/orders/lookup')
            .replace(queryParameters: {'invoice': number}),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return [
        InvoiceHit.fromJson(jsonDecode(resp.body) as Map<String, dynamic>)
      ];
    }
    if (resp.statusCode == 404) return const [];
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // GET /api/config — public, no auth. Returns system_properties as key→value map.
  Future<Map<String, String>> getConfig({int? orgId}) async {
    try {
      final uri = orgId == null
          ? _uri('/api/config')
          : _uri('/api/config').replace(queryParameters: {'orgId': '$orgId'});
      final resp = await _http.get(uri).timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final raw = jsonDecode(resp.body) as Map<String, dynamic>;
        return raw.map((k, v) => MapEntry(k, v.toString()));
      }
    } catch (_) {}
    return {};
  }

  // GET /api/stores
  Future<List<Store>> getStores({String? token}) async {
    final resp = await _send(() =>
        _http.get(_uri('/api/stores'), headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list
          .map((e) => Store.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/stores/admin — admin variant; returns full store tree including
  // non-public nodes. Requires MANAGE_STORES permission on the server.
  Future<List<Store>> getAdminStores(String token) async {
    final resp = await _send(
      () =>
          _http.get(_uri('/api/stores/admin'), headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list
          .map((e) => Store.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 401) throw UnauthorizedException(401, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // ---- Products ------------------------------------------------------

  // When the server cannot be reached and the till holds a complete saved
  // copy, answer from it; otherwise the connection error stands.
  Future<T> _orLocal<T>(Future<T> Function() online,
      Future<T> Function(LocalCatalog c) local,
      {bool localFirstOk = true}) async {
    final mode = offlineCatalog.mode;
    if (mode == 'off') return online();
    // Full: the saved copy answers first, so the till is quick on any link;
    // anything it cannot answer goes to the server.
    if (mode == 'full' && localFirstOk && offlineCatalog.ready) {
      try {
        return await local(offlineCatalog.local);
      } catch (_) {}
    }
    try {
      final r = await online();
      offlineCatalog.setOffline(false);
      return r;
    } on NetworkException {
      if (!offlineCatalog.ready) rethrow;
      offlineCatalog.setOffline(true);
      return local(offlineCatalog.local);
    }
  }

  // True for a sale made on this till while offline (kept in its own database,
  // so the server knows nothing about it until it is sent).
  Future<bool> _isLocalOrder(String orderId) async {
    if (!offlineCatalog.ready) return false;
    try {
      return await offlineCatalog.orders.isLocal(orderId);
    } catch (_) {
      return false;
    }
  }

  // GET /api/products/barcode/{barcode}?storeId={id}
  Future<Product> getProductByBarcode(String barcode, int storeId,
          {String? token}) =>
      _orLocal(() => _getProductByBarcode(barcode, storeId, token: token),
          (c) async {
        final p = await c.findByBarcode(barcode);
        if (p == null) throw ProductNotFoundException(404, 'Product not found');
        return p;
      });

  Future<Product> _getProductByBarcode(String barcode, int storeId,
      {String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri(
          '/api/products/barcode/${Uri.encodeComponent(barcode)}',
        ).replace(queryParameters: {'storeId': '$storeId'}),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      return Product.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 404) throw ProductNotFoundException(404, msg);
    if (resp.statusCode == 409) throw ProductNotSellableException(409, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  /// GET /api/public/brand — the company's name in each language, the full
  /// address of its logo and its chosen look. Null when the call fails.
  Future<CompanyBrand?> publicBrand(String companyCode) async {
    if (companyCode.trim().isEmpty) return null;
    final resp = await _send(() => _http.get(_uri('/api/public/brand')
        .replace(queryParameters: {'companyCode': companyCode.trim()})));
    if (resp.statusCode != 200) return null;
    final body = jsonDecode(resp.body);
    if (body is! Map) return null;
    String text(String key) => (body[key] as String?)?.trim() ?? '';
    final logo = text('logoUrl');
    return CompanyBrand(
      code: companyCode.trim(),
      nameEn: text('nameEn'),
      nameAr: text('nameAr'),
      logoUrl: logo.isEmpty
          ? null
          : logo.startsWith('http')
              ? logo
              : _uri(logo).toString(),
      themeKey: text('themeKey').isEmpty ? null : text('themeKey'),
    );
  }

  // GET /api/products?storeId=&page=&size=&categoryId=&sort=
  Future<ProductPage> getProducts({
    int? storeId,
    int page = 0,
    int size = 50,
    String? token,
    int? categoryId,
    String? sort,
  }) =>
      _orLocal(
          () => _getProducts(
              storeId: storeId,
              page: page,
              size: size,
              token: token,
              categoryId: categoryId,
              sort: sort),
          (c) => c.browse(categoryId: categoryId, page: page, size: size));

  Future<ProductPage> _getProducts({
    int? storeId,
    int page = 0,
    int size = 50,
    String? token,
    int? categoryId,
    String? sort,
  }) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/products').replace(queryParameters: {
          if (storeId != null) 'storeId': '$storeId',
          'page': '$page',
          'size': '$size',
          if (categoryId != null) 'categoryId': '$categoryId',
          if (sort != null) 'sort': sort,
        }),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      return ProductPage.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/products/search?q=&storeId=&page=&size=
  Future<ProductPage> searchProducts({
    required String q,
    int? storeId,
    int page = 0,
    int size = 50,
    String? token,
  }) =>
      _orLocal(
          () => _searchProducts(
              q: q, storeId: storeId, page: page, size: size, token: token),
          (c) => c.search(q, page: page, size: size));

  Future<ProductPage> _searchProducts({
    required String q,
    int? storeId,
    int page = 0,
    int size = 50,
    String? token,
  }) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/products/search').replace(queryParameters: {
          'q': q,
          if (storeId != null) 'storeId': '$storeId',
          'page': '$page',
          'size': '$size',
        }),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      return ProductPage.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/categories/summary — how many products "All" lists.
  Future<int?> getAllProductCount(
      {required int storeId, String? token}) async {
    final resp = await _send(() => _http.get(
        _uri('/api/categories/summary')
            .replace(queryParameters: {'storeId': '$storeId'}),
        headers: _headers(token: token)));
    if (resp.statusCode != 200) return null;
    return ((jsonDecode(resp.body) as Map)['allProductCount'] as num?)?.toInt();
  }

  // GET /api/pos/orders — today's orders of this till, or of the branch.
  Future<TodayOrdersPage> getTodayOrders(String token,
      {bool wholeBranch = false, int page = 0, int size = 30}) async {
    final resp = await _send(() => _http.get(
        _uri('/api/pos/orders').replace(queryParameters: {
          'scope': wholeBranch ? 'branch' : 'terminal',
          'page': '$page',
          'size': '$size',
        }),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      final j = jsonDecode(resp.body) as Map<String, dynamic>;
      return TodayOrdersPage([
        for (final o in (j['items'] as List? ?? []))
          TodayOrder.fromJson((o as Map).cast<String, dynamic>())
      ], (j['totalCount'] as num?)?.toInt() ?? 0);
    }
    if (resp.statusCode == 401) {
      throw UnauthorizedException(401, _extractMessage(resp));
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/categories?storeId=
  Future<List<Category>> getCategories(
          {required int storeId, String? token}) =>
      _orLocal(() => _getCategories(storeId: storeId, token: token),
          (c) => c.categories());

  Future<List<Category>> _getCategories(
      {required int storeId, String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/categories')
            .replace(queryParameters: {'storeId': '$storeId'}),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/products/{id}
  Future<Product> getProductDetail(int id, {String? token}) =>
      _orLocal(() => _getProductDetail(id, token: token), (c) async {
        final p = await c.productDetail(id);
        if (p == null) throw ProductNotFoundException(404, 'Product not found');
        return p;
      });

  Future<Product> _getProductDetail(int id, {String? token}) async {
    final resp = await _send(() =>
        _http.get(_uri('/api/products/$id'), headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return Product.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 404) throw ProductNotFoundException(404, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // ---- Payment methods -----------------------------------------------

  // GET /api/payment-methods?storeId=&mode=
  Future<List<PaymentMethod>> getPaymentMethods(
          {required String mode, int? storeId, String? token}) =>
      _orLocal(
          () => _getPaymentMethods(mode: mode, storeId: storeId, token: token),
          (c) => c.cashMethods(),
          localFirstOk: false);

  Future<List<PaymentMethod>> _getPaymentMethods(
      {required String mode, int? storeId, String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/payment-methods').replace(queryParameters: {
          'mode': mode,
          if (storeId != null) 'storeId': '$storeId',
        }),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list
          .map((e) => PaymentMethod.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // PUT /api/config — update system properties (requires MANAGE_STORES)
  Future<void> updateConfig(Map<String, String> updates,
      {required String token}) async {
    final resp = await _send(
      () => _http.put(
        _uri('/api/config'),
        headers: _headers(token: token),
        body: jsonEncode(updates),
      ),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/payment-methods/admin?storeId= — all methods with store active state
  Future<List<AdminPaymentMethodView>> getAdminPaymentMethods(
      {int? storeId, String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/payment-methods/admin').replace(queryParameters: {
          if (storeId != null) 'storeId': '$storeId',
        }),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list
          .map(
              (e) => AdminPaymentMethodView.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // PUT /api/payment-methods/{id}/store-active?active=&storeId=
  Future<void> setPaymentMethodStoreActive(int id,
      {required bool active, int? storeId, String? token}) async {
    final resp = await _send(
      () => _http.put(
        _uri('/api/payment-methods/$id/store-active').replace(queryParameters: {
          'active': '$active',
          if (storeId != null) 'storeId': '$storeId',
        }),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // ---- Cart / order ----------------------------------------------------

  /// 422 {error, message}: a refused coupon (COUPON_*) or a zero total.
  void _throwIfCouponRejected(http.Response resp, String msg) {
    String code = '';
    try {
      final body = jsonDecode(resp.body);
      if (body is Map && body['error'] != null) code = body['error'].toString();
    } catch (_) {}
    if (code.startsWith('DISCOUNT_')) {
      throw DiscountRejectedException(resp.statusCode, msg, code);
    }
    if (resp.statusCode != 422) return;
    throw CouponRejectedException(422, msg, code);
  }

  // POST /api/orders/quote
  Future<Quote> quote(List<CartItem> items,
          {int? storeId,
          String? token,
          String? couponCode,
          double? discountPercent,
          String? username}) =>
      _orLocal(
          () => _quote(items,
              storeId: storeId,
              token: token,
              couponCode: couponCode,
              discountPercent: discountPercent,
              username: username),
          (c) => offlineCatalog.orders
              .quote(items, discountPercent: discountPercent),
          localFirstOk: couponCode == null);

  Future<Quote> _quote(List<CartItem> items,
      {int? storeId,
      String? token,
      String? couponCode,
      double? discountPercent,
      String? username}) async {
    final resp = await _send(
      () => _http.post(
        _uri('/api/orders/quote'),
        headers: _headers(token: token),
        body: jsonEncode({
          if (storeId != null) 'storeId': storeId,
          if (couponCode != null) 'couponCode': couponCode,
          if (discountPercent != null)
            'manualDiscountPercent': discountPercent,
          if (username != null && username.isNotEmpty) 'username': username,
          'items': items.map((e) => e.toOrderLine()).toList(),
        }),
      ),
    );
    if (resp.statusCode == 200) {
      final j = jsonDecode(resp.body) as Map<String, dynamic>;
      storeConfigService.setVatEnabled(j['vatEnabled']);
      return Quote.fromJson(j);
    }
    final msg = _extractMessage(resp);
    _throwIfCouponRejected(resp, msg);
    if (resp.statusCode == 409) throw ProductNotSellableException(409, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/orders
  Future<WahaOrder> createOrder(
    String orderId,
    List<CartItem> items, {
    int? storeId,
    String? username,
    String? token,
    String? couponCode,
    double? discountPercent,
  }) async {
    await _guardNewSale(token);
    return _orLocal(
          () => _createOrder(orderId, items,
              storeId: storeId,
              username: username,
              token: token,
              couponCode: couponCode,
              discountPercent: discountPercent),
          (c) => offlineCatalog.orders.createOrder(orderId, items,
              username: username, discountPercent: discountPercent),
          localFirstOk: couponCode == null);
  }

  Future<WahaOrder> _createOrder(
    String orderId,
    List<CartItem> items, {
    int? storeId,
    String? username,
    String? token,
    String? couponCode,
    double? discountPercent,
  }) async {
    final resp = await _send(
      () => _http.post(
        _uri('/api/orders'),
        headers: _headers(token: token),
        body: jsonEncode({
          if (storeId != null) 'storeId': storeId,
          'orderId': orderId,
          if (username != null && username.isNotEmpty) 'username': username,
          if (couponCode != null) 'couponCode': couponCode,
          if (discountPercent != null)
            'manualDiscountPercent': discountPercent,
          'items': items.map((e) => e.toOrderLine()).toList(),
        }),
      ),
    );
    if (resp.statusCode == 200) {
      final j = jsonDecode(resp.body) as Map<String, dynamic>;
      storeConfigService.setVatEnabled(j['vatEnabled']);
      return WahaOrder.fromJson(j);
    }
    final msg = _extractMessage(resp);
    _throwIfCouponRejected(resp, msg);
    if (resp.statusCode == 409) throw ProductNotSellableException(409, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // GET /api/orders?storeId=&page=&size= — paginated order history, newest first
  Future<List<WahaOrder>> getOrderHistory(String token,
      {int? storeId, int page = 0, int size = 10}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/orders').replace(queryParameters: {
          if (storeId != null) 'storeId': '$storeId',
          'page': '$page',
          'size': '$size',
        }),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list
          .map((e) => WahaOrder.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // DELETE /api/orders/{id} — user cancellation (CREATED only)
  Future<void> cancelOrder(String token, String orderId) async {
    if (await _isLocalOrder(orderId)) {
      return offlineCatalog.orders.cancel(orderId);
    }
    final resp = await _send(
      () => _http.delete(_uri('/api/orders/$orderId'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200 || resp.statusCode == 204) return;
    final msg = _extractMessage(resp);
    if (resp.statusCode == 404) throw OrderNotFoundException(404, msg);
    if (resp.statusCode == 409) throw OrderAlreadyPaidException(409, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/orders/{id}/pay — Kiosk simulated
  // The backend requires the cashier's session for this call.
  Future<PayResult> pay(String orderId,
      {String? simulateOutcome,
      String? method,
      double? tendered,
      double? amount,
      int? customerId,
      String? token}) async {
    if (await _isLocalOrder(orderId)) {
      if (method == null || method == 'cash') {
        final r = await offlineCatalog.orders
            .payCash(orderId, tendered: tendered, amount: amount);
        if (r.paid) offlineCatalog.pushNow();
        offlineCatalog.refreshCounts();
        return r;
      }
      await _handOver(orderId, token);
    }
    final resp = await _send(
      () => _http.post(
        _uri('/api/orders/$orderId/pay'),
        headers: _headers(token: token),
        body: jsonEncode({
          if (simulateOutcome != null) 'simulateOutcome': simulateOutcome,
          if (method != null) 'method': method,
          if (tendered != null) 'tendered': tendered,
          // One part of a split payment; left out = everything still unpaid.
          if (amount != null) 'amount': amount,
          // On account: the customer who owes it (customers.id).
          if (customerId != null) 'customerId': customerId,
        }),
      ),
    );
    if (resp.statusCode == 200) {
      return PayResult.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 404) throw OrderNotFoundException(404, msg);
    if (resp.statusCode == 409) throw OrderAlreadyPaidException(409, msg);
    // 400: e.g. cash received is less than the total, or cash is not
    // enabled for this branch — the message says which.
    throw UnknownApiException(resp.statusCode, msg);
  }

  // GET /api/admin/inventory/alerts — counts for the stock badge (needs
  // VIEW_INVENTORY or VIEW_INVENTORY_REPORTS).
  Future<StockAlerts> getStockAlerts({String? token}) async {
    final resp = await _send(() => _http.get(
        _uri('/api/admin/inventory/alerts'),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return StockAlerts.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/admin/inventory/low-stock
  Future<List<LowStockItem>> getLowStock(String lang, {String? token}) async {
    final resp = await _send(() => _http.get(
        _uri('/api/admin/inventory/low-stock'),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      final items = (jsonDecode(resp.body) as Map)['items'] as List? ?? [];
      return [
        for (final e in items)
          LowStockItem.from((e as Map).cast<String, dynamic>(), lang)
      ];
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/admin/inventory/batches?status=EXPIRING (expired ones included)
  Future<List<ExpiringBatch>> getExpiringBatches(String lang,
      {String? token}) async {
    final resp = await _send(() => _http.get(
        _uri('/api/admin/inventory/batches')
            .replace(queryParameters: {'status': 'EXPIRING', 'size': '50'}),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      final items = (jsonDecode(resp.body) as Map)['items'] as List? ?? [];
      return [
        for (final e in items)
          ExpiringBatch.from((e as Map).cast<String, dynamic>(), lang)
      ];
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/admin/customers?search= — customers for a sale on account
  // (needs SELL_ON_CREDIT). Not the same people as searchPosUsers.
  Future<List<CreditCustomer>> searchCreditCustomers(String q,
      {String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/admin/customers')
            .replace(queryParameters: {'search': q, 'active': 'true', 'size': '20'}),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      final body = jsonDecode(resp.body);
      final items = body is Map ? (body['items'] as List<dynamic>? ?? []) : body as List<dynamic>;
      return items
          .map((e) => CreditCustomer.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/pos/users?q= — find a customer (2+ characters; needs a cashier
  // signed in on a terminal).
  Future<List<PosUser>> searchPosUsers(String q, {String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/pos/users').replace(queryParameters: {'q': q}),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      return (jsonDecode(resp.body) as List<dynamic>)
          .map((e) => PosUser.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // POST /api/pos/users — create a customer. A duplicate (409) returns the
  // customer that already exists, so the cashier can simply use it.
  Future<PosUser> createPosUser(
      {required String name, String? phone, String? email, String? token}) async {
    final resp = await _send(
      () => _http.post(
        _uri('/api/pos/users'),
        headers: _headers(token: token),
        body: jsonEncode({
          'name': name,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
          if (email != null && email.isNotEmpty) 'email': email,
        }),
      ),
    );
    if (resp.statusCode == 201 || resp.statusCode == 200) {
      return PosUser.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    if (resp.statusCode == 409) {
      try {
        final c = (jsonDecode(resp.body) as Map<String, dynamic>)['customer'];
        if (c is Map<String, dynamic>) return PosUser.fromJson(c);
      } catch (_) {}
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/pos/users/{username}/summary — sales history of a customer.
  Future<PosUserSummary> getPosUserSummary(String username,
      {String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/pos/users/${Uri.encodeComponent(username)}/summary'),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 200) {
      return PosUserSummary.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // A sale saved on the till first must exist on the server before a card or
  // link payment can start. The server gets the same sale under the same id;
  // the saved one is removed once the server has it. A sale with a cash part
  // already taken stays local and must be finished in cash.
  Future<void> _handOver(String orderId, String? token) async {
    if (!await _isLocalOrder(orderId)) return;
    final sale = await offlineCatalog.orders.forServer(orderId);
    if (sale == null) {
      throw UnknownApiException(
          409, 'Part of this sale was paid in cash: finish it in cash');
    }
    try {
      await _createOrder(orderId, sale.items,
          storeId: sale.storeId,
          username: sale.username,
          token: token,
          discountPercent: sale.discountPercent);
    } on NetworkException {
      throw UnknownApiException(
          503, 'Card payment needs a connection to the server');
    }
    await offlineCatalog.orders.cancel(orderId);
    offlineCatalog.refreshCounts();
  }

  // POST /api/orders/{id}/payment-session
  // providerMode: 'REDIRECT' (browser redirect).
  Future<PaymentSessionResult> createPaymentSession(String orderId,
      {required String provider,
      required String providerMode,
      double? amount,
      String? token}) async {
    await _handOver(orderId, token);
    final resp = await _send(
      () => _http.post(
        _uri('/api/orders/$orderId/payment-session'),
        headers: _headers(token: token),
        body: jsonEncode({
          'provider': provider,
          'providerMode': providerMode,
          if (amount != null) 'amount': amount,
        }),
      ),
    );
    if (resp.statusCode == 200) {
      return PaymentSessionResult.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 404) throw OrderNotFoundException(404, msg);
    if (resp.statusCode == 409) throw OrderAlreadyPaidException(409, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/orders/{id}/terminal-session — asks the card reader for a part
  // (or everything still unpaid when [amount] is null).
  Future<TerminalSession> createTerminalSession(String orderId,
      {double? amount, String? token}) async {
    await _handOver(orderId, token);
    final resp = await _send(
      () => _http.post(
        _uri('/api/orders/$orderId/terminal-session'),
        headers: _headers(token: token),
        body: jsonEncode({if (amount != null) 'amount': amount}),
      ),
    );
    if (resp.statusCode == 200) {
      return TerminalSession.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 409) throw OrderAlreadyPaidException(409, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // POST /api/terminal-sessions/{id}/confirm — what the card reader app sends
  // after a tap. Used only by the demo card reader.
  Future<void> confirmTerminalSession(String id,
      {required String authCode,
      Map<String, Object?>? notes,
      String? token}) async {
    final resp = await _send(
      () => _http.post(
        _uri('/api/terminal-sessions/$id/confirm'),
        headers: _headers(token: token),
        body: jsonEncode({'authCode': authCode, if (notes != null) 'notes': notes}),
      ),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/terminal-sessions/{id}
  Future<TerminalSession> getTerminalSession(String id, {String? token}) async {
    final resp = await _send(
      () => _http.get(_uri('/api/terminal-sessions/$id'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) {
      return TerminalSession.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // POST /api/terminal-sessions/{id}/cancel
  Future<void> cancelTerminalSession(String id, {String? token}) async {
    await _send(
      () => _http.post(_uri('/api/terminal-sessions/$id/cancel'),
          headers: _headers(token: token)),
    );
  }

  // GET /api/orders/{id}
  Future<WahaOrder> getOrder(String orderId, {String? token}) async {
    if (await _isLocalOrder(orderId)) {
      final o = await offlineCatalog.orders.getOrder(orderId);
      if (o != null) return o;
    }
    final resp = await _send(() => _http.get(_uri('/api/orders/$orderId'),
        headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return WahaOrder.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    final msg = _extractMessage(resp);
    if (resp.statusCode == 404) throw OrderNotFoundException(404, msg);
    throw UnknownApiException(resp.statusCode, msg);
  }

  // ── Odoo admin endpoints ──────────────────────────────────────────────────

  Future<Map<String, dynamic>> odooStatus(String token, {int? storeId}) async {
    final uri = _uri('/api/admin/odoo/status').replace(
        queryParameters: storeId != null ? {'storeId': '$storeId'} : null);
    final resp =
        await _send(() => _http.get(uri, headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<void> oodooConfigure(
      String token, String baseUrl, String apiKey, String username,
      {String? customerOverride, int? storeId}) async {
    final uri = _uri('/api/admin/odoo/configure').replace(
        queryParameters: storeId != null ? {'storeId': '$storeId'} : null);
    final body = <String, dynamic>{
      'baseUrl': baseUrl,
      'apiKey': apiKey,
      'username': username,
      if (customerOverride != null && customerOverride.isNotEmpty)
        'customerOverride': customerOverride,
    };
    final resp = await _send(
      () => _http.post(uri,
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode != 200) {
      throw UnknownApiException(resp.statusCode, _extractMessage(resp));
    }
  }

  Future<int> oodooPullCategories(String token, {int? storeId}) async {
    final uri = _uri('/api/admin/odoo/pull/categories').replace(
        queryParameters: storeId != null ? {'storeId': '$storeId'} : null);
    final resp =
        await _send(() => _http.post(uri, headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return (jsonDecode(resp.body) as Map<String, dynamic>)['pulled']
              as int? ??
          0;
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  /// Returns (pulled, visible) — pulled = new/updated from Odoo, visible = total accessible to store.
  Future<(int, int)> oodooPullProducts(String token, {int? storeId}) async {
    final uri = _uri('/api/admin/odoo/pull/products').replace(
        queryParameters: storeId != null ? {'storeId': '$storeId'} : null);
    final resp =
        await _send(() => _http.post(uri, headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      return (body['pulled'] as int? ?? 0, body['visible'] as int? ?? 0);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<int> oodooPushOrders(String token, {int? storeId}) async {
    final uri = _uri('/api/admin/odoo/push/orders').replace(
        queryParameters: storeId != null ? {'storeId': '$storeId'} : null);
    final resp =
        await _send(() => _http.post(uri, headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      return (jsonDecode(resp.body) as Map<String, dynamic>)['pushed']
              as int? ??
          0;
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // ---- Resource Library -----------------------------------------------

  Future<List<ResourceDirectory>> getDirectories(
      String store, String token) async {
    final resp = await _send(
      () => _http.get(_uri('/api/resources/$store/directories'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) {
      return (jsonDecode(resp.body) as List)
          .map((e) => ResourceDirectory.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<ResourceDirectory> createDirectory(
      String store, String name, String token) async {
    final resp = await _send(
      () => _http.post(
        _uri('/api/resources/$store/directories'),
        headers: _headers(token: token),
        body: jsonEncode({'name': name}),
      ),
    );
    if (resp.statusCode == 200) {
      return ResourceDirectory.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<List<ResourceAsset>> getAssets(
      String store, String dir, String token) async {
    final resp = await _send(
      () => _http.get(_uri('/api/resources/$store/directories/$dir'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) {
      return (jsonDecode(resp.body) as List)
          .map((e) => ResourceAsset.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<ResourceAsset> uploadAsset(String store, String dir, List<int> bytes,
      String filename, String mimeType, String token,
      {String? nameOverride}) async {
    final uri = _uri('/api/resources/$store/directories/$dir');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(http.MultipartFile.fromBytes('file', bytes,
          filename: filename, contentType: http.MediaType.parse(mimeType)));
    if (nameOverride != null) request.fields['name'] = nameOverride;

    http.StreamedResponse streamed;
    try {
      streamed = await _http.send(request);
    } catch (e) {
      throw NetworkException(e);
    }
    final resp = await http.Response.fromStream(streamed);
    if (resp.statusCode == 200) {
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      return ResourceAsset(
        id: (body['resourceId'] as num).toInt(),
        name: body['name'] as String,
        mimeType: mimeType,
        sizeBytes: bytes.length,
        sha256: body['sha256'] as String,
      );
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<void> deleteAsset(
      String store, String dir, String name, String token) async {
    final resp = await _send(
      () => _http.delete(_uri('/api/resources/$store/directories/$dir/$name'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<void> moveAsset(String store, String dir, String name,
      String targetDir, String token) async {
    final resp = await _send(
      () => _http.patch(
        _uri('/api/resources/$store/directories/$dir/$name/move'),
        headers: _headers(token: token),
        body: jsonEncode({'targetDir': targetDir}),
      ),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<void> renameAsset(String store, String dir, String name,
      String newName, String token) async {
    final resp = await _send(
      () => _http.patch(
        _uri('/api/resources/$store/directories/$dir/$name/rename'),
        headers: _headers(token: token),
        body: jsonEncode({'newName': newName}),
      ),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/stores/{id}/admin — full admin detail including active/public flags.
  Future<Map<String, dynamic>?> getStoreAdminDetails(int storeId,
      {required String token}) async {
    final resp = await _send(
      () => _http.get(_uri('/api/stores/$storeId/admin'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 404) return null;
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<void> addProductGalleryImage(int productId, int resourceId,
      {required String token}) async {
    final resp = await _send(
      () => _http.post(_uri('/api/products/$productId/images'),
          headers: _headers(token: token),
          body: jsonEncode({'resourceId': resourceId})),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<void> removeProductGalleryImage(int productId, int resourceId,
      {required String token}) async {
    final resp = await _send(
      () => _http.delete(_uri('/api/products/$productId/images/$resourceId'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // ---- Admin user endpoints ------------------------------------------

  // GET /api/admin/users?accountType=
  Future<List<AccountUser>> getAdminAccounts(String token,
      {String? accountType}) async {
    final uri = _uri('/api/admin/users').replace(
      queryParameters:
          accountType != null ? {'accountType': accountType} : null,
    );
    final resp =
        await _send(() => _http.get(uri, headers: _headers(token: token)));
    if (resp.statusCode == 200) {
      final list = jsonDecode(utf8.decode(resp.bodyBytes)) as List<dynamic>;
      return list
          .map((e) => AccountUser.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // POST /api/admin/users
  Future<int> createAdminAccount(Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.post(_uri('/api/admin/users'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) {
      final json =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      return (json['id'] as num).toInt();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // PATCH /api/admin/users/{id}
  Future<void> patchAdminAccount(int id, Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.patch(_uri('/api/admin/users/$id'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // DELETE /api/admin/users/{id}
  Future<void> deleteAdminAccount(int id, {required String token}) async {
    final resp = await _send(
      () => _http.delete(_uri('/api/admin/users/$id'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // ---- Admin edit endpoints -------------------------------------------

  // PATCH /api/products/{id}
  Future<void> patchProduct(int id, Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.patch(_uri('/api/products/$id'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // PATCH /api/categories/{id}
  Future<void> patchCategory(int id, Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.patch(_uri('/api/categories/$id'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // PATCH /api/stores/{id}
  Future<void> patchStore(int id, Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.patch(_uri('/api/stores/$id'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  Future<int> createStore(Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.post(_uri('/api/stores'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) {
      final json =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      return (json['id'] as num).toInt();
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/receipt-info
  Future<ReceiptInfoData?> getReceiptInfo({int? storeId, String? token}) async {
    final resp = await _send(
      () => _http.get(
        _uri('/api/receipt-info').replace(
          queryParameters: storeId != null ? {'storeId': '$storeId'} : null,
        ),
        headers: _headers(token: token),
      ),
    );
    if (resp.statusCode == 404) return null;
    if (resp.statusCode == 200) {
      return ReceiptInfoData.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // PATCH /api/receipt-info
  Future<void> patchReceiptInfo(Map<String, dynamic> body,
      {required String token}) async {
    final resp = await _send(
      () => _http.patch(_uri('/api/receipt-info'),
          headers: _headers(token: token), body: jsonEncode(body)),
    );
    if (resp.statusCode == 200) return;
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET arbitrary resource URL (relative path) — downloads raw text content.
  // Used to fetch landing page HTML for local caching.
  Future<String> fetchResourceContent(String resourceUrl, String? token) async {
    final resp = await _send(
      () => _http.get(_uri(resourceUrl), headers: _headers(token: token)),
    );
    if (resp.statusCode == 200) return utf8.decode(resp.bodyBytes);
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }

  // GET /api/landing/{pageKey} — resolves current-store-vs-global landing page.
  // Returns null when no page is configured (404).
  Future<LandingPageInfo?> getLandingPage(String pageKey, String? token) async {
    final resp = await _send(
      () => _http.get(_uri('/api/landing/$pageKey'),
          headers: _headers(token: token)),
    );
    if (resp.statusCode == 404) return null;
    if (resp.statusCode == 200) {
      return LandingPageInfo.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>);
    }
    throw UnknownApiException(resp.statusCode, _extractMessage(resp));
  }
}

class PaymentSessionResult {
  final String redirectUrl;

  const PaymentSessionResult({required this.redirectUrl});

  factory PaymentSessionResult.fromJson(Map<String, dynamic> json) =>
      PaymentSessionResult(redirectUrl: json['redirectUrl'] as String);
}

/// A card-reader request: PENDING until the card is tapped.
class TerminalSession {
  final String id;
  final double amount;
  final String status; // PENDING | CONFIRMED | CANCELLED | TIMEOUT

  const TerminalSession(
      {required this.id, required this.amount, required this.status});

  factory TerminalSession.fromJson(Map<String, dynamic> json) => TerminalSession(
        id: json['id'] as String,
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        status: (json['status'] as String?) ?? 'PENDING',
      );
}

class AdminPaymentMethodView {
  final int id;
  final String key;
  final Map<String, dynamic>? displayName;
  final String provider;
  final bool effectiveActive;
  final bool hasStoreOverride;

  const AdminPaymentMethodView({
    required this.id,
    required this.key,
    required this.displayName,
    required this.provider,
    required this.effectiveActive,
    required this.hasStoreOverride,
  });

  factory AdminPaymentMethodView.fromJson(Map<String, dynamic> json) =>
      AdminPaymentMethodView(
        id: (json['id'] as num).toInt(),
        key: json['key'] as String,
        displayName: json['displayName'] as Map<String, dynamic>?,
        provider: json['provider'] as String,
        effectiveActive: json['effectiveActive'] as bool? ?? true,
        hasStoreOverride: json['hasStoreOverride'] as bool? ?? false,
      );
}

class ResourceDirectory {
  final int id;
  final String name;
  const ResourceDirectory({required this.id, required this.name});
  factory ResourceDirectory.fromJson(Map<String, dynamic> json) =>
      ResourceDirectory(
          id: (json['id'] as num).toInt(), name: json['name'] as String);
}

class ResourceAsset {
  final int id;
  final String name;
  final String mimeType;
  final int sizeBytes;
  final String sha256;
  const ResourceAsset({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    required this.sha256,
  });
  factory ResourceAsset.fromJson(Map<String, dynamic> json) => ResourceAsset(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        mimeType: json['mimeType'] as String,
        sizeBytes: (json['sizeBytes'] as num).toInt(),
        sha256: json['sha256'] as String,
      );
  bool get isImage => mimeType.startsWith('image/');
  bool get isHtml {
    if (mimeType == 'text/html') return true;
    final n = name.toLowerCase();
    return n.endsWith('.html') || n.endsWith('.htm');
  }

  String publicUrl(String store, String dir) => '/resource/$store/$dir/$name';
}

class ReceiptInfoData {
  final int storeId;
  final String? nameAr;
  final String? nameEn;
  final String? addressText;
  final String? vatNumber;
  final String? crNumber;
  final int? logoResourceId;
  final String? unpaidInvoiceTitle;
  final String? paidInvoiceTitle;

  const ReceiptInfoData({
    required this.storeId,
    this.nameAr,
    this.nameEn,
    this.addressText,
    this.vatNumber,
    this.crNumber,
    this.logoResourceId,
    this.unpaidInvoiceTitle,
    this.paidInvoiceTitle,
  });

  factory ReceiptInfoData.fromJson(Map<String, dynamic> json) =>
      ReceiptInfoData(
        storeId: (json['storeId'] as num).toInt(),
        nameAr: json['nameAr'] as String?,
        nameEn: json['nameEn'] as String?,
        addressText: json['addressText'] as String?,
        vatNumber: json['vatNumber'] as String?,
        crNumber: json['crNumber'] as String?,
        logoResourceId: json['logoResourceId'] == null
            ? null
            : (json['logoResourceId'] as num).toInt(),
        unpaidInvoiceTitle: json['unpaidInvoiceTitle'] as String?,
        paidInvoiceTitle: json['paidInvoiceTitle'] as String?,
      );
}

class LandingPageInfo {
  final String pageKey;
  final String scope; // "local" | "global"
  final String store;
  final String
      resourceUrl; // relative, e.g. /resource/root/pages/KIOSK_LANDING.html
  final String contentHash;

  const LandingPageInfo({
    required this.pageKey,
    required this.scope,
    required this.store,
    required this.resourceUrl,
    required this.contentHash,
  });

  factory LandingPageInfo.fromJson(Map<String, dynamic> json) =>
      LandingPageInfo(
        pageKey: json['page_key'] as String,
        scope: json['scope'] as String,
        store: json['store'] as String,
        resourceUrl: json['resource_url'] as String,
        contentHash: json['content_hash'] as String,
      );
}

/// Answer of POST /api/pos/activate.
class TerminalActivation {
  final int terminalId;
  final int? terminalNo;
  final int organizationId;
  final int? storeId;
  final String? storeName;
  final Map<String, dynamic>? storeDisplayName;
  final String? terminalName;
  final String? terminalNameAr;
  final String? companyName;
  final String? companyNameAr;
  final String terminalToken;
  const TerminalActivation({
    required this.terminalId,
    required this.organizationId,
    required this.terminalToken,
    this.terminalNo,
    this.storeId,
    this.storeName,
    this.storeDisplayName,
    this.terminalName,
    this.terminalNameAr,
    this.companyName,
    this.companyNameAr,
  });

  factory TerminalActivation.fromJson(Map<String, dynamic> j) =>
      TerminalActivation(
        terminalId: (j['terminalId'] as num).toInt(),
        terminalNo: (j['terminalNo'] as num?)?.toInt(),
        organizationId: (j['organizationId'] as num).toInt(),
        storeId: (j['storeId'] as num?)?.toInt(),
        storeName: j['storeName'] as String?,
        storeDisplayName: j['storeDisplayName'] is Map
            ? Map<String, dynamic>.from(j['storeDisplayName'] as Map)
            : null,
        terminalName: j['terminalName'] as String?,
        terminalNameAr: j['terminalNameAr'] as String?,
        companyName: j['companyName'] as String?,
        companyNameAr: j['companyNameAr'] as String?,
        terminalToken: j['terminalToken'] as String,
      );
}

/// Answer of GET /api/public/deployment.
class Deployment {
  final bool singleTenant;
  final bool setupRequired;
  final String? companyName;
  const Deployment(
      {required this.singleTenant, required this.setupRequired, this.companyName});

  factory Deployment.fromJson(Map<String, dynamic> j) => Deployment(
        singleTenant: j['deploymentMode'] == 'single_tenant',
        setupRequired: j['setupRequired'] == true,
        companyName: j['companyName'] as String?,
      );
}
