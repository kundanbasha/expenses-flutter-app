import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../data/models/budget.dart';
import '../data/models/category.dart';
import '../data/models/expense.dart';

const _uuid = Uuid();

final databaseProvider = Provider<AppDatabase>((ref) => AppDatabase.instance);

// -------------------- Categories --------------------

final categoriesProvider =
    AsyncNotifierProvider<CategoriesNotifier, List<ExpenseCategory>>(
  CategoriesNotifier.new,
);

class CategoriesNotifier extends AsyncNotifier<List<ExpenseCategory>> {
  @override
  Future<List<ExpenseCategory>> build() async {
    return ref.read(databaseProvider).getCategories();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseProvider).getCategories(),
    );
  }
}

final categoryByIdProvider =
    Provider.family<ExpenseCategory?, String>((ref, id) {
  final cats = ref.watch(categoriesProvider).valueOrNull ?? const [];
  for (final c in cats) {
    if (c.id == id) return c;
  }
  return null;
});

// -------------------- Expenses --------------------

/// Recent expenses (used on home).
final recentExpensesProvider =
    AsyncNotifierProvider<RecentExpensesNotifier, List<Expense>>(
  RecentExpensesNotifier.new,
);

class RecentExpensesNotifier extends AsyncNotifier<List<Expense>> {
  @override
  Future<List<Expense>> build() async {
    return ref.read(databaseProvider).getExpenses(limit: 20);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(databaseProvider).getExpenses(limit: 20),
    );
  }
}

class DateRange {
  const DateRange(this.from, this.to);
  final DateTime from;
  final DateTime to;

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

final expensesInRangeProvider =
    FutureProvider.family<List<Expense>, DateRange>((ref, range) {
  // Depend on recentExpensesProvider to rebuild when data mutates.
  ref.watch(recentExpensesProvider);
  return ref
      .read(databaseProvider)
      .getExpenses(from: range.from, to: range.to);
});

final totalInRangeProvider =
    FutureProvider.family<int, DateRange>((ref, range) {
  ref.watch(recentExpensesProvider);
  return ref
      .read(databaseProvider)
      .totalInRange(from: range.from, to: range.to);
});

final sumByCategoryProvider =
    FutureProvider.family<Map<String, int>, DateRange>((ref, range) {
  ref.watch(recentExpensesProvider);
  return ref
      .read(databaseProvider)
      .sumByCategory(from: range.from, to: range.to);
});

final sumByMonthProvider =
    FutureProvider.family<Map<int, int>, int>((ref, year) {
  ref.watch(recentExpensesProvider);
  return ref.read(databaseProvider).sumByMonth(year);
});

// -------------------- Budgets --------------------

final budgetsProvider =
    AsyncNotifierProvider<BudgetsNotifier, List<Budget>>(BudgetsNotifier.new);

class BudgetsNotifier extends AsyncNotifier<List<Budget>> {
  @override
  Future<List<Budget>> build() async {
    return ref.read(databaseProvider).getBudgets();
  }

  Future<void> setOverallBudget(int amountCents) async {
    final db = ref.read(databaseProvider);
    final existing =
        (state.valueOrNull ?? const <Budget>[]).where((b) => b.isOverall);
    final id = existing.isEmpty ? _uuid.v4() : existing.first.id;
    await db.upsertBudget(Budget(id: id, amountCents: amountCents));
    await refresh();
  }

  Future<void> setCategoryBudget(String categoryId, int amountCents) async {
    final db = ref.read(databaseProvider);
    final existing = (state.valueOrNull ?? const <Budget>[])
        .where((b) => b.categoryId == categoryId);
    final id = existing.isEmpty ? _uuid.v4() : existing.first.id;
    await db.upsertBudget(
      Budget(id: id, amountCents: amountCents, categoryId: categoryId),
    );
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(databaseProvider).deleteBudget(id);
    await refresh();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(databaseProvider).getBudgets(),
    );
  }
}

// -------------------- Expense mutations --------------------

final expenseActionsProvider = Provider((ref) => ExpenseActions(ref));

class ExpenseActions {
  ExpenseActions(this.ref);
  final Ref ref;

  Future<void> add({
    required int amountCents,
    required String categoryId,
    required DateTime date,
    String? note,
  }) async {
    final expense = Expense(
      id: _uuid.v4(),
      amountCents: amountCents,
      categoryId: categoryId,
      date: date,
      note: note,
    );
    await ref.read(databaseProvider).insertExpense(expense);
    await ref.read(recentExpensesProvider.notifier).refresh();
  }

  Future<void> update(Expense expense) async {
    await ref.read(databaseProvider).updateExpense(expense);
    await ref.read(recentExpensesProvider.notifier).refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(databaseProvider).deleteExpense(id);
    await ref.read(recentExpensesProvider.notifier).refresh();
  }
}
