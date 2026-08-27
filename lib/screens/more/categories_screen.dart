import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/category.dart';
import '../../models/expense.dart';
import '../../providers/providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/buttons.dart';
import '../../widgets/category_ui.dart';
import '../../widgets/chrome.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider);
    final expenses = ref.watch(expensesProvider).value ?? const <Expense>[];
    final counts = <String, int>{};
    for (final e in expenses) {
      counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }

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
              'Categories',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < categories.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.line),
                    _CategoryRow(
                      category: categories[i],
                      count: counts[categories[i].id] ?? 0,
                      onTap: () => showEditCategorySheet(
                        context,
                        category: categories[i],
                        spendCount: counts[categories[i].id] ?? 0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: TextAction(
                label: '+ Add category',
                onPressed: () => showAddCategorySheet(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.count,
    required this.onTap,
  });

  final SpendCategory category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = count == 1 ? '1 spend' : '$count spends';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryIconBox(category: category, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(label, style: const TextStyle(color: AppColors.muted)),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

Future<void> showAddCategorySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: const SheetScaffold(
        heightFactor: 0.46,
        child: _CategoryEditor(),
      ),
    ),
  );
}

Future<void> showEditCategorySheet(
  BuildContext context, {
  required SpendCategory category,
  required int spendCount,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SheetScaffold(
        heightFactor: 0.5,
        child: _CategoryEditor(category: category, spendCount: spendCount),
      ),
    ),
  );
}

class _CategoryEditor extends ConsumerStatefulWidget {
  const _CategoryEditor({this.category, this.spendCount = 0});

  final SpendCategory? category;
  final int spendCount;

  @override
  ConsumerState<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<_CategoryEditor> {
  late final TextEditingController _name;
  bool _busy = false;

  bool get _isEdit => widget.category != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(appRepositoryProvider);
      if (_isEdit) {
        await repo.renameCategory(
          uid: user.uid,
          categoryId: widget.category!.id,
          name: name,
        );
      } else {
        final existing = ref.read(categoriesProvider).value ?? [];
        final sort = existing.isEmpty
            ? 0
            : existing.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) +
                1;
        await repo.addCategory(uid: user.uid, name: name, sortOrder: sort);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _archiveOrDelete() async {
    final user = ref.read(authStateProvider).value;
    if (user == null || widget.category == null) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(appRepositoryProvider);
      if (widget.spendCount > 0) {
        await repo.archiveCategory(
          uid: user.uid,
          categoryId: widget.category!.id,
        );
      } else {
        await repo.deleteCategory(
          uid: user.uid,
          categoryId: widget.category!.id,
        );
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEdit ? 'Edit category' : 'Add category',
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
          if (_isEdit && widget.spendCount > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Used in ${widget.spendCount} ${widget.spendCount == 1 ? 'spend' : 'spends'}. Archive instead of delete.',
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(label: 'Save', busy: _busy, onPressed: _save),
          if (_isEdit)
            TextAction(
              label: widget.spendCount > 0 ? 'Archive' : 'Delete',
              color: widget.spendCount > 0
                  ? AppColors.mutedDark
                  : AppColors.danger,
              onPressed: _busy ? () {} : _archiveOrDelete,
            ),
        ],
      ),
    );
  }
}
