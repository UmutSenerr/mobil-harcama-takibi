import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobil_harcama_takibi/app.dart';
import 'package:mobil_harcama_takibi/data/local/database_helper.dart';
import 'package:mobil_harcama_takibi/data/models/category_model.dart';
import 'package:mobil_harcama_takibi/data/remote/firebase_sync_service.dart';
import 'package:mobil_harcama_takibi/providers/category_provider.dart';
import 'package:mobil_harcama_takibi/providers/sync_provider.dart';
import 'package:mobil_harcama_takibi/providers/theme_provider.dart';
import 'package:mobil_harcama_takibi/providers/transaction_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
    DatabaseHelper.ensureInitialized();
  });

  group('SQLite & Provider İş Mantığı Testleri', () {
    late DatabaseHelper db;
    late CategoryProvider categoryProvider;
    late TransactionProvider txProvider;

    setUp(() async {
      db = DatabaseHelper.forTesting(inMemoryDatabasePath);
      categoryProvider = CategoryProvider(db: db);
      txProvider = TransactionProvider(db: db);
      await categoryProvider.loadCategories();
      await txProvider.loadTransactions();
    });

    tearDown(() async {
      await db.close();
    });

    test('Varsayılan kategoriler otomatik yüklenir ve özel kategori eklenebilir', () async {
      expect(categoryProvider.categories.length, greaterThanOrEqualTo(10));

      final custom = await categoryProvider.addCategory(
        name: 'Abonelikler',
        type: TransactionType.expense,
        iconKey: 13,
        colorValue: 0xFF8B5CF6,
      );

      expect(categoryProvider.findById(custom.id)?.name, 'Abonelikler');

      await categoryProvider.deleteCategory(custom.id);
      expect(categoryProvider.findById(custom.id), isNull);
    });

    test('Gelir-gider ekleme, bakiye ve grafik hesaplamaları doğru çalışır', () async {
      final month = DateTime(2026, 12, 1);
      txProvider.setSelectedMonth(month);

      await txProvider.addTransaction(
        title: 'Maaş',
        amount: 30000,
        type: TransactionType.income,
        categoryId: 'cat_inc_salary',
        date: DateTime(2026, 12, 1),
      );
      await txProvider.addTransaction(
        title: 'Market',
        amount: 3000,
        type: TransactionType.expense,
        categoryId: 'cat_exp_market',
        date: DateTime(2026, 12, 5),
      );
      await txProvider.addTransaction(
        title: 'Kira',
        amount: 12000,
        type: TransactionType.expense,
        categoryId: 'cat_exp_rent',
        date: DateTime(2026, 12, 5),
      );

      expect(txProvider.totalIncome, 30000);
      expect(txProvider.totalExpense, 15000);
      expect(txProvider.totalBalance, 15000);

      // Pasta grafik dağılımı: Kira %80, Market %20
      final breakdown = txProvider.categoryBreakdown(
        month: month,
        type: TransactionType.expense,
      );
      expect(breakdown.length, 2);
      expect(breakdown.first.categoryId, 'cat_exp_rent');
      expect(breakdown.first.percentage, closeTo(80.0, 0.01));

      // Çubuk grafik: Son 6 ay
      final bars = txProvider.lastMonthsComparison(endMonth: month, count: 6);
      expect(bars.length, 6);
      expect(bars.last.income, 30000);
      expect(bars.last.expense, 15000);

      // Çizgi grafik: 5. günde toplam 15.000 TL gider
      final trend = txProvider.dailyTrend(
        month: month,
        type: TransactionType.expense,
      );
      final day5 = trend.firstWhere((p) => p.day == 5);
      expect(day5.amount, 15000);

      // Arama filtresi
      txProvider.setSearchQuery('mark');
      expect(txProvider.filteredTransactions.length, 1);
      expect(txProvider.filteredTransactions.first.title, 'Market');
    });
  });

  testWidgets('Uygulama offline modda ana ekran ve sekmelerle açılır', (
    WidgetTester tester,
  ) async {
    final db = DatabaseHelper.forTesting(inMemoryDatabasePath);
    final themeProvider = ThemeProvider();
    final categoryProvider = CategoryProvider(db: db);
    final transactionProvider = TransactionProvider(db: db);
    final syncProvider = SyncProvider(
      syncService: FirebaseSyncService(),
      db: db,
    );

    await tester.runAsync(() async {
      await categoryProvider.loadCategories();
      await transactionProvider.loadTransactions();
    });

    await tester.pumpWidget(
      MobilHarcamaApp(
        themeProvider: themeProvider,
        categoryProvider: categoryProvider,
        transactionProvider: transactionProvider,
        syncProvider: syncProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Harcama Takibi'), findsOneWidget);
    expect(find.text('Toplam Bakiye'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);

    // İstatistik sekmesine geç
    await tester.tap(find.text('İstatistik'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori Dağılımı'), findsOneWidget);
    expect(find.text('Aylık Gelir - Gider Karşılaştırması'), findsOneWidget);

    await tester.runAsync(() => db.close());
  });
}
