import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expenses/app.dart';

void main() {
  testWidgets('App builds without throwing', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ExpensesApp()),
    );
    expect(find.byType(MaterialApp).evaluate().isNotEmpty, isTrue);
  });
}
