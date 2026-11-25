import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../db/app_database.dart';
import 'feeds.dart';

/// One page of a pull feed.
class PullPage {
  final List<Map<String, dynamic>> items;
  final bool last;
  final String? nextSince;
  final int nextAfterId;
  const PullPage(this.items, this.last, this.nextSince, this.nextAfterId);
}

class PullFailed implements Exception {
  final int status;
  const PullFailed(this.status);
  @override
  String toString() => 'Pull failed ($status)';
}

typedef FeedFetcher = Future<PullPage> Function(String feed,
    {String? since, required int afterId, required int size});

/// Pulls the catalogue (products, barcodes, categories, payment methods) into
/// the local database, one feed at a time, resuming from the saved position,
/// then applies what the server has removed. Safe to run again at any time.
class CatalogSync {
  final AppDatabase db;
  final FeedFetcher fetch;
  final Future<(List<(String, int)>, bool, int, bool)> Function(
      {int? afterId, required int size}) fetchRemovals;
  CatalogSync(this.db, this.fetch, this.fetchRemovals);

  static const pageSize = 500;

  /// Returns how many rows were new or changed.
  Future<int> pull() async {
    var changed = 0;
    for (final feed in kSyncFeeds) {
      changed += await _pullFeed(feed);
    }
    await _applyRemovals();
    return changed;
  }

  Future<int> _pullFeed(String feed) async {
    final st = await (db.select(db.syncState)..where((t) => t.feed.equals(feed)))
        .getSingleOrNull();
    var since = st?.since;
    var afterId = st?.afterId ?? 0;
    var changed = 0;
    while (true) {
      try {
        final page = await fetch(feed,
            since: since, afterId: afterId, size: pageSize);
        await db.transaction(() async {
          changed += await upsertPage(db, feed, page.items);
          since = page.nextSince ?? since;
          afterId = page.nextAfterId;
          await db.into(db.syncState).insertOnConflictUpdate(SyncStateCompanion(
                feed: Value(feed),
                since: Value(since),
                afterId: Value(afterId),
                fullPullDone: page.last ? const Value(true) : const Value.absent(),
                lastPullAt: page.last
                    ? Value(DateTime.now().toUtc().toIso8601String())
                    : const Value.absent(),
                lastError: const Value(null),
              ));
        });
        if (page.last) return changed;
      } catch (e) {
        await db.into(db.syncState).insertOnConflictUpdate(SyncStateCompanion(
            feed: Value(feed), lastError: Value('$e')));
        rethrow;
      }
    }
  }

  Future<void> _applyRemovals() async {
    const feed = 'removals';
    final st = await (db.select(db.syncState)..where((t) => t.feed.equals(feed)))
        .getSingleOrNull();
    var position = st?.afterId;
    while (true) {
      final (items, last, next, reset) =
          await fetchRemovals(afterId: position, size: 200);
      await db.transaction(() async {
        if (reset) {
          // The server lost its removal history: pull everything again.
          await (db.update(db.syncState)..where((t) => t.feed.equals(feed).not()))
              .write(const SyncStateCompanion(
                  since: Value(null), afterId: Value(0)));
        } else if (st != null) {
          for (final (table, id) in items) {
            await _delete(table, id);
          }
        }
        await db.into(db.syncState).insertOnConflictUpdate(
            SyncStateCompanion(feed: const Value(feed), afterId: Value(next)));
      });
      position = next;
      if (last || reset) return;
    }
  }

  Future<void> _delete(String table, int id) async {
    switch (table) {
      case 'barcodes':
        await (db.delete(db.localBarcodes)..where((t) => t.id.equals(id))).go();
      case 'products':
        await (db.delete(db.localProducts)..where((t) => t.id.equals(id))).go();
      case 'categories':
        await (db.delete(db.localCategories)..where((t) => t.id.equals(id))).go();
      default:
        break; // a table this till does not keep
    }
  }

  /// HTTP fetchers for [CatalogSync], using the signed-in cashier's token.
  static FeedFetcher httpFeed(String baseUrl, String token,
      {http.Client? client}) {
    final c = client ?? http.Client();
    return (feed, {since, required afterId, required size}) async {
      final uri = Uri.parse('$baseUrl/api/sync/$feed').replace(queryParameters: {
        if (since != null) 'since': since,
        if (since != null) 'afterId': '$afterId',
        'size': '$size',
      });
      final resp =
          await c.get(uri, headers: {'Authorization': 'Bearer $token'});
      if (resp.statusCode != 200) throw PullFailed(resp.statusCode);
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final next = body['next'] as Map<String, dynamic>?;
      return PullPage(
        (body['items'] as List<dynamic>).cast<Map<String, dynamic>>(),
        body['last'] as bool,
        next?['since'] as String?,
        (next?['afterId'] as num?)?.toInt() ?? 0,
      );
    };
  }

  static Future<(List<(String, int)>, bool, int, bool)> Function(
      {int? afterId, required int size}) httpRemovals(
      String baseUrl, String token,
      {http.Client? client}) {
    final c = client ?? http.Client();
    return ({int? afterId, required int size}) async {
      final uri = Uri.parse('$baseUrl/api/sync/removals').replace(
          queryParameters: {
            if (afterId != null) 'afterId': '$afterId',
            'size': '$size',
          });
      final resp =
          await c.get(uri, headers: {'Authorization': 'Bearer $token'});
      if (resp.statusCode != 200) throw PullFailed(resp.statusCode);
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final next = body['next'] as Map<String, dynamic>?;
      return (
        [
          for (final i in (body['items'] as List<dynamic>? ?? []))
            ((i as Map<String, dynamic>)['table'] as String,
                (i['rowId'] as num).toInt())
        ],
        body['last'] as bool? ?? true,
        (next?['afterId'] as num?)?.toInt() ?? afterId ?? 0,
        body['resetRequired'] as bool? ?? false,
      );
    };
  }
}
