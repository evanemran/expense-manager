import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/dates.dart';
import '../../models/expense.dart';
import '../../models/money.dart';
import '../../providers/providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chrome.dart';
import '../../widgets/spend_bar.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final currency = profile?.currency ?? 'USD';
    final expenses = ref.watch(expensesProvider).value ?? const <Expense>[];
    final categories = ref.watch(activeCategoriesProvider);
    final now = DateTime.now();
    final monthStart = startOfMonth(now);
    final monthSpends = expenses.where((e) => !e.date.isBefore(monthStart));
    final monthTotal = monthSpends.fold<int>(0, (s, e) => s + e.amount);
    final byCat = <String, int>{};
    for (final e in monthSpends) {
      byCat[e.categoryId] = (byCat[e.categoryId] ?? 0) + e.amount;
    }
    final rows = [
      for (final cat in categories)
        if ((byCat[cat.id] ?? 0) > 0) (name: cat.name, amount: byCat[cat.id]!),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    final maxAmount = rows.isEmpty ? 1 : rows.first.amount;

    final start30 = dateOnly(now).subtract(const Duration(days: 29));
    final daily = List<int>.filled(30, 0);
    for (final e in expenses) {
      final d = dateOnly(e.date);
      if (d.isBefore(start30) || d.isAfter(dateOnly(now))) continue;
      final index = d.difference(start30).inDays;
      if (index >= 0 && index < 30) daily[index] += e.amount;
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          ScreenHeader(
            eyebrow: DateFormat('MMMM').format(now).toUpperCase(),
            title: 'Insights',
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'This month',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                formatMoney(monthTotal, currency),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            child: rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No spends this month yet.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        _CatRow(
                          name: rows[i].name,
                          amount: formatMoney(rows[i].amount, currency),
                          progress: rows[i].amount / maxAmount,
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Last 30 days',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: _TrendChart(values: daily),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('d MMM').format(start30),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      DateFormat(
                        'd MMM',
                      ).format(start30.add(const Duration(days: 15))),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      DateFormat('d MMM').format(now),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CatRow extends StatelessWidget {
  const _CatRow({
    required this.name,
    required this.amount,
    required this.progress,
  });

  final String name;
  final String amount;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            name,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        Expanded(child: SpendBar(progress: progress, height: 8)),
        const SizedBox(width: 10),
        SizedBox(
          width: 78,
          child: Text(
            amount,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _TrendPainter(values));
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values);

  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = values.fold<int>(0, math.max).clamp(1, 1 << 30);
    final step = values.length == 1 ? size.width : size.width / (values.length - 1);
    Offset pointAt(int i) {
      final x = i * step;
      final y = size.height - (values[i] / maxV) * (size.height * 0.9);
      return Offset(x, y);
    }

    final path = Path()..moveTo(0, size.height);
    path.lineTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pointAt(i).dx, pointAt(i).dy);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.teal.withValues(alpha: 0.35),
          AppColors.teal.withValues(alpha: 0.02),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, fill);

    final line = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(pointAt(i).dx, pointAt(i).dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.teal
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values;
}
