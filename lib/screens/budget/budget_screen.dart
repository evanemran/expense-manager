import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/dates.dart';
import '../../models/budget.dart';
import '../../models/category.dart';
import '../../models/expense.dart';
import '../../models/money.dart';
import '../../providers/providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/buttons.dart';
import '../../widgets/chrome.dart';
import '../../widgets/spend_bar.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final currency = profile?.currency ?? 'USD';
    final budget = ref.watch(budgetProvider).value;
    final categories = ref.watch(activeCategoriesProvider);
    final expenses = ref.watch(expensesProvider).value ?? const <Expense>[];
    final now = DateTime.now();
    final monthStart = startOfMonth(now);
    final monthSpends = expenses.where((e) => !e.date.isBefore(monthStart));
    final spentOverall = monthSpends.fold<int>(0, (s, e) => s + e.amount);
    final spentByCat = <String, int>{};
    for (final e in monthSpends) {
      spentByCat[e.categoryId] = (spentByCat[e.categoryId] ?? 0) + e.amount;
    }

    final overallCap = budget?.overallCap;
    final remaining = overallCap == null
        ? null
        : (overallCap - spentOverall);
    final overCats = <({SpendCategory category, int overBy})>[];
    for (final cat in categories) {
      final cap = budget?.capFor(cat.id);
      if (cap == null) continue;
      final spent = spentByCat[cat.id] ?? 0;
      if (spent > cap) {
        overCats.add((category: cat, overBy: spent - cap));
      }
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          ScreenHeader(
            eyebrow: DateFormat('MMMM').format(now).toUpperCase(),
            title: 'Budget',
          ),
          const SizedBox(height: 20),
          AppCard(
            onTap: () => showBudgetCapSheet(
              context,
              title: 'Monthly cap',
              currency: currency,
              initial: overallCap,
              onSave: (value) async {
                final user = ref.read(authStateProvider).value;
                if (user == null) return;
                await ref.read(appRepositoryProvider).saveBudget(
                      uid: user.uid,
                      monthId: MonthBudget.idFor(now),
                      overallCap: value,
                    );
              },
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LEFT THIS MONTH',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  overallCap == null
                      ? 'Set a cap'
                      : formatMoney(remaining! < 0 ? 0 : remaining, currency),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  overallCap == null
                      ? 'Tap to set this month’s overall cap'
                      : 'of ${formatMoney(overallCap, currency)} · spent ${formatMoney(spentOverall, currency)}',
                  style: const TextStyle(
                    color: AppColors.mutedDark,
                    fontSize: 14,
                  ),
                ),
                if (overallCap != null && overallCap > 0) ...[
                  const SizedBox(height: 14),
                  SpendBar(
                    progress: spentOverall / overallCap,
                    over: spentOverall > overallCap,
                    height: 10,
                  ),
                ],
              ],
            ),
          ),
          if (overCats.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.peach,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${overCats.first.category.name} is ${formatMoney(overCats.first.overBy, currency)} over. You can still log spends.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.overText,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Categories',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                '${budget?.capsSet ?? 0} ${(budget?.capsSet ?? 0) == 1 ? 'cap' : 'caps'} set',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final cat in categories) ...[
            _CategoryBudgetCard(
              category: cat,
              spent: spentByCat[cat.id] ?? 0,
              cap: budget?.capFor(cat.id),
              currency: currency,
              onTap: () => showBudgetCapSheet(
                context,
                title: cat.name,
                currency: currency,
                initial: budget?.capFor(cat.id),
                allowClear: true,
                onSave: (value) async {
                  final user = ref.read(authStateProvider).value;
                  if (user == null) return;
                  final caps = Map<String, int>.from(
                    budget?.categoryCaps ?? {},
                  );
                  if (value == null || value <= 0) {
                    caps.remove(cat.id);
                  } else {
                    caps[cat.id] = value;
                  }
                  await ref.read(appRepositoryProvider).saveBudget(
                        uid: user.uid,
                        monthId: MonthBudget.idFor(DateTime.now()),
                        categoryCaps: caps,
                      );
                },
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  const _CategoryBudgetCard({
    required this.category,
    required this.spent,
    required this.cap,
    required this.currency,
    required this.onTap,
  });

  final SpendCategory category;
  final int spent;
  final int? cap;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final over = cap != null && spent > cap!;
    return AppCard(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        category.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (over) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.peach,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'OVER',
                          style: TextStyle(
                            color: AppColors.overText,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  cap == null
                      ? 'No cap'
                      : '${formatMoney(spent, currency)} / ${formatMoney(cap!, currency)}',
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (cap != null) ...[
            const SizedBox(height: 10),
            SpendBar(progress: spent / cap!, over: over),
          ],
        ],
      ),
    );
  }
}

Future<void> showBudgetCapSheet(
  BuildContext context, {
  required String title,
  required String currency,
  required int? initial,
  required Future<void> Function(int? value) onSave,
  bool allowClear = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(ctx).bottom,
      ),
      child: SheetScaffold(
        heightFactor: 0.48,
        child: _CapEditor(
          title: title,
          currency: currency,
          initial: initial,
          allowClear: allowClear,
          onSave: onSave,
        ),
      ),
    ),
  );
}

class _CapEditor extends StatefulWidget {
  const _CapEditor({
    required this.title,
    required this.currency,
    required this.initial,
    required this.onSave,
    required this.allowClear,
  });

  final String title;
  final String currency;
  final int? initial;
  final bool allowClear;
  final Future<void> Function(int? value) onSave;

  @override
  State<_CapEditor> createState() => _CapEditorState();
}

class _CapEditorState extends State<_CapEditor> {
  late final TextEditingController _controller;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final digits = decimalDigitsFor(widget.currency);
    _controller = TextEditingController(
      text: widget.initial == null
          ? ''
          : minorToMajorString(widget.initial!, digits),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save({int? override}) async {
    setState(() => _busy = true);
    try {
      if (override != null) {
        await widget.onSave(override);
      } else {
        final digits = decimalDigitsFor(widget.currency);
        await widget.onSave(majorStringToMinor(_controller.text, digits));
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              CloseCircle(onTap: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Amount',
            controller: _controller,
            hint: '0',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save',
            busy: _busy,
            onPressed: _save,
          ),
          if (widget.allowClear)
            TextAction(
              label: 'Remove cap',
              color: AppColors.mutedDark,
              onPressed: _busy ? () {} : () => _save(override: 0),
            ),
        ],
      ),
    );
  }
}
