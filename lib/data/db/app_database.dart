import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// The till's own copy of what it needs to sell without the server. Row shapes
// follow the pull feeds in the backend's docs/offline.md. Names stay as the
// raw JSON text the server sends ({"ar","en"}); prices are decimal text so no
// binary rounding sneaks in. Inactive rows are kept on purpose: the sale
// screens filter on `active`.

@TableIndex(name: 'idx_products_barcode', columns: {#barcode})
class LocalProducts extends Table {
  IntColumn get id => integer()();
  TextColumn get barcode => text().nullable()();
  TextColumn get sku => text().nullable()();
  TextColumn get nameJson => text()();
  TextColumn get descriptionJson => text().nullable()();
  // Prices travel as decimal text so no binary rounding sneaks in.
  TextColumn get price => text()(); // excluding VAT
  TextColumn get priceWithVat => text()();
  BoolColumn get active => boolean()();
  BoolColumn get isPublic => boolean()();
  IntColumn get categoryId => integer().nullable()();
  IntColumn get imageResourceId => integer().nullable()();
  BoolColumn get soldByWeight => boolean().withDefault(const Constant(false))();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'idx_barcodes_barcode', columns: {#barcode})
@TableIndex(name: 'idx_barcodes_product', columns: {#productId})
class LocalBarcodes extends Table {
  IntColumn get id => integer()();
  IntColumn get productId => integer()();
  TextColumn get barcode => text()();
  BoolColumn get isPrimary => boolean()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalCategories extends Table {
  IntColumn get id => integer()();
  TextColumn get nameJson => text()();
  TextColumn get key => text().nullable()();
  BoolColumn get isPublic => boolean()();
  BoolColumn get active => boolean()();
  IntColumn get sortOrder => integer()();
  IntColumn get imageResourceId => integer().nullable()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalPaymentMethods extends Table {
  IntColumn get id => integer()();
  TextColumn get key => text()();
  TextColumn get displayNameJson => text().nullable()();
  TextColumn get provider => text()();
  TextColumn get availableModes => text().nullable()();
  BoolColumn get offlineCapable => boolean()();
  BoolColumn get active => boolean()();
  IntColumn get sortOrder => integer()();
  TextColumn get paymentUrl => text().nullable()();
  // Resource id of the method's picture; null keeps the fixed local icon.
  IntColumn get iconResourceId => integer().nullable()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalStorePaymentMethods extends Table {
  IntColumn get id => integer()();
  IntColumn get paymentMethodId => integer()();
  BoolColumn get active => boolean()();
  IntColumn get sortOrder => integer().nullable()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// One row per feed: the saved cursor and whether one full pull ever finished.
class SyncState extends Table {
  TextColumn get feed => text()();
  TextColumn get since => text().nullable()();
  IntColumn get afterId => integer().withDefault(const Constant(0))();
  BoolColumn get fullPullDone => boolean().withDefault(const Constant(false))();
  TextColumn get lastPullAt => text().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {feed};
}

// What the device-config call returned last, so the till can start without the
// server. Always one row (id = 1).
class DeviceSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get terminalId => integer()();
  IntColumn get terminalNo => integer()();
  IntColumn get storeId => integer()();
  IntColumn get organizationId => integer()();
  TextColumn get currency => text()();
  // Decimal text (e.g. "0.15"), never a binary double, for exact tax maths.
  TextColumn get vatRate => text()();
  BoolColumn get pricesIncludeVat => boolean()();
  TextColumn get shortCode => text().nullable()();
  TextColumn get invoiceBaseUrl => text().nullable()();
  IntColumn get lastReferenceSerial => integer().nullable()();
  TextColumn get fetchedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// ---- Local orders (offline sales) -----------------------------------------
// A sale made on the till while the server could not be reached. Money is
// exact decimal text, never a double.
// syncState: LOCAL (not paid yet) -> PENDING (paid, waiting to be sent)
// -> SYNCED, or DEAD (the server will never accept it; kept for the list).
@TableIndex(name: 'idx_orders_sync', columns: {#syncState, #nextAttemptAt})
class LocalOrders extends Table {
  TextColumn get orderId => text()(); // UUID made on the till
  TextColumn get orderReference => text()();
  IntColumn get displayId => integer().nullable()(); // the server's number, after sending
  IntColumn get storeId => integer()();
  TextColumn get username => text().nullable()(); // the customer, if one was chosen
  TextColumn get status => text()(); // CREATED | PAID | CANCELLED
  TextColumn get currency => text()();
  TextColumn get taxRate => text()();
  TextColumn get subtotalAmount => text()();
  TextColumn get taxAmount => text()();
  TextColumn get totalAmount => text()();
  // The cashier discount as decimal text ("7.5"), and its amount without VAT.
  TextColumn get discountPercent => text().nullable()();
  TextColumn get discountAmount => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get paidAt => text().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('LOCAL'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get nextAttemptAt => text().nullable()();
  TextColumn get lastErrorCode => text().nullable()();
  TextColumn get lastError => text().nullable()();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {orderId};
}

class LocalOrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get orderId => text().references(LocalOrders, #orderId)();
  IntColumn get lineNo => integer()();
  IntColumn get productId => integer()();
  TextColumn get quantity => text()(); // up to 3 decimals (weights)
  TextColumn get unitPrice => text()(); // excluding VAT
  TextColumn get lineNet => text()();
  TextColumn get lineTax => text()();
  TextColumn get nameJson => text().nullable()();
  TextColumn get displayUnitPrice => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {orderId, lineNo},
      ];
}

// Only successful payments are stored and sent. A cash part keeps what was
// taken, what the customer handed over and the change given.
class LocalPayments extends Table {
  TextColumn get paymentId => text()();
  TextColumn get orderId => text().references(LocalOrders, #orderId)();
  TextColumn get provider => text()();
  TextColumn get outcome => text()();
  TextColumn get amount => text()();
  TextColumn get tendered => text().nullable()();
  TextColumn get changeDue => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {paymentId};
}

// One row: the last reference serial this till handed out.
class ReferenceCounter extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get lastSerial => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [
  LocalProducts,
  LocalBarcodes,
  LocalCategories,
  LocalPaymentMethods,
  LocalStorePaymentMethods,
  SyncState,
  DeviceSettings,
  LocalOrders,
  LocalOrderItems,
  LocalPayments,
  ReferenceCounter,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'wizard_pos'));

  // Bump this for every schema change and add a step in [migration].
  // Never edit an old step: tills in the field run them in order.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // Steps run in order, one per version. Never edit an old step.
          if (from < 2) {
            await m.createTable(localOrders);
            await m.createTable(localOrderItems);
            await m.createTable(localPayments);
            await m.createTable(referenceCounter);
          }
          if (from < 3) {
            await m.addColumn(localProducts, localProducts.soldByWeight);
            // Products pulled before this change lack the flag: pull them
            // again in full on the next run (the saved copy stays usable).
            await customStatement(
                "UPDATE sync_state SET since = NULL, after_id = 0 WHERE feed = 'products'");
          }
          // Version 2 creates the table above from today's definition, which
          // already has these columns.
          if (from >= 2 && from < 4) {
            await m.addColumn(localOrders, localOrders.discountPercent);
            await m.addColumn(localOrders, localOrders.discountAmount);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
