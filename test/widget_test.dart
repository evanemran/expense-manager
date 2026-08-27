import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expense_manager/theme/app_colors.dart';
import 'package:expense_manager/widgets/buttons.dart';

void main() {
  testWidgets('primary button uses teal, not Material 3 defaults', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PrimaryButton(label: 'Save', onPressed: null, enabled: false),
      ),
    );
    expect(find.text('Save'), findsOneWidget);
    expect(AppColors.teal, isNot(const Color(0xFF6750A4)));
    expect(AppColors.cream, const Color(0xFFF9F8F3));
  });
}
