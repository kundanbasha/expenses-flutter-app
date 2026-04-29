import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/models/category.dart';
import '../data/models/expense.dart';
import '../providers/providers.dart';
import '../utils/formatters.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final range = DateRange(Ranges.startOfMonth(now), Ranges.startOfNextMonth(now));
    
    final monthlyTotalAsync = ref.watch(totalInRangeProvider(range));
    final recentAsync = ref.watch(recentExpensesProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(recentExpensesProvider.notifier).refresh();
          ref.invalidate(totalInRangeProvider(range));
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const SizedBox(height: 24),
            _BalanceHeader(totalCents: monthlyTotalAsync.valueOrNull ?? 0),
            const SizedBox(height: 32),
            const _IncomeChart(),
            const SizedBox(height: 48),
            _RecentActivityHeader(),
            const SizedBox(height: 20),
            recentAsync.when(
              data: (expenses) => Column(
                children: [
                  for (final e in expenses.take(5))
                    _ActivityTile(
                      expense: e,
                      category: ref.watch(categoryByIdProvider(e.categoryId)),
                    ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _BalanceHeader extends StatelessWidget {
  const _BalanceHeader({required this.totalCents});
  final int totalCents;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'CURRENT BALANCE',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF666666),
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '\$',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Money.format(totalCents).replaceAll('\$', '').trim(),
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.trending_up, color: Color(0xFF47C272), size: 16),
              const SizedBox(width: 8),
              const Text(
                '+ 12.5%',
                style: TextStyle(
                  color: Color(0xFF47C272),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'this month',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IncomeChart extends StatelessWidget {
  const _IncomeChart();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: 7,
          minY: 0,
          maxY: 6,
          lineBarsData: [
            LineChartBarData(
              spots: const [
                FlSpot(0, 3),
                FlSpot(1, 3.5),
                FlSpot(2, 2.5),
                FlSpot(3, 3),
                FlSpot(4, 2.8),
                FlSpot(5, 4),
                FlSpot(6, 4.5),
                FlSpot(7, 4.3),
              ],
              isCurved: true,
              color: const Color(0xFF4A90E2),
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF4A90E2).withValues(alpha: 0.2),
                    const Color(0xFF4A90E2).withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivityHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        TextButton(
          onPressed: () {
            // Navigate to history or something
          },
          child: const Text(
            'View All',
            style: TextStyle(
              color: Color(0xFF4A90E2),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.expense, required this.category});
  final Expense expense;
  final ExpenseCategory? category;

  @override
  Widget build(BuildContext context) {
    final cat = category;
    final isIncome = expense.note?.toLowerCase().contains('deposit') ?? false;
    
    final amountText = isIncome
        ? '+\$${(expense.amountCents / 100).toStringAsFixed(2)}'
        : '-\$${(expense.amountCents / 100).toStringAsFixed(2)}';
    
    final amountColor = isIncome ? const Color(0xFF47C272) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              cat?.icon ?? Icons.shopping_bag_outlined,
              color: cat?.color ?? Colors.white.withValues(alpha: 0.7),
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.note ?? 'Expense',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${cat?.name ?? 'Other'} • ${DateFormats.dayLabel(expense.date)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.4),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amountText,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: amountColor,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

