import 'package:flutter/foundation.dart';

@immutable
class Expense {
  const Expense({
    required this.id,
    required this.amountCents,
    required this.categoryId,
    required this.date,
    this.note,
  });

  final String id;
  final int amountCents;
  final String categoryId;
  final DateTime date;
  final String? note;

  double get amount => amountCents / 100.0;

  Map<String, Object?> toMap() => {
        'id': id,
        'amount_cents': amountCents,
        'category_id': categoryId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
      };

  factory Expense.fromMap(Map<String, Object?> map) => Expense(
        id: map['id'] as String,
        amountCents: map['amount_cents'] as int,
        categoryId: map['category_id'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
        note: map['note'] as String?,
      );

  Expense copyWith({
    int? amountCents,
    String? categoryId,
    DateTime? date,
    String? note,
  }) =>
      Expense(
        id: id,
        amountCents: amountCents ?? this.amountCents,
        categoryId: categoryId ?? this.categoryId,
        date: date ?? this.date,
        note: note ?? this.note,
      );
}
