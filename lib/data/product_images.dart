import '../services/api_client.dart';
import 'offline_catalog.dart';

/// Photo ids for products named only by id (order and return lines carry no
/// photo). Looks in the till's own product copy first, then asks the server
/// for the rest, and remembers the answers for the session.
class ProductImages {
  ProductImages._();
  static final instance = ProductImages._();

  final Map<int, int?> _known = {};

  Future<Map<int, int?>> lookUp(ApiClient api, List<int> ids,
      {String? token}) async {
    final want = ids.toSet();
    var missing = want.where((id) => !_known.containsKey(id)).toList();
    if (missing.isNotEmpty && offlineCatalog.available) {
      try {
        final db = offlineCatalog.db;
        final rows = await (db.select(db.localProducts)
              ..where((p) => p.id.isIn(missing)))
            .get();
        for (final r in rows) {
          _known[r.id] = r.imageResourceId;
        }
      } catch (_) {
        // No local copy yet: the server is asked below.
      }
      missing = want.where((id) => !_known.containsKey(id)).toList();
    }
    await Future.wait(missing.map((id) async {
      try {
        final p = await api.getProductDetail(id, token: token);
        _known[id] = p.imageResourceId ??
            (p.imageResourceIds.isEmpty ? null : p.imageResourceIds.first);
      } catch (_) {
        // Unknown or unreachable: the line shows its initial instead.
      }
    }));
    return {for (final id in want) id: _known[id]};
  }
}
