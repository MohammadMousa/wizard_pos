import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../../services/trace_log.dart';
import '../db/app_database.dart';

/// Result of one send run.
class PushRun {
  final int sent;
  final int rejected;
  final int retryLater;
  final bool authStopped;
  const PushRun(this.sent, this.rejected, this.retryLater, this.authStopped);
}

/// Sends sales made offline to the server, one at a time. A sale the server
/// accepts is marked SYNCED with the server's order number; one it will never
/// accept becomes DEAD (kept, shown in a list); a busy or unreachable server
/// leaves it PENDING for a later try. A 401/403 stops the run without
/// marking anything failed.
class OrderPushService {
  final AppDatabase db;
  final http.Client _client;
  OrderPushService(this.db, {http.Client? client})
      : _client = client ?? http.Client();

  static const _maxDelayMinutes = 15;
  bool _running = false;

  Future<int> pendingCount() async =>
      (await (db.select(db.localOrders)
                ..where((t) => t.syncState.equals('PENDING')))
              .get())
          .length;

  Future<int> deadCount() async =>
      (await (db.select(db.localOrders)..where((t) => t.syncState.equals('DEAD')))
              .get())
          .length;

  /// Sends every PENDING sale that is due (or all of them with [force]).
  Future<PushRun> run(String baseUrl, String token, {bool force = false}) async {
    if (_running) return const PushRun(0, 0, 0, false);
    _running = true;
    var sent = 0, rejected = 0, later = 0;
    try {
      final now = DateTime.now().toUtc();
      final rows = await (db.select(db.localOrders)
            ..where((t) => t.syncState.equals('PENDING'))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();
      for (final o in rows) {
        if (!force && o.nextAttemptAt != null) {
          final due = DateTime.tryParse(o.nextAttemptAt!);
          if (due != null && due.isAfter(now)) {
            later++;
            continue;
          }
        }
        final out = await _push(baseUrl, token, o);
        switch (out) {
          case _Sent():
            sent++;
          case _Rejected():
            rejected++;
          case _Retry():
            later++;
          case _AuthStop():
            return PushRun(sent, rejected, later, true);
        }
      }
      return PushRun(sent, rejected, later, false);
    } finally {
      _running = false;
    }
  }

  Future<_Outcome> _push(String baseUrl, String token, LocalOrder o) async {
    final items = await (db.select(db.localOrderItems)
          ..where((t) => t.orderId.equals(o.orderId))
          ..orderBy([(t) => OrderingTerm.asc(t.lineNo)]))
        .get();
    final pays = await (db.select(db.localPayments)
          ..where((t) => t.orderId.equals(o.orderId)))
        .get();
    final body = {
      'orderId': o.orderId,
      'orderReference': o.orderReference,
      'storeId': o.storeId,
      if ((o.username ?? '').isNotEmpty) 'username': o.username,
      'status': 'PAID',
      'currency': o.currency,
      'taxRate': double.parse(o.taxRate),
      'subtotalAmount': double.parse(o.subtotalAmount),
      'taxAmount': double.parse(o.taxAmount),
      'totalAmount': double.parse(o.totalAmount),
      if (o.discountPercent != null)
        'manualDiscountPercent': double.parse(o.discountPercent!),
      'createdAt': o.createdAt,
      'items': [
        for (final i in items)
          {
            'lineNo': i.lineNo,
            'productId': i.productId,
            'quantity': double.parse(i.quantity),
            'unitPrice': double.parse(i.unitPrice),
          }
      ],
      'payments': [
        for (final p in pays)
          {
            'paymentId': p.paymentId,
            'provider': p.provider,
            'outcome': p.outcome,
            'createdAt': p.createdAt,
            'amount': double.parse(p.amount),
            if (p.tendered != null) 'tendered': double.parse(p.tendered!),
            if (p.changeDue != null) 'changeDue': double.parse(p.changeDue!),
          }
      ],
    };
    http.Response resp;
    try {
      resp = await _client
          .post(Uri.parse('$baseUrl/api/pos/sync/orders'),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      await _later(o, 'NETWORK', '$e');
      return const _Retry();
    }
    final code = resp.statusCode;
    if (code == 200) {
      Map<String, dynamic> j = {};
      try {
        j = jsonDecode(resp.body) as Map<String, dynamic>;
      } catch (_) {}
      final now = DateTime.now().toUtc().toIso8601String();
      await db.transaction(() async {
        await (db.update(db.localOrders)..where((t) => t.orderId.equals(o.orderId)))
            .write(LocalOrdersCompanion(
                syncState: const Value('SYNCED'),
                syncedAt: Value(now),
                displayId: Value((j['displayId'] as num?)?.toInt()),
                lastError: const Value(null),
                lastErrorCode: const Value(null)));
        await (db.update(db.localPayments)..where((t) => t.orderId.equals(o.orderId)))
            .write(LocalPaymentsCompanion(syncedAt: Value(now)));
      });
      return const _Sent();
    }
    if (code == 401 || code == 403) return const _AuthStop();
    String errCode = 'HTTP_$code', msg = resp.body;
    try {
      final j = jsonDecode(resp.body) as Map<String, dynamic>;
      errCode = (j['error'] ?? errCode).toString();
      msg = (j['message'] ?? msg).toString();
    } catch (_) {}
    if (code == 408 || code == 429 || code >= 500) {
      await _later(o, errCode, msg);
      return const _Retry();
    }
    // 422 / 409 and other client errors: the server will never accept it.
    TraceLog.log('Offline sale ${o.orderReference} rejected: $errCode');
    await (db.update(db.localOrders)..where((t) => t.orderId.equals(o.orderId)))
        .write(LocalOrdersCompanion(
            syncState: const Value('DEAD'),
            lastErrorCode: Value(errCode),
            lastError: Value(msg)));
    return const _Rejected();
  }

  Future<void> _later(LocalOrder o, String code, String msg) async {
    final attempts = o.attempts + 1;
    final delay = math.min(_maxDelayMinutes, math.pow(2, attempts - 1).toInt());
    await (db.update(db.localOrders)..where((t) => t.orderId.equals(o.orderId)))
        .write(LocalOrdersCompanion(
            attempts: Value(attempts),
            nextAttemptAt: Value(DateTime.now()
                .toUtc()
                .add(Duration(minutes: delay))
                .toIso8601String()),
            lastErrorCode: Value(code),
            lastError: Value(msg)));
  }

  /// Puts a rejected sale back in the queue (after the cause was fixed).
  Future<void> retryDead(String orderId) =>
      (db.update(db.localOrders)..where((t) => t.orderId.equals(orderId))).write(
          const LocalOrdersCompanion(
              syncState: Value('PENDING'),
              nextAttemptAt: Value(null),
              attempts: Value(0)));
}

sealed class _Outcome {
  const _Outcome();
}

class _Sent extends _Outcome {
  const _Sent();
}

class _Rejected extends _Outcome {
  const _Rejected();
}

class _Retry extends _Outcome {
  const _Retry();
}

class _AuthStop extends _Outcome {
  const _AuthStop();
}
