import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/local/database_helper.dart';
import '../data/models/category_model.dart';
import '../data/models/transaction_model.dart';

class MonthlySummary {
  final DateTime month;
  final double income;
  final double expense;

  const MonthlySummary({
    required this.month,
    required this.income,
    required this.expense,
  });

  double get net => income - expense;
}

class CategoryBreakdownItem {
  final String categoryId;
  final double total;
  final double percentage;

  const CategoryBreakdownItem({
    required this.categoryId,
    required this.total,
    required this.percentage,
  });
}

class DailyPoint {
  final int day;
  final double amount;

  const DailyPoint({required this.day, required this.amount});
}

class TransactionProvider extends ChangeNotifier {
  final DatabaseHelper _db;
  final Uuid _uuid = const Uuid();

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;

  // Filtreler
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _searchQuery = '';
  TransactionType? _typeFilter;
  String? _categoryFilterId;

  TransactionProvider({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  List<TransactionModel> get allTransactions => List.unmodifiable(_transactions);
  bool get isLoading => _isLoading;
  DateTime get selectedMonth => _selectedMonth;
  String get searchQuery => _searchQuery;
  TransactionType? get typeFilter => _typeFilter;
  String? get categoryFilterId => _categoryFilterId;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _typeFilter != null ||
      _categoryFilterId != null;

  // ==================== GENEL TOPLAMLAR ====================

  double get totalIncome => _transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.isExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalBalance => totalIncome - totalExpense;

  // ==================== SEÇİLİ AY VERİLERİ ====================

  List<TransactionModel> transactionsForMonth(DateTime month) {
    return _transactions.where((t) {
      return t.date.year == month.year && t.date.month == month.month;
    }).toList();
  }

  List<TransactionModel> get selectedMonthTransactions =>
      transactionsForMonth(_selectedMonth);

  double get selectedMonthIncome => selectedMonthTransactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get selectedMonthExpense => selectedMonthTransactions
      .where((t) => t.isExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get selectedMonthNet => selectedMonthIncome - selectedMonthExpense;

  List<TransactionModel> get recentTransactions =>
      _transactions.take(8).toList();

  // ==================== FİLTRELENMİŞ LİSTE ====================

  List<TransactionModel> get filteredTransactions {
    final query = _searchQuery.trim().toLowerCase();
    return selectedMonthTransactions.where((t) {
      if (_typeFilter != null && t.type != _typeFilter) return false;
      if (_categoryFilterId != null && t.categoryId != _categoryFilterId) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = t.title.toLowerCase().contains(query);
        final inNote = (t.note ?? '').toLowerCase().contains(query);
        if (!inTitle && !inNote) return false;
      }
      return true;
    }).toList();
  }

  // ==================== GRAFİK VERİLERİ ====================

  /// 1. Halka/Pasta Grafik: Kategori bazlı dağılım
  List<CategoryBreakdownItem> categoryBreakdown({
    required DateTime month,
    required TransactionType type,
  }) {
    final monthTx = transactionsForMonth(month).where((t) => t.type == type);
    final Map<String, double> totals = {};
    double grandTotal = 0;

    for (final tx in monthTx) {
      totals[tx.categoryId] = (totals[tx.categoryId] ?? 0) + tx.amount;
      grandTotal += tx.amount;
    }

    if (grandTotal <= 0) return [];

    final items = totals.entries.map((e) {
      return CategoryBreakdownItem(
        categoryId: e.key,
        total: e.value,
        percentage: (e.value / grandTotal) * 100,
      );
    }).toList();

    items.sort((a, b) => b.total.compareTo(a.total));
    return items;
  }

  /// 2. Çubuk Grafik: Son N ayın gelir-gider karşılaştırması
  List<MonthlySummary> lastMonthsComparison({
    required DateTime endMonth,
    int count = 6,
  }) {
    final List<MonthlySummary> result = [];
    for (int i = count - 1; i >= 0; i--) {
      final month = DateTime(endMonth.year, endMonth.month - i, 1);
      final monthTx = transactionsForMonth(month);
      double inc = 0;
      double exp = 0;
      for (final t in monthTx) {
        if (t.isIncome) {
          inc += t.amount;
        } else {
          exp += t.amount;
        }
      }
      result.add(MonthlySummary(month: month, income: inc, expense: exp));
    }
    return result;
  }

  /// 3. Çizgi Grafik: Seçili aydaki günlük harcama/gelir trendi
  List<DailyPoint> dailyTrend({
    required DateTime month,
    required TransactionType type,
  }) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final Map<int, double> byDay = {
      for (int d = 1; d <= daysInMonth; d++) d: 0.0,
    };

    for (final tx in transactionsForMonth(month)) {
      if (tx.type == type) {
        byDay[tx.date.day] = (byDay[tx.date.day] ?? 0) + tx.amount;
      }
    }

    return byDay.entries
        .map((e) => DailyPoint(day: e.key, amount: e.value))
        .toList();
  }

  // ==================== FİLTRE KONTROLLERİ ====================

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  void previousMonth() {
    setSelectedMonth(DateTime(_selectedMonth.year, _selectedMonth.month - 1));
  }

  void nextMonth() {
    setSelectedMonth(DateTime(_selectedMonth.year, _selectedMonth.month + 1));
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setTypeFilter(TransactionType? type) {
    _typeFilter = type;
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    _categoryFilterId = categoryId;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _typeFilter = null;
    _categoryFilterId = null;
    notifyListeners();
  }

  // ==================== CRUD İŞLEMLERİ ====================

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();
    try {
      _transactions = await _db.getTransactions();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TransactionModel> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    String? note,
  }) async {
    final tx = TransactionModel(
      id: _uuid.v4(),
      title: title.trim(),
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      note: (note?.trim().isEmpty ?? true) ? null : note!.trim(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      isDeleted: false,
      isSynced: false,
    );
    await _db.upsertTransaction(tx);
    await loadTransactions();
    return tx;
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    final updated = transaction.copyWith(
      title: transaction.title.trim(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      isSynced: false,
    );
    await _db.upsertTransaction(updated);
    await loadTransactions();
  }

  Future<void> deleteTransaction(String id) async {
    await _db.softDeleteTransaction(id);
    await loadTransactions();
  }

  Future<void> clearAllTransactions() async {
    await _db.clearAllTransactions();
    await loadTransactions();
  }

  /// Grafik ve ekranları hızlıca deneyimlemek için gerçekçi örnek veriler yükler.
  Future<void> seedSampleData() async {
    final now = DateTime.now();
    final samples = <TransactionModel>[
      _sample(
        title: 'Aylık Maaş',
        amount: 42500,
        type: TransactionType.income,
        categoryId: 'cat_inc_salary',
        date: DateTime(now.year, now.month, 1),
      ),
      _sample(
        title: 'Ev Kirası',
        amount: 16500,
        type: TransactionType.expense,
        categoryId: 'cat_exp_rent',
        date: DateTime(now.year, now.month, 2),
      ),
      _sample(
        title: 'Haftalık Market Alışverişi',
        amount: 2450,
        type: TransactionType.expense,
        categoryId: 'cat_exp_market',
        date: DateTime(now.year, now.month, 4),
      ),
      _sample(
        title: 'Elektrik & İnternet Faturası',
        amount: 1380,
        type: TransactionType.expense,
        categoryId: 'cat_exp_bills',
        date: DateTime(now.year, now.month, 6),
      ),
      _sample(
        title: 'Kahve & Öğle Yemeği',
        amount: 620,
        type: TransactionType.expense,
        categoryId: 'cat_exp_food',
        date: DateTime(now.year, now.month, 8),
      ),
      _sample(
        title: 'İstanbulkart & Ulaşım',
        amount: 890,
        type: TransactionType.expense,
        categoryId: 'cat_exp_transport',
        date: DateTime(now.year, now.month, 10),
      ),
      _sample(
        title: 'Freelance Tasarım Projesi',
        amount: 7500,
        type: TransactionType.income,
        categoryId: 'cat_inc_freelance',
        date: DateTime(now.year, now.month, 12),
      ),
      _sample(
        title: 'Sinema & Akşam Yemeği',
        amount: 1150,
        type: TransactionType.expense,
        categoryId: 'cat_exp_entertainment',
        date: DateTime(now.year, now.month, 14),
      ),
      _sample(
        title: 'Market & Manav',
        amount: 1920,
        type: TransactionType.expense,
        categoryId: 'cat_exp_market',
        date: DateTime(now.year, now.month, 17),
      ),
      _sample(
        title: 'Eczane',
        amount: 540,
        type: TransactionType.expense,
        categoryId: 'cat_exp_health',
        date: DateTime(now.year, now.month, 19),
      ),
      // Geçen ay
      _sample(
        title: 'Aylık Maaş',
        amount: 42500,
        type: TransactionType.income,
        categoryId: 'cat_inc_salary',
        date: DateTime(now.year, now.month - 1, 1),
      ),
      _sample(
        title: 'Ev Kirası',
        amount: 16500,
        type: TransactionType.expense,
        categoryId: 'cat_exp_rent',
        date: DateTime(now.year, now.month - 1, 2),
      ),
      _sample(
        title: 'Market Alışverişi',
        amount: 5800,
        type: TransactionType.expense,
        categoryId: 'cat_exp_market',
        date: DateTime(now.year, now.month - 1, 10),
      ),
      _sample(
        title: 'Giyim Alışverişi',
        amount: 3400,
        type: TransactionType.expense,
        categoryId: 'cat_exp_shopping',
        date: DateTime(now.year, now.month - 1, 18),
      ),
      // 2 ay önce
      _sample(
        title: 'Aylık Maaş',
        amount: 40000,
        type: TransactionType.income,
        categoryId: 'cat_inc_salary',
        date: DateTime(now.year, now.month - 2, 1),
      ),
      _sample(
        title: 'Ev Kirası',
        amount: 16500,
        type: TransactionType.expense,
        categoryId: 'cat_exp_rent',
        date: DateTime(now.year, now.month - 2, 2),
      ),
      _sample(
        title: 'Faturalar ve Market',
        amount: 7200,
        type: TransactionType.expense,
        categoryId: 'cat_exp_bills',
        date: DateTime(now.year, now.month - 2, 14),
      ),
    ];

    for (final tx in samples) {
      await _db.upsertTransaction(tx);
    }
    await loadTransactions();
  }

  TransactionModel _sample({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
  }) {
    final safeDay = date.day.clamp(1, DateTime.now().day);
    final finalDate = (date.year == DateTime.now().year &&
            date.month == DateTime.now().month)
        ? DateTime(date.year, date.month, safeDay)
        : date;
    return TransactionModel(
      id: _uuid.v4(),
      title: title,
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: finalDate,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      isDeleted: false,
      isSynced: false,
    );
  }
}
