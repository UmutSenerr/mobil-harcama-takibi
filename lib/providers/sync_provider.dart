import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../data/local/database_helper.dart';
import '../data/remote/firebase_sync_service.dart';

class SyncProvider extends ChangeNotifier {
  final FirebaseSyncService syncService;
  final DatabaseHelper _db;

  bool _isSyncing = false;
  int _pendingCount = 0;
  DateTime? _lastSyncedAt;
  String? _statusMessage;

  SyncProvider({
    required this.syncService,
    DatabaseHelper? db,
  }) : _db = db ?? DatabaseHelper.instance;

  bool get isConfigured => syncService.isConfigured;
  User? get currentUser => syncService.currentUser;
  bool get isSignedIn => currentUser != null;
  bool get isSyncing => _isSyncing;
  int get pendingCount => _pendingCount;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get statusMessage => _statusMessage;

  Future<void> refreshPendingCount() async {
    _pendingCount = await _db.getPendingSyncCount();
    notifyListeners();
  }

  Future<String?> signIn(String email, String password) async {
    final error = await syncService.signInWithEmail(email, password);
    notifyListeners();
    return error;
  }

  Future<String?> register(String email, String password) async {
    final error = await syncService.registerWithEmail(email, password);
    notifyListeners();
    return error;
  }

  Future<void> signOut() async {
    await syncService.signOut();
    _statusMessage = 'Çıkış yapıldı. Offline modda kullanmaya devam edebilirsiniz.';
    notifyListeners();
  }

  Future<SyncResult> syncNow({
    Future<void> Function()? onDataChanged,
  }) async {
    if (_isSyncing) {
      return const SyncResult(
        success: false,
        message: 'Senkronizasyon zaten devam ediyor.',
      );
    }

    _isSyncing = true;
    notifyListeners();

    try {
      final result = await syncService.syncAll(_db);
      _statusMessage = result.message;
      if (result.success) {
        _lastSyncedAt = DateTime.now();
        if (onDataChanged != null) {
          await onDataChanged();
        }
      }
      await refreshPendingCount();
      return result;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
