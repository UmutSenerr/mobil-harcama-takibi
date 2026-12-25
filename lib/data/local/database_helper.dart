import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../core/constants/default_categories.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static const String _dbName = 'mobil_harcama_takibi.db';
  static const int _dbVersion = 1;
  static const String _webCategoriesKey = 'web_categories_v1';
  static const String _webTransactionsKey = 'web_transactions_v1';

  Database? _database;
  final String? _customPath;

  DatabaseHelper._internal() : _customPath = null;

  /// Testler için özel yol veya bellek içi (inMemoryDatabasePath) örnek.
  DatabaseHelper.forTesting(String path) : _customPath = path;

  static bool _ffiInitialized = false;

  static void ensureInitialized() {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS) &&
        !_ffiInitialized) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _ffiInitialized = true;
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    ensureInitialized();
    final String path;
    if (_customPath != null) {
      path = _customPath;
    } else {
      final dbPath = await getDatabasesPath();
      path = p.join(dbPath, _dbName);
    }

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_key INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category_id TEXT NOT NULL,
        date INTEGER NOT NULL,
        note TEXT,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions (date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions (category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_sync ON transactions (is_synced, is_deleted)',
    );

    final batch = db.batch();
    for (final category in DefaultCategories.initial) {
      batch.insert(
        'categories',
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ==================== WEB FALLBACK HELPERS ====================

  Future<List<CategoryModel>> _webReadCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webCategoriesKey);
    if (raw == null) {
      final defaults = DefaultCategories.initial;
      await _webWriteCategories(defaults);
      return defaults;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => CategoryModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _webWriteCategories(List<CategoryModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _webCategoriesKey,
      jsonEncode(items.map((e) => e.toMap()).toList()),
    );
  }

  Future<List<TransactionModel>> _webReadTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webTransactionsKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map(
          (e) => TransactionModel.fromMap(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<void> _webWriteTransactions(List<TransactionModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _webTransactionsKey,
      jsonEncode(items.map((e) => e.toMap()).toList()),
    );
  }

  // ==================== CATEGORIES ====================

  Future<List<CategoryModel>> getCategories({
    bool includeDeleted = false,
  }) async {
    if (kIsWeb) {
      final all = await _webReadCategories();
      final list = includeDeleted
          ? all
          : all.where((c) => !c.isDeleted).toList();
      list.sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return a.name.compareTo(b.name);
      });
      return list;
    }

    final db = await database;
    final maps = await db.query(
      'categories',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'is_default DESC, name ASC',
    );
    return maps.map(CategoryModel.fromMap).toList();
  }

  Future<void> upsertCategory(CategoryModel category) async {
    if (kIsWeb) {
      final all = await _webReadCategories();
      final idx = all.indexWhere((c) => c.id == category.id);
      if (idx >= 0) {
        all[idx] = category;
      } else {
        all.add(category);
      }
      await _webWriteCategories(all);
      return;
    }

    final db = await database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> softDeleteCategory(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (kIsWeb) {
      final all = await _webReadCategories();
      final idx = all.indexWhere((c) => c.id == id);
      if (idx >= 0) {
        all[idx] = all[idx].copyWith(
          isDeleted: true,
          isSynced: false,
          updatedAt: now,
        );
        await _webWriteCategories(all);
      }
      return;
    }

    final db = await database;
    await db.update(
      'categories',
      {'is_deleted': 1, 'is_synced': 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<CategoryModel>> getUnsyncedCategories() async {
    if (kIsWeb) {
      final all = await _webReadCategories();
      return all.where((c) => !c.isSynced).toList();
    }

    final db = await database;
    final maps = await db.query('categories', where: 'is_synced = 0');
    return maps.map(CategoryModel.fromMap).toList();
  }

  Future<void> markCategorySynced(String id) async {
    if (kIsWeb) {
      final all = await _webReadCategories();
      final idx = all.indexWhere((c) => c.id == id);
      if (idx >= 0) {
        all[idx] = all[idx].copyWith(isSynced: true);
        await _webWriteCategories(all);
      }
      return;
    }

    final db = await database;
    await db.update(
      'categories',
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<CategoryModel?> getCategoryById(String id) async {
    if (kIsWeb) {
      final all = await _webReadCategories();
      for (final c in all) {
        if (c.id == id) return c;
      }
      return null;
    }

    final db = await database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CategoryModel.fromMap(maps.first);
  }

  // ==================== TRANSACTIONS ====================

  Future<List<TransactionModel>> getTransactions({
    bool includeDeleted = false,
  }) async {
    if (kIsWeb) {
      final all = await _webReadTransactions();
      final list = includeDeleted
          ? all
          : all.where((t) => !t.isDeleted).toList();
      list.sort((a, b) {
        final dateCmp = b.date.compareTo(a.date);
        if (dateCmp != 0) return dateCmp;
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return list;
    }

    final db = await database;
    final maps = await db.query(
      'transactions',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'date DESC, updated_at DESC',
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<void> upsertTransaction(TransactionModel transaction) async {
    if (kIsWeb) {
      final all = await _webReadTransactions();
      final idx = all.indexWhere((t) => t.id == transaction.id);
      if (idx >= 0) {
        all[idx] = transaction;
      } else {
        all.add(transaction);
      }
      await _webWriteTransactions(all);
      return;
    }

    final db = await database;
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> softDeleteTransaction(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (kIsWeb) {
      final all = await _webReadTransactions();
      final idx = all.indexWhere((t) => t.id == id);
      if (idx >= 0) {
        all[idx] = all[idx].copyWith(
          isDeleted: true,
          isSynced: false,
          updatedAt: now,
        );
        await _webWriteTransactions(all);
      }
      return;
    }

    final db = await database;
    await db.update(
      'transactions',
      {'is_deleted': 1, 'is_synced': 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TransactionModel>> getUnsyncedTransactions() async {
    if (kIsWeb) {
      final all = await _webReadTransactions();
      return all.where((t) => !t.isSynced).toList();
    }

    final db = await database;
    final maps = await db.query('transactions', where: 'is_synced = 0');
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<void> markTransactionSynced(String id) async {
    if (kIsWeb) {
      final all = await _webReadTransactions();
      final idx = all.indexWhere((t) => t.id == id);
      if (idx >= 0) {
        all[idx] = all[idx].copyWith(isSynced: true);
        await _webWriteTransactions(all);
      }
      return;
    }

    final db = await database;
    await db.update(
      'transactions',
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<TransactionModel?> getTransactionById(String id) async {
    if (kIsWeb) {
      final all = await _webReadTransactions();
      for (final t in all) {
        if (t.id == id) return t;
      }
      return null;
    }

    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return TransactionModel.fromMap(maps.first);
  }

  Future<int> getPendingSyncCount() async {
    if (kIsWeb) {
      final txs = await _webReadTransactions();
      final cats = await _webReadCategories();
      return txs.where((t) => !t.isSynced).length +
          cats.where((c) => !c.isSynced && !c.isDefault).length;
    }

    final db = await database;
    final txCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM transactions WHERE is_synced = 0',
          ),
        ) ??
        0;
    final catCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM categories WHERE is_synced = 0 AND is_default = 0',
          ),
        ) ??
        0;
    return txCount + catCount;
  }

  // ==================== UTILITIES ====================

  Future<void> clearAllTransactions() async {
    if (kIsWeb) {
      await _webWriteTransactions([]);
      return;
    }

    final db = await database;
    await db.delete('transactions');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
