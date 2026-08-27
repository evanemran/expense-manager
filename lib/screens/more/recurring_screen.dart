import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/category.dart';
import '../../models/money.dart';
import '../../models/recurring_series.dart';
import '../../providers/providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/buttons.dart';
import '../../widgets/category_ui.dart';
import '../../widgets/chrome.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = (ref.watch(recurringProvider).value ?? const <RecurringSeries>[])
        .where((s) => s.isActive)
        .toList();
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <SpendCategory>[])
        c.id: c,
    };
    final currency = ref.watch(userProfileProvider).value?.currency ?? 'USD';

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            BackLink(
              label: 'More',
              color: AppColors.teal,
              onTap: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 8),
            const Text(
              'Recurring',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 20),
            for (final item in series) ...[
              _SeriesCard(
                series: item,
                category: categories[item.categoryId],
                currency: currency,
                onTap: () => showSeriesSheet(context, series: item),
              ),
              const SizedBox(height: 10),
            ],
            Center(
              child: TextAction(
                label: '+ Add recurring',
                onPressed: () => showSeriesSheet(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeriesCard extends StatelessWidget {
  const _SeriesCard({
    required this.series,
    required this.category,
    required this.currency,
    required this.onTap,
  });

  final RecurringSeries series;
  final SpendCategory? category;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cat = category ??
        const SpendCategory(
          id: 'other',
          name: 'Other',
          color: 0xFFE5E4DC,
          icon: 'other',
          sortOrder: 99,
          isArchived: false,
          isDefault: false,
        );
    final freq = series.frequency == RecurringFrequency.weekly
        ? 'Weekly'
        : 'Monthly';
    final next = DateFormat('d MMM').format(series.nextDate);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          CategoryIconBox(category: cat, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  series.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${cat.name} · $freq · next $next',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(series.amount, currency),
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

Future<void> showSeriesSheet(
  BuildContext context, {
  RecurringSeries? series,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SheetScaffold(
        heightFactor: 0.82,
        child: _SeriesEditor(series: series),
      ),
    ),
  );
}

class _SeriesEditor extends ConsumerStatefulWidget {
  const _SeriesEditor({this.series});

  final RecurringSeries? series;

  @override
  ConsumerState<_SeriesEditor> createState() => _SeriesEditorState();
}

class _SeriesEditorState extends ConsumerState<_SeriesEditor> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late String? _categoryId;
  late RecurringFrequency _frequency;
  late DateTime _nextDate;
  bool _busy = false;

  bool get _isEdit => widget.series != null;

  @override
  void initState() {
    super.initState();
    final s = widget.series;
    _name = TextEditingController(text: s?.name ?? '');
    _categoryId = s?.categoryId;
    _frequency = s?.frequency ?? RecurringFrequency.monthly;
    _nextDate = s?.nextDate ?? DateTime.now();
    final currency = ref.read(userProfileProvider).value?.currency ?? 'USD';
    _amount = TextEditingController(
      text: s == null
          ? ''
          : minorToMajorString(s.amount, decimalDigitsFor(currency)),
    );
    _name.addListener(_onFields);
    _amount.addListener(_onFields);
  }

  void _onFields() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _name.removeListener(_onFields);
    _amount.removeListener(_onFields);
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _nextDate = picked);
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(userProfileProvider).value;
    if (user == null || profile == null) return;
    if (_name.text.trim().isEmpty || _categoryId == null) return;
    final amount = majorStringToMinor(
      _amount.text,
      decimalDigitsFor(profile.currency),
    );
    if (amount <= 0) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(appRepositoryProvider);
      final series = RecurringSeries(
        id: widget.series?.id ?? '',
        name: _name.text.trim(),
        amount: amount,
        categoryId: _categoryId!,
        frequency: _frequency,
        nextDate: _nextDate,
        isActive: true,
      );
      if (_isEdit) {
        await repo.updateRecurring(uid: user.uid, series: series);
      } else {
        await repo.addRecurring(uid: user.uid, series: series);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    final user = ref.read(authStateProvider).value;
    if (user == null || widget.series == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(appRepositoryProvider).stopRecurring(
            uid: user.uid,
            seriesId: widget.series!.id,
          );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(activeCategoriesProvider);
    final canSave =
        _name.text.trim().isNotEmpty &&
        _categoryId != null &&
        _amount.text.trim().isNotEmpty &&
        !_busy;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: ListView(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEdit ? 'Edit series' : 'Add recurring',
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
          LabeledField(label: 'Name', controller: _name, hint: 'Name'),
          const SizedBox(height: 12),
          LabeledField(
            label: 'Amount',
            controller: _amount,
            hint: '0',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 14),
          CategoryChips(
            categories: categories,
            selectedId: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.creamDeep,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _Seg(
                  label: 'Monthly',
                  selected: _frequency == RecurringFrequency.monthly,
                  onTap: () => setState(
                    () => _frequency = RecurringFrequency.monthly,
                  ),
                ),
                _Seg(
                  label: 'Weekly',
                  selected: _frequency == RecurringFrequency.weekly,
                  onTap: () => setState(
                    () => _frequency = RecurringFrequency.weekly,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'NEXT DATE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('d MMM y').format(_nextDate),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save',
            enabled: canSave,
            busy: _busy,
            onPressed: canSave ? _save : null,
          ),
          if (_isEdit)
            TextAction(
              label: 'Stop series',
              color: AppColors.danger,
              onPressed: _busy ? () {} : _stop,
            ),
        ],
      ),
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
