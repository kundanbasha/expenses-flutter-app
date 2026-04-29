import 'package:flutter/foundation.dart';

@immutable
class Budget {
  const Budget({
    required this.id,
    required this.amountCents,
    this.categoryId,
  });

  final String id;
  final int amountCents;

  /// null = overall monthly budget; otherwise specific category.
  final String? categoryId;

  double get amount => amountCents / 100.0;

  bool get isOverall => categoryId == null;

  Map<String, Object?> toMap() => {
        'id': id,
        'amount_cents': amountCents,
        'category_id': categoryId,
      };

  factory Budget.fromMap(Map<String, Object?> map) => Budget(
        id: map['id'] as String,
        amountCents: map['amount_cents'] as int,
        categoryId: map['category_id'] as String?,
      );

  Budget copyWith({int? amountCents, String? categoryId}) => Budget(
        id: id,
        amountCents: amountCents ?? this.amountCents,
        categoryId: categoryId ?? this.categoryId,
      );
}
