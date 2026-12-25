import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../local/database_helper.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class SyncResult {
  final bool success;
  final int uploadedCount;
  final int downloadedCount;
  final String message;

  const SyncResult({
    required this.success,
    this.uploadedCount = 0,
    this.downloadedCount = 0,
    required this.message,
  });
}

/// Firebase yapılandırılmamış olsa dahi uygulamanın offline modda
/// hatasız çalışmasını sağlayan bulut senkronizasyon servisi.
class FirebaseSyncService {
  bool _isConfigured = false;

  bool get isConfigured => _isConfigured;

  User? get currentUser {
    if (!_isConfigured) return null;
    return FirebaseAuth.instance.currentUser;
  }

  Stream<User?> get authStateChanges {
    if (!_isConfigured) return const Stream<User?>.empty();
    return FirebaseAuth.instance.authStateChanges();
  }

  Future<bool> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _isConfigured = true;
      return true;
    } catch (e) {
      debugPrint(
        'Firebase yapılandırması bulunamadı, offline modda devam ediliyor: $e',
      );
      _isConfigured = false;
      return false;
    }
  }

  Future<bool> hasInternetConnection() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<String?> signInWithEmail(String email, String password) async {
    if (!_isConfigured) {
      return 'Firebase henüz yapılandırılmamış. Lütfen README dosyasındaki kurulum adımlarını izleyin.';
    }
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code);
    } catch (e) {
      return 'Giriş yapılamadı: $e';
    }
  }

  Future<String?> registerWithEmail(String email, String password) async {
    if (!_isConfigured) {
      return 'Firebase henüz yapılandırılmamış. Lütfen README dosyasındaki kurulum adımlarını izleyin.';
    }
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code);
    } catch (e) {
      return 'Kayıt oluşturulamadı: $e';
    }
  }

  Future<void> signOut() async {
    if (!_isConfigured) return;
    await FirebaseAuth.instance.signOut();
  }

  /// Çift yönlü Last-Write-Wins (updatedAt) senkronizasyon.
  Future<SyncResult> syncAll(DatabaseHelper db) async {
    if (!_isConfigured) {
      return const SyncResult(
        success: false,
        message: 'Firebase yapılandırılmamış (Offline mod aktif).',
      );
    }

    final user = currentUser;
    if (user == null) {
      return const SyncResult(
        success: false,
        message: 'Bulut senkronizasyonu için giriş yapmalısınız.',
      );
    }

    final online = await hasInternetConnection();
    if (!online) {
      return const SyncResult(
        success: false,
        message: 'İnternet bağlantısı yok. Veriler yerel olarak saklandı.',
      );
    }

    try {
      final firestore = FirebaseFirestore.instance;
      final userDoc = firestore.collection('users').doc(user.uid);
      final categoriesRef = userDoc.collection('categories');
      final transactionsRef = userDoc.collection('transactions');

      int uploaded = 0;
      int downloaded = 0;

      // 1. Yerel kategorileri buluta gönder
      final unsyncedCategories = await db.getUnsyncedCategories();
      for (final cat in unsyncedCategories) {
        await categoriesRef
            .doc(cat.id)
            .set(cat.toFirestore(), SetOptions(merge: true));
        await db.markCategorySynced(cat.id);
        uploaded++;
      }

      // 2. Bulut kategorilerini yerele çek (Last-Write-Wins)
      final remoteCatSnap = await categoriesRef.get();
      for (final doc in remoteCatSnap.docs) {
        final remoteCat = CategoryModel.fromFirestore(doc.data());
        final localCat = await db.getCategoryById(remoteCat.id);
        if (localCat == null || remoteCat.updatedAt > localCat.updatedAt) {
          await db.upsertCategory(remoteCat);
          downloaded++;
        }
      }

      // 3. Yerel işlemleri buluta gönder
      final unsyncedTx = await db.getUnsyncedTransactions();
      for (final tx in unsyncedTx) {
        await transactionsRef
            .doc(tx.id)
            .set(tx.toFirestore(), SetOptions(merge: true));
        await db.markTransactionSynced(tx.id);
        uploaded++;
      }

      // 4. Bulut işlemlerini yerele çek (Last-Write-Wins)
      final remoteTxSnap = await transactionsRef.get();
      for (final doc in remoteTxSnap.docs) {
        final remoteTx = TransactionModel.fromFirestore(doc.data());
        final localTx = await db.getTransactionById(remoteTx.id);
        if (localTx == null || remoteTx.updatedAt > localTx.updatedAt) {
          await db.upsertTransaction(remoteTx);
          downloaded++;
        }
      }

      return SyncResult(
        success: true,
        uploadedCount: uploaded,
        downloadedCount: downloaded,
        message:
            'Senkronizasyon tamamlandı ($uploaded gönderildi, $downloaded alındı).',
      );
    } catch (e) {
      return SyncResult(
        success: false,
        message: 'Senkronizasyon hatası: $e',
      );
    }
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Geçersiz e-posta adresi.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı.';
      case 'wrong-password':
        return 'Şifre hatalı.';
      case 'email-already-in-use':
        return 'Bu e-posta adresi zaten kullanılıyor.';
      case 'weak-password':
        return 'Şifre en az 6 karakter olmalıdır.';
      case 'network-request-failed':
        return 'İnternet bağlantısı kurulamadı.';
      default:
        return 'Kimlik doğrulama hatası ($code).';
    }
  }
}
