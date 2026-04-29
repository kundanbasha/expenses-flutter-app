import 'package:flutter/material.dart';

@immutable
class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.colorValue,
  });

  final String id;
  final String name;
  final int iconCodePoint;
  final int colorValue;

  IconData get icon =>
      IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  Color get color => Color(colorValue);

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'icon': iconCodePoint,
        'color': colorValue,
      };

  factory ExpenseCategory.fromMap(Map<String, Object?> map) => ExpenseCategory(
        id: map['id'] as String,
        name: map['name'] as String,
        iconCodePoint: map['icon'] as int,
        colorValue: map['color'] as int,
      );

  ExpenseCategory copyWith({
    String? name,
    int? iconCodePoint,
    int? colorValue,
  }) =>
      ExpenseCategory(
        id: id,
        name: name ?? this.name,
        iconCodePoint: iconCodePoint ?? this.iconCodePoint,
        colorValue: colorValue ?? this.colorValue,
      );
}

class DefaultCategories {
  static const List<ExpenseCategory> all = [
    ExpenseCategory(
      id: 'food',
      name: 'Food & Drinks',
      iconCodePoint: 0xe56c, // restaurant
      colorValue: 0xFFEF5350,
    ),
    ExpenseCategory(
      id: 'groceries',
      name: 'Groceries',
      iconCodePoint: 0xe8cc, // shopping_cart
      colorValue: 0xFF66BB6A,
    ),
    ExpenseCategory(
      id: 'transport',
      name: 'Transport',
      iconCodePoint: 0xe1d5, // directions_car
      colorValue: 0xFF42A5F5,
    ),
    ExpenseCategory(
      id: 'shopping',
      name: 'Shopping',
      iconCodePoint: 0xe8f6, // shopping_bag
      colorValue: 0xFFAB47BC,
    ),
    ExpenseCategory(
      id: 'bills',
      name: 'Bills & Utilities',
      iconCodePoint: 0xef72, // receipt_long
      colorValue: 0xFFFFA726,
    ),
    ExpenseCategory(
      id: 'health',
      name: 'Health',
      iconCodePoint: 0xe3f3, // local_hospital
      colorValue: 0xFFEC407A,
    ),
    ExpenseCategory(
      id: 'entertainment',
      name: 'Entertainment',
      iconCodePoint: 0xe02c, // movie
      colorValue: 0xFF26A69A,
    ),
    ExpenseCategory(
      id: 'travel',
      name: 'Travel',
      iconCodePoint: 0xe071, // flight
      colorValue: 0xFF5C6BC0,
    ),
    ExpenseCategory(
      id: 'education',
      name: 'Education',
      iconCodePoint: 0xe80c, // school
      colorValue: 0xFF8D6E63,
    ),
    ExpenseCategory(
      id: 'other',
      name: 'Other',
      iconCodePoint: 0xe148, // more_horiz
      colorValue: 0xFF78909C,
    ),
  ];
}
