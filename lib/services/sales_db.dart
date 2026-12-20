import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/bill_item.dart';

// Paid bills, stored on the phone in SQLite so the sales survive restarts.
class SalesDb {
  Database? _db;

  Future<Database> get db async {
    return _db ??= await openDatabase(
      join(await getDatabasesPath(), 'smartveg.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE bills (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            paid_at TEXT NOT NULL,
            total_paise INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE bill_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bill_id INTEGER NOT NULL REFERENCES bills(id),
            name TEXT NOT NULL,
            unit TEXT NOT NULL,
            unit_price_paise INTEGER NOT NULL,
            quantity INTEGER NOT NULL,
            total_paise INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // Saves the bill and all its items in ONE transaction:
  // either everything is saved, or nothing is (never half a bill).
  Future<int> saveBill(List<BillItem> items, int totalPaise) async {
    final database = await db;
    return database.transaction((txn) async {
      final billId = await txn.insert('bills', {
        'paid_at': DateTime.now().toIso8601String(),
        'total_paise': totalPaise,
      });
      for (final item in items) {
        await txn.insert('bill_items', {
          'bill_id': billId,
          'name': item.name,
          'unit': item.unit,
          'unit_price_paise': item.unitPricePaise,
          'quantity': item.quantity,
          'total_paise': item.totalPaise,
        });
      }
      return billId;
    });
  }
}

// The single shared sales database for the whole app.
final salesDb = SalesDb();
