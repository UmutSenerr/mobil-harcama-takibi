import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/local/database_helper.dart';
import '../data/models/category_model.dart';

class CategoryProvider extends ChangeNotifier {
  final DatabaseHelper _db;
  final Uuid _uuid = const Uuid();

  List<CategoryModel> _categories = [];
  bool _isLoading = false;

  CategoryProvider({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  bool get isLoading => _isLoading;

  List<CategoryModel> byType(TransactionType type) =>
      _categories.where((c) => c.type == type).toList();

  CategoryModel? findById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> loadCategories() async {
    _isLoading = true;
    notifyListeners();
    try {
      _categories = await _db.getCategories();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CategoryModel> addCategory({
    required String name,
    required TransactionType type,
    required int iconKey,
    required int colorValue,
  }) async {
    final category = CategoryModel(
      id: _uuid.v4(),
      name: name.trim(),
      type: type,
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      isDeleted: false,
      isSynced: false,
    );
    await _db.upsertCategory(category);
    await loadCategories();
    return category;
  }

  Future<void> updateCategory(CategoryModel category) async {
    final updated = category.copyWith(
      name: category.name.trim(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      isSynced: false,
    );
    await _db.upsertCategory(updated);
    await loadCategories();
  }

  Future<void> deleteCategory(String id) async {
    await _db.softDeleteCategory(id);
    await loadCategories();
  }
}
