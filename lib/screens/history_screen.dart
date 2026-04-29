import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/expense.dart';
import '../providers/providers.dart';
import '../utils/formatters.dart';
import '../widgets/expense_tile.dart';
import '../widgets/section_card.dart';
import 'add_expense_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  DateTime _cursor = DateTime.now();
  String? _filterCategoryId;

  @override
  Widget build(BuildContext context) {
    final range = DateRange(
      Ranges.startOfMonth(_cursor),
      Ranges.startOfNextMonth(_cursor),
    );
    final expensesAsync = ref.watch(expensesInRangeProvider(range));
    final totalAsync = ref.watch(totalInRangeProvider(range));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Expenses',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormats.monthYear(_cursor),
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF9E9E9E),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _SummaryCard(total: totalAsync.valueOrNull ?? 0),
        ),
        const SizedBox(height: 32),
        Expanded(
          child: expensesAsync.when(
            data: (expenses) {
              final filtered = _filterCategoryId == null
                  ? expenses
                  : expenses.where((e) => e.categoryId == _filterCategoryId).toList();
              
              if (filtered.isEmpty) {
                return const _EmptyHistory();
              }

              // Group expenses by date
              final grouped = _groupExpensesByDate(filtered);

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                itemCount: grouped.length,
                itemBuilder: (context, index) {
                  final group = grouped[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          _getDateLabel(group.date),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF666666),
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      ...group.expenses.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _DismissibleTile(
                          expense: e,
                          onEdit: () => _edit(e),
                        ),
                      )),
                    ],
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
          ),
        ),
      ],
    );
  }

  List<_ExpenseGroup> _groupExpensesByDate(List<Expense> expenses) {
    final Map<DateTime, List<Expense>> groups = {};
    for (final e in expenses) {
      final date = DateTime(e.date.year, e.date.month, e.date.day);
      groups.putIfAbsent(date, () => []).add(e);
    }
    final sortedDates = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedDates.map((d) => _ExpenseGroup(d, groups[d]!..sort((a, b) => b.date.compareTo(a.date)))).toList();
  }

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    
    if (date == today) return 'TODAY';
    if (date == yesterday) return 'YESTERDAY, ${DateFormats.monthDay(date).toUpperCase()}';
    return DateFormats.monthDay(date).toUpperCase();
  }

  Future<void> _edit(Expense expense) async {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    await Navigator.of(context, rootNavigator: true).push(
      isIOS
          ? CupertinoPageRoute(
              fullscreenDialog: true,
              builder: (_) => AddExpenseScreen(existing: expense),
            )
          : MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => AddExpenseScreen(existing: expense),
            ),
    );
  }
}

class _ExpenseGroup {
  final DateTime date;
  final List<Expense> expenses;
  _ExpenseGroup(this.date, this.expenses);
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total});
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1E1E1E),
            const Color(0xFF1A1A1A).withValues(alpha: 0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL SPENT',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF666666),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            Money.format(total),
            style: const TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.trending_down, color: Color(0xFF4A90E2), size: 16),
              const SizedBox(width: 8),
              Text(
                '12% less than last month',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF4A90E2).withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DismissibleTile extends ConsumerWidget {
  const _DismissibleTile({required this.expense, required this.onEdit});

  final Expense expense;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete expense?'),
            content: const Text('This cannot be undone.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel')),
              FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor:
                          Theme.of(context).colorScheme.error),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Delete')),
            ],
          ),
        );
        return confirm ?? false;
      },
      onDismissed: (_) async {
        await ref.read(expenseActionsProvider).remove(expense.id);
      },
      child: ExpenseTile(
        expense: expense,
        category: ref.watch(categoryByIdProvider(expense.categoryId)),
        onTap: onEdit,
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = color ?? scheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? base.withValues(alpha: 0.18)
              : scheme.surfaceContainerHigh,
          border: Border.all(
            color: selected ? base : Colors.transparent,
            width: 1.4,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text('No expenses in this period',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
