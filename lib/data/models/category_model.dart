import 'package:flutter/material.dart';
import '../../core/constants/default_categories.dart';

enum TransactionType {
  expense,
  income;

  String get value => name;

  String get label => this == TransactionType.expense ? 'Gider' : 'Gelir';

  static TransactionType fromValue(String value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

class CategoryModel {
  final String id;
  final String name;
  final TransactionType type;
  final int iconKey;
  final int colorValue;
  final bool isDefault;
  final int updatedAt;
  final bool isDeleted;
  final bool isSynced;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  Color get color => Color(colorValue);
  IconData get icon => AppIcons.getIcon(iconKey);

  CategoryModel copyWith({
    String? id,
    String? name,
    TransactionType? type,
    int? iconKey,
    int? colorValue,
    bool? isDefault,
    int? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.value,
      'icon_key': iconKey,
      'color_value': colorValue,
      'is_default': isDefault ? 1 : 0,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      type: TransactionType.fromValue(map['type'] as String),
      iconKey: (map['icon_key'] as num).toInt(),
      colorValue: (map['color_value'] as num).toInt(),
      isDefault: (map['is_default'] as num? ?? 0) == 1,
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      isSynced: (map['is_synced'] as num? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'name': name,
      'type': type.value,
      'icon_key': iconKey,
      'color_value': colorValue,
      'is_default': isDefault,
      'updated_at': updatedAt,
      'is_deleted': isDeleted,
    };
  }

  factory CategoryModel.fromFirestore(Map<String, dynamic> data) {
    return CategoryModel(
      id: data['id'] as String,
      name: data['name'] as String,
      type: TransactionType.fromValue(data['type'] as String),
      iconKey: (data['icon_key'] as num).toInt(),
      colorValue: (data['color_value'] as num).toInt(),
      isDefault: data['is_default'] as bool? ?? false,
      updatedAt: (data['updated_at'] as num).toInt(),
      isDeleted: data['is_deleted'] as bool? ?? false,
      isSynced: true,
    );
  }
}
