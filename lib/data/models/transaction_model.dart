import 'category_model.dart';

class TransactionModel {
  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final DateTime date;
  final String? note;
  final int updatedAt;
  final bool isDeleted;
  final bool isSynced;

  const TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  TransactionModel copyWith({
    String? id,
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    DateTime? date,
    String? note,
    bool clearNote = false,
    int? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: clearNote ? null : (note ?? this.note),
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type.value,
      'category_id': categoryId,
      'date': date.millisecondsSinceEpoch,
      'note': note,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: TransactionType.fromValue(map['type'] as String),
      categoryId: map['category_id'] as String,
      date: DateTime.fromMillisecondsSinceEpoch((map['date'] as num).toInt()),
      note: map['note'] as String?,
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      isSynced: (map['is_synced'] as num? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type.value,
      'category_id': categoryId,
      'date': date.millisecondsSinceEpoch,
      'note': note,
      'updated_at': updatedAt,
      'is_deleted': isDeleted,
    };
  }

  factory TransactionModel.fromFirestore(Map<String, dynamic> data) {
    return TransactionModel(
      id: data['id'] as String,
      title: data['title'] as String,
      amount: (data['amount'] as num).toDouble(),
      type: TransactionType.fromValue(data['type'] as String),
      categoryId: data['category_id'] as String,
      date: DateTime.fromMillisecondsSinceEpoch((data['date'] as num).toInt()),
      note: data['note'] as String?,
      updatedAt: (data['updated_at'] as num).toInt(),
      isDeleted: data['is_deleted'] as bool? ?? false,
      isSynced: true,
    );
  }
}
