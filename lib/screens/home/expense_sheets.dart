import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/dates.dart';
import '../../models/category.dart';
import '../../models/expense.dart';
import '../../models/money.dart';
import '../../providers/providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/buttons.dart';
import '../../widgets/category_ui.dart';
import '../../widgets/chrome.dart';
import '../../widgets/keypad.dart';

Future<void> showAddExpenseSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (_) => const SheetScaffold(child: AddExpenseSheet()),
  );
}

Future<void> showExpenseDetailSheet(
  BuildContext context, {
  required Expense expense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (_) => SheetScaffold(
      heightFactor: 0.72,
      child: ExpenseDetailSheet(expense: expense),
    ),
  );
}

class AddExpenseSheet extends ConsumerStatefulWidget {
  const AddExpenseSheet({super.key});

  @override
  ConsumerState<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<AddExpenseSheet> {
  late AmountInput _amount;
  String? _categoryId;
  DateTime _date = DateTime.now();
  String? _note;
  bool _busy = false;
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    final currency = ref.read(userProfileProvider).value?.currency ?? 'USD';
    _amount = AmountInput(decimalDigits: decimalDigitsFor(currency));
    _inited = true;
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(userProfileProvider).value;
    if (user == null || profile == null || _categoryId == null) return;
    if (!_amount.hasAmount) return;
    setState(() => _busy = true);
    try {
      final selected = dateOnly(_date);
      final now = DateTime.now();
      final date = DateTime(
        selected.year,
        selected.month,
        selected.day,
        now.hour,
        now.minute,
      );
      await ref.read(appRepositoryProvider).addExpense(
            uid: user.uid,
            amount: _amount.minorUnits,
            currency: profile.currency,
            categoryId: _categoryId!,
            date: date,
            note: _note,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: _note ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Note'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Add note'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      setState(() => _note = result.trim().isEmpty ? null : result.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).value;
    final currency = profile?.currency ?? 'USD';
    final categories = ref.watch(activeCategoriesProvider);
    final canSave = _amount.hasAmount && _categoryId != null && !_busy;
    final today = dateOnly(DateTime.now());
    final dateLabel = dateOnly(_date) == today
        ? 'Today'
        : DateFormat('d MMM').format(_date);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Add expense',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              CloseCircle(onTap: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: AmountHero(
              symbol: currencySymbol(currency),
              amountText: _amount.text,
            ),
          ),
          const SizedBox(height: 12),
          CategoryChips(
            categories: categories,
            selectedId: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetaLink(
                  icon: Icons.calendar_today_outlined,
                  label: dateLabel,
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _MetaLink(
                  icon: Icons.edit_outlined,
                  label: _note ?? 'Add note',
                  muted: _note == null,
                  onTap: _editNote,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Save',
            enabled: canSave,
            busy: _busy,
            onPressed: canSave ? _save : null,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: NumericKeypad(
              showDecimal: _amount.decimalDigits > 0,
              onDigit: (d) => setState(() => _amount.typeDigit(d)),
              onBackspace: () => setState(_amount.backspace),
            ),
          ),
        ],
      ),
    );
  }
}

class ExpenseDetailSheet extends ConsumerStatefulWidget {
  const ExpenseDetailSheet({super.key, required this.expense});

  final Expense expense;

  @override
  ConsumerState<ExpenseDetailSheet> createState() => _ExpenseDetailSheetState();
}

class _ExpenseDetailSheetState extends ConsumerState<ExpenseDetailSheet> {
  late AmountInput _amount;
  late String _categoryId;
  late DateTime _date;
  String? _note;
  bool _busy = false;
  bool _showKeypad = false;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    _amount = AmountInput(
      decimalDigits: decimalDigitsFor(expense.currency),
      initial: minorToMajorString(
        expense.amount,
        decimalDigitsFor(expense.currency),
      ),
    );
    _categoryId = expense.categoryId;
    _date = expense.date;
    _note = expense.note;
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).value;
    if (user == null || !_amount.hasAmount) return;
    setState(() => _busy = true);
    try {
      await ref.read(appRepositoryProvider).updateExpense(
            uid: user.uid,
            expenseId: widget.expense.id,
            amount: _amount.minorUnits,
            categoryId: _categoryId,
            date: _date,
            note: _note,
          );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(appRepositoryProvider).deleteExpense(
            uid: user.uid,
            expenseId: widget.expense.id,
          );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: _note ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Note'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Add note'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      setState(() => _note = result.trim().isEmpty ? null : result.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(activeCategoriesProvider);
    final allCategories =
        ref.watch(categoriesProvider).value ?? const <SpendCategory>[];
    SpendCategory? category;
    for (final item in allCategories) {
      if (item.id == _categoryId) {
        category = item;
        break;
      }
    }
    final today = dateOnly(DateTime.now());
    final datePrefix = dateOnly(_date) == today
        ? 'Today'
        : DateFormat('d MMM').format(_date);
    final time = DateFormat('H:mm').format(_date);
    final title = widget.expense.note?.trim().isNotEmpty == true
        ? widget.expense.note!.trim()
        : (category?.name ?? 'Spend');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              CloseCircle(onTap: () => Navigator.pop(context)),
            ],
          ),
          if (widget.expense.isRecurring) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'From a recurring series. Editing or deleting this spend does not change the series.',
                style: TextStyle(
                  color: AppColors.tealDark,
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: AmountHero(
              symbol: currencySymbol(widget.expense.currency),
              amountText: _amount.text,
              onTap: () => setState(() => _showKeypad = !_showKeypad),
            ),
          ),
          const SizedBox(height: 16),
          CategoryChips(
            categories: categories,
            selectedId: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetaLink(
                  icon: Icons.calendar_today_outlined,
                  label: '$datePrefix, $time',
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _MetaLink(
                  icon: Icons.edit_outlined,
                  label: _note ?? 'Add note',
                  muted: _note == null,
                  onTap: _editNote,
                ),
              ),
            ],
          ),
          if (_showKeypad) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: NumericKeypad(
                showDecimal: _amount.decimalDigits > 0,
                onDigit: (d) => setState(() => _amount.typeDigit(d)),
                onBackspace: () => setState(_amount.backspace),
              ),
            ),
          ],
          const Spacer(),
          PrimaryButton(
            label: 'Save',
            enabled: _amount.hasAmount,
            busy: _busy,
            onPressed: _amount.hasAmount ? _save : null,
          ),
          TextAction(
            label: 'Delete spend',
            color: AppColors.danger,
            onPressed: _busy ? () {} : _delete,
          ),
        ],
      ),
    );
  }
}

class _MetaLink extends StatelessWidget {
  const _MetaLink({
    required this.icon,
    required this.label,
    required this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.mutedDark),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: muted ? AppColors.muted : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
