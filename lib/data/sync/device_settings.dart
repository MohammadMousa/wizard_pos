import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../db/app_database.dart';

/// Saves what the till-settings call returned (currency, VAT rule, the
/// order-reference prefix, the last reference number used) so the till can
/// start without the server.
Future<void> saveDeviceSettings(AppDatabase db, Map<String, dynamic> j) async {
  int i(Object? v) => (v as num).toInt();
  await db.into(db.deviceSettings).insertOnConflictUpdate(
        DeviceSettingsCompanion.insert(
          id: const Value(1),
          terminalId: i(j['terminalId']),
          terminalNo: i(j['terminalNo']),
          storeId: i(j['storeId']),
          organizationId: i(j['organizationId']),
          currency: (j['currency'] ?? '').toString(),
          vatRate: (j['vatRate'] ?? '0').toString(),
          pricesIncludeVat: j['pricesIncludeVat'] as bool? ?? true,
          shortCode: Value(j['shortCode']?.toString()),
          invoiceBaseUrl: Value(j['invoiceBaseUrl']?.toString()),
          lastReferenceSerial: Value((j['lastReferenceSerial'] as num?)?.toInt()),
          fetchedAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
}

Future<DeviceSetting?> readDeviceSettings(AppDatabase db) =>
    (db.select(db.deviceSettings)..where((t) => t.id.equals(1)))
        .getSingleOrNull();

/// GET /api/pos/sync/device-config with the cashier's token.
Future<Map<String, dynamic>> fetchDeviceConfig(String baseUrl, String token,
    {http.Client? client}) async {
  final c = client ?? http.Client();
  final resp = await c.get(Uri.parse('$baseUrl/api/pos/sync/device-config'),
      headers: {'Authorization': 'Bearer $token'});
  if (resp.statusCode != 200) {
    throw StateError('Till settings answered ${resp.statusCode}');
  }
  return jsonDecode(resp.body) as Map<String, dynamic>;
}
