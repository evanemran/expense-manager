import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/dates.dart';
import '../../models/category.dart';
import '../../models/expense.dart';
import '../../models/money.dart';
import '../../providers/providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/category_ui.dart';
import '../../widgets/chrome.dart';
import 'expense_sheets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bootstrapProvider);
    final profile = ref.watch(userProfileProvider).value;
    final expenses = ref.watch(expensesProvider).value ?? const <Expense>[];
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <SpendCategory>[])
        c.id: c,
    };
    final currency = profile?.currency ?? 'USD';
    final now = DateTime.now();
    final todayStart = startOfDay(now);
    final weekStart = startOfWeekMonday(now);
    final monthStart = startOfMonth(now);

    int sumFrom(DateTime start) => expenses
        .where((e) => !e.date.isBefore(start))
        .fold<int>(0, (sum, e) => sum + e.amount);

    final todayTotal = sumFrom(todayStart);
    final weekTotal = sumFrom(weekStart);
    final monthTotal = sumFrom(monthStart);
    final todayItems = expenses.where((e) => !e.date.isBefore(todayStart)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final dateLine = DateFormat('EEEE d MMM').format(now).toUpperCase();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          ScreenHeader(eyebrow: dateLine, title: 'Today'),
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              children: [
                _TotalCell(label: 'Today', value: formatMoney(todayTotal, currency)),
                _divider(),
                _TotalCell(
                  label: 'This week',
                  value: formatMoney(weekTotal, currency),
                ),
                _divider(),
                _TotalCell(
                  label: 'This month',
                  value: formatMoney(monthTotal, currency),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Activity',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                '${todayItems.length} ${todayItems.length == 1 ? 'spend' : 'spends'}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (todayItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No spends yet today. Tap + to log one.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 15),
              ),
            )
          else
            for (final expense in todayItems) ...[
              _ExpenseRow(
                expense: expense,
                category: categories[expense.categoryId],
                onTap: () => showExpenseDetailSheet(context, expense: expense),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 36, color: AppColors.line);
}

class _TotalCell extends StatelessWidget {
  const _TotalCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({
    required this.expense,
    required this.category,
    required this.onTap,
  });

  final Expense expense;
  final SpendCategory? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = SpendCategory(
      id: expense.categoryId,
      name: 'Other',
      color: 0xFFE5E4DC,
      icon: 'other',
      sortOrder: 99,
      isArchived: false,
      isDefault: false,
    );
    final cat = category ?? fallback;
    final time = DateFormat('H:mm').format(expense.date);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CategoryIconBox(category: cat, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.note?.trim().isNotEmpty == true
                      ? expense.note!.trim()
                      : cat.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${cat.name} · $time',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (expense.isRecurring) ...[
                      const SizedBox(width: 8),
                      const RecurringBadge(),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatMoney(expense.amount, expense.currency),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
