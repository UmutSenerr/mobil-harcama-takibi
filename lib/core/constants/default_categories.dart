import 'package:flutter/material.dart';
import '../../data/models/category_model.dart';

class AppIcons {
  static const Map<int, IconData> byKey = {
    1: Icons.shopping_cart_outlined,
    2: Icons.restaurant_outlined,
    3: Icons.directions_bus_outlined,
    4: Icons.receipt_long_outlined,
    5: Icons.home_outlined,
    6: Icons.medical_services_outlined,
    7: Icons.shopping_bag_outlined,
    8: Icons.movie_outlined,
    9: Icons.school_outlined,
    10: Icons.fitness_center_outlined,
    11: Icons.flight_outlined,
    12: Icons.pets_outlined,
    13: Icons.subscriptions_outlined,
    14: Icons.local_cafe_outlined,
    15: Icons.more_horiz_outlined,
    16: Icons.account_balance_wallet_outlined,
    17: Icons.work_outline,
    18: Icons.trending_up_outlined,
    19: Icons.card_giftcard_outlined,
    20: Icons.savings_outlined,
    21: Icons.laptop_mac_outlined,
    22: Icons.directions_car_outlined,
    23: Icons.bolt_outlined,
    24: Icons.checkroom_outlined,
  };

  static IconData getIcon(int key) => byKey[key] ?? Icons.category_outlined;
}

class AppPalette {
  static const List<int> categoryColors = [
    0xFF0F766E, // Teal
    0xFF10B981, // Emerald
    0xFF3B82F6, // Blue
    0xFF6366F1, // Indigo
    0xFF8B5CF6, // Violet
    0xFFEC4899, // Pink
    0xFFEF4444, // Red
    0xFFF97316, // Orange
    0xFFF59E0B, // Amber
    0xFF14B8A6, // Cyan-Teal
    0xFF06B6D4, // Cyan
    0xFF64748B, // Slate
  ];
}

class DefaultCategories {
  static List<CategoryModel> get initial {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      // Gider kategorileri
      CategoryModel(
        id: 'cat_exp_market',
        name: 'Market',
        type: TransactionType.expense,
        iconKey: 1,
        colorValue: 0xFF10B981,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_food',
        name: 'Yemek & Kafe',
        type: TransactionType.expense,
        iconKey: 2,
        colorValue: 0xFFF97316,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_transport',
        name: 'Ulaşım',
        type: TransactionType.expense,
        iconKey: 3,
        colorValue: 0xFF3B82F6,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_bills',
        name: 'Faturalar',
        type: TransactionType.expense,
        iconKey: 4,
        colorValue: 0xFFF59E0B,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_rent',
        name: 'Kira & Ev',
        type: TransactionType.expense,
        iconKey: 5,
        colorValue: 0xFF6366F1,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_health',
        name: 'Sağlık',
        type: TransactionType.expense,
        iconKey: 6,
        colorValue: 0xFFEF4444,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_shopping',
        name: 'Alışveriş',
        type: TransactionType.expense,
        iconKey: 7,
        colorValue: 0xFFEC4899,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_entertainment',
        name: 'Eğlence',
        type: TransactionType.expense,
        iconKey: 8,
        colorValue: 0xFF8B5CF6,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_exp_other',
        name: 'Diğer Gider',
        type: TransactionType.expense,
        iconKey: 15,
        colorValue: 0xFF64748B,
        isDefault: true,
        updatedAt: now,
      ),

      // Gelir kategorileri
      CategoryModel(
        id: 'cat_inc_salary',
        name: 'Maaş',
        type: TransactionType.income,
        iconKey: 16,
        colorValue: 0xFF0F766E,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_inc_freelance',
        name: 'Ek Gelir',
        type: TransactionType.income,
        iconKey: 21,
        colorValue: 0xFF06B6D4,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_inc_invest',
        name: 'Yatırım',
        type: TransactionType.income,
        iconKey: 18,
        colorValue: 0xFF10B981,
        isDefault: true,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_inc_other',
        name: 'Diğer Gelir',
        type: TransactionType.income,
        iconKey: 19,
        colorValue: 0xFF14B8A6,
        isDefault: true,
        updatedAt: now,
      ),
    ];
  }
}
