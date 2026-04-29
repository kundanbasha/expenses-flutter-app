import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/models/budget.dart';
import '../data/models/category.dart';
import '../providers/providers.dart';
import '../utils/formatters.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final range = DateRange(Ranges.startOfMonth(now), Ranges.startOfNextMonth(now));

    final categoriesAsync = ref.watch(categoriesProvider);
    final budgetsAsync = ref.watch(budgetsProvider);
    final byCategoryAsync = ref.watch(sumByCategoryProvider(range));
    final monthTotalAsync = ref.watch(totalInRangeProvider(range));

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        const SizedBox(height: 24),
        const Text(
          'Budgets',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${DateFormat('MMMM yyyy').format(now)} Overview',
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withValues(alpha: 0.5),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            _ActionPill(
              icon: Icons.calendar_today,
              label: DateFormat("MMM 'yy").format(now),
              onTap: () {},
            ),
            const SizedBox(width: 12),
            _ActionPill(
              icon: Icons.add,
              label: 'New Budget',
              onTap: () {},
            ),
          ],
        ),
        const SizedBox(height: 32),
        budgetsAsync.when(
          data: (budgets) {
            final overall = budgets.where((b) => b.isOverall).toList();
            final cents = overall.isEmpty ? 0 : overall.first.amountCents;
            final spent = monthTotalAsync.valueOrNull ?? 0;
            return _OverallBudgetCard(
              amountCents: cents,
              spentCents: spent,
              onTap: () => _editOverall(context, ref, budgetsAsync),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('$e'),
        ),
        const SizedBox(height: 32),
        categoriesAsync.when(
          data: (categories) {
            final budgets = budgetsAsync.valueOrNull ?? const <Budget>[];
            final byCategory = byCategoryAsync.valueOrNull ?? const <String, int>{};
            return Column(
              children: [
                for (final c in categories)
                  _CategoryBudgetCard(
                    category: c,
                    amountCents: _findBudget(budgets, c.id)?.amountCents ?? 0,
                    spentCents: byCategory[c.id] ?? 0,
                    onTap: () => _editCategory(context, ref, c, budgets),
                  ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('$e'),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Budget? _findBudget(List<Budget> budgets, String categoryId) {
    for (final b in budgets) {
      if (b.categoryId == categoryId) return b;
    }
    return null;
  }

  Future<void> _editOverall(BuildContext context, WidgetRef ref, AsyncValue<List<Budget>> budgetsAsync) async {
    final budgets = budgetsAsync.valueOrNull ?? const <Budget>[];
    final overall = budgets.where((b) => b.isOverall).toList();
    final current = overall.isEmpty ? 0 : overall.first.amountCents;
    final cents = await _promptAmount(context, title: 'Monthly budget', initialCents: current);
    if (cents == null) return;
    await ref.read(budgetsProvider.notifier).setOverallBudget(cents);
  }

  Future<void> _editCategory(BuildContext context, WidgetRef ref, ExpenseCategory category, List<Budget> budgets) async {
    final existing = _findBudget(budgets, category.id);
    final cents = await _promptAmount(context, title: '${category.name} budget', initialCents: existing?.amountCents ?? 0);
    if (cents == null) return;
    if (cents == 0 && existing != null) {
      await ref.read(budgetsProvider.notifier).remove(existing.id);
    } else {
      await ref.read(budgetsProvider.notifier).setCategoryBudget(category.id, cents);
    }
  }

  Future<int?> _promptAmount(BuildContext context, {required String title, required int initialCents}) async {
    final controller = TextEditingController(text: initialCents == 0 ? '' : (initialCents / 100.0).toStringAsFixed(2));
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    if (isIOS) {
      return showCupertinoDialog<int?>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CupertinoTextField(
              controller: controller,
              autofocus: true,
              placeholder: '0.00',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            ),
          ),
          actions: [
            CupertinoDialogAction(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('Cancel')),
            CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.of(ctx).pop(Money.parse(controller.text) ?? 0), child: const Text('Save')),
          ],
        ),
      );
    }

    return showDialog<int?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          decoration: const InputDecoration(hintText: '0.00'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(Money.parse(controller.text) ?? 0), child: const Text('Save')),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallBudgetCard extends StatelessWidget {
  const _OverallBudgetCard({required this.amountCents, required this.spentCents, this.onTap});
  final int amountCents;
  final int spentCents;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = amountCents > 0 ? (spentCents / amountCents).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).toInt();
    final over = amountCents > 0 && spentCents > amountCents;
    final remaining = amountCents - spentCents;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TOTAL MONTHLY SPEND',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF666666), letterSpacing: 1.2),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  Money.format(spentCents),
                  style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -1),
                ),
                const SizedBox(width: 8),
                Text(
                  '/ ${Money.format(amountCents)}',
                  style: TextStyle(fontSize: 20, color: Colors.white.withValues(alpha: 0.4), fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.trending_up, color: Color(0xFF4A90E2), size: 16),
                const SizedBox(width: 8),
                Text(
                  over
                      ? 'Over budget by ${Money.format(-remaining)}'
                      : 'On track to save ${Money.format(remaining)} this month',
                  style: const TextStyle(color: Color(0xFF4A90E2), fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Overall Budget', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                Text('$percent% Used', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                valueColor: AlwaysStoppedAnimation(over ? Colors.redAccent : const Color(0xFF333333)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  const _CategoryBudgetCard({required this.category, required this.amountCents, required this.spentCents, this.onTap});
  final ExpenseCategory category;
  final int amountCents;
  final int spentCents;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasBudget = amountCents > 0;
    final ratio = hasBudget ? (spentCents / amountCents).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).toInt();
    final over = hasBudget && spentCents > amountCents;
    final remaining = amountCents - spentCents;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(width: 4, color: category.color),
              Expanded(
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(category.icon, color: category.color, size: 24),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(category.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
                                  const SizedBox(height: 4),
                                  Text('Monthly Budget', style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.4))),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(Money.format(spentCents), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                                const SizedBox(height: 4),
                                Text('/ ${Money.format(amountCents)}', style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.4))),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('$percent% Used', style: TextStyle(color: over ? Colors.redAccent : Colors.white.withValues(alpha: 0.6), fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(
                              over ? '${Money.format(-remaining)} over' : (remaining == 0 ? 'Fixed' : '${Money.format(remaining)} left'),
                              style: TextStyle(color: over ? Colors.redAccent : Colors.white.withValues(alpha: 0.4), fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 4,
                            backgroundColor: Colors.white.withValues(alpha: 0.05),
                            valueColor: AlwaysStoppedAnimation(over ? Colors.redAccent : const Color(0xFF333333)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
