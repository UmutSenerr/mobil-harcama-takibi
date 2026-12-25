import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app.dart';
import 'data/local/database_helper.dart';
import 'data/remote/firebase_sync_service.dart';
import 'providers/category_provider.dart';
import 'providers/sync_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/transaction_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);

  DatabaseHelper.ensureInitialized();

  final syncService = FirebaseSyncService();
  await syncService.initialize();

  final themeProvider = ThemeProvider();
  final categoryProvider = CategoryProvider();
  final transactionProvider = TransactionProvider();
  final syncProvider = SyncProvider(syncService: syncService);

  await Future.wait([
    themeProvider.load(),
    categoryProvider.loadCategories(),
    transactionProvider.loadTransactions(),
    syncProvider.refreshPendingCount(),
  ]);

  runApp(
    MobilHarcamaApp(
      themeProvider: themeProvider,
      categoryProvider: categoryProvider,
      transactionProvider: transactionProvider,
      syncProvider: syncProvider,
    ),
  );
}
