import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/category.dart';
import '../providers/providers.dart';
import '../utils/formatters.dart';
import '../widgets/section_card.dart';

enum ReportRange { month, year }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportRange _range = ReportRange.month;
  late DateTime _cursor;

  @override
  void initState() {
    super.initState();
    _cursor = DateTime.now();
  }

  DateRange get _dateRange {
    if (_range == ReportRange.month) {
      return DateRange(
        Ranges.startOfMonth(_cursor),
        Ranges.startOfNextMonth(_cursor),
      );
    }
    return DateRange(
      Ranges.startOfYear(_cursor),
      Ranges.startOfNextYear(_cursor),
    );
  }

  String get _rangeLabel {
    if (_range == ReportRange.month) {
      return DateFormats.monthYear(_cursor);
    }
    return _cursor.year.toString();
  }

  void _shiftRange(int delta) {
    setState(() {
      if (_range == ReportRange.month) {
        _cursor = DateTime(_cursor.year, _cursor.month + delta);
      } else {
        _cursor = DateTime(_cursor.year + delta);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final range = _dateRange;
    final totalAsync = ref.watch(totalInRangeProvider(range));
    final byCategoryAsync = ref.watch(sumByCategoryProvider(range));
    final byMonthAsync = ref.watch(sumByMonthProvider(_cursor.year));
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        SegmentedButton<ReportRange>(
          segments: const [
            ButtonSegment(value: ReportRange.month, label: Text('Monthly')),
            ButtonSegment(value: ReportRange.year, label: Text('Yearly')),
          ],
          selected: {_range},
          onSelectionChanged: (s) => setState(() => _range = s.first),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            IconButton(
              onPressed: () => _shiftRange(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Center(
                child: Text(
                  _rangeLabel,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            IconButton(
              onPressed: () => _shiftRange(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SectionCard(
          child: totalAsync.when(
            data: (cents) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total spent',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Money.format(cents),
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'By category',
          child: byCategoryAsync.when(
            data: (byCategory) {
              if (byCategory.isEmpty) {
                return const _EmptyChart();
              }
              final total =
                  byCategory.values.fold<int>(0, (a, b) => a + b);
              final entries = byCategory.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));

              return Column(
                children: [
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 48,
                        sections: [
                          for (final e in entries)
                            PieChartSectionData(
                              value: e.value.toDouble(),
                              title:
                                  '${((e.value / total) * 100).toStringAsFixed(0)}%',
                              radius: 50,
                              color: _categoryColor(categories, e.key),
                              titleStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final e in entries)
                    _CategoryLegendRow(
                      color: _categoryColor(categories, e.key),
                      label: _categoryName(categories, e.key),
                      amountCents: e.value,
                      totalCents: total,
                    ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Monthly trend (${_cursor.year})',
          child: byMonthAsync.when(
            data: (byMonth) {
              final maxVal = byMonth.values.isEmpty
                  ? 0
                  : byMonth.values.reduce((a, b) => a > b ? a : b);
              if (maxVal == 0) return const _EmptyChart();
              return SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: (maxVal / 100.0) * 1.15,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              DateFormats.monthShort(v.toInt()),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var m = 1; m <= 12; m++)
                        BarChartGroupData(
                          x: m,
                          barRods: [
                            BarChartRodData(
                              toY: (byMonth[m] ?? 0) / 100.0,
                              width: 14,
                              borderRadius: BorderRadius.circular(4),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Top spending',
          child: byCategoryAsync.when(
            data: (byCategory) {
              if (byCategory.isEmpty) return const _EmptyChart();
              final entries = byCategory.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final top = entries.take(3).toList();
              return Column(
                children: [
                  for (var i = 0; i < top.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: _categoryColor(categories, top[i].key)
                                .withValues(alpha: 0.2),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                color: _categoryColor(categories, top[i].key),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _categoryName(categories, top[i].key),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            Money.format(top[i].value),
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
            loading: () => const SizedBox(),
            error: (e, _) => Text('$e'),
          ),
        ),
      ],
    );
  }

  Color _categoryColor(List<ExpenseCategory> categories, String id) {
    for (final c in categories) {
      if (c.id == id) return c.color;
    }
    return Colors.grey;
  }

  String _categoryName(List<ExpenseCategory> categories, String id) {
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    return 'Unknown';
  }
}

class _CategoryLegendRow extends StatelessWidget {
  const _CategoryLegendRow({
    required this.color,
    required this.label,
    required this.amountCents,
    required this.totalCents,
  });

  final Color color;
  final String label;
  final int amountCents;
  final int totalCents;

  @override
  Widget build(BuildContext context) {
    final pct = totalCents == 0 ? 0 : ((amountCents / totalCents) * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Text('$pct%',
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(width: 10),
          Text(
            Money.format(amountCents),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          'No data for this range',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
