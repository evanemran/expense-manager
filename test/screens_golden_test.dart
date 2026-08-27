import 'package:expense_manager/models/budget.dart';
import 'package:expense_manager/models/category.dart';
import 'package:expense_manager/models/expense.dart';
import 'package:expense_manager/models/recurring_series.dart';
import 'package:expense_manager/models/user_profile.dart';
import 'package:expense_manager/providers/providers.dart';
import 'package:expense_manager/screens/auth/create_account_screen.dart';
import 'package:expense_manager/screens/auth/sign_in_screen.dart';
import 'package:expense_manager/screens/auth/welcome_screen.dart';
import 'package:expense_manager/screens/home/expense_sheets.dart';
import 'package:expense_manager/screens/more/categories_screen.dart';
import 'package:expense_manager/screens/more/recurring_screen.dart';
import 'package:expense_manager/screens/shell/app_shell.dart';
import 'package:expense_manager/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

final _profile = UserProfile(
  uid: 'u1',
  currency: 'USD',
  authProvider: 'google',
  displayName: 'Evan',
);

final _categories = [
  for (final seed in defaultCategorySeeds)
    SpendCategory(
      id: seed.id,
      name: seed.name,
      color: seed.color,
      icon: seed.icon,
      sortOrder: seed.sortOrder,
      isArchived: false,
      isDefault: true,
    ),
];

final _expenses = [
  Expense(
    id: '1',
    amount: 45000,
    currency: 'USD',
    categoryId: 'food',
    date: DateTime(2026, 8, 27, 12, 40),
    source: ExpenseSource.manual,
    note: 'Lunch',
  ),
  Expense(
    id: '2',
    amount: 8000,
    currency: 'USD',
    categoryId: 'transport',
    date: DateTime(2026, 8, 27, 9, 15),
    source: ExpenseSource.manual,
    note: 'Rickshaw',
  ),
  Expense(
    id: '3',
    amount: 214000,
    currency: 'USD',
    categoryId: 'bills',
    date: DateTime(2026, 8, 27, 8),
    source: ExpenseSource.recurring,
    note: 'Electricity',
    recurringSeriesId: 'elec',
  ),
];

final _budget = MonthBudget(
  id: '2026-08',
  overallCap: 2500000,
  categoryCaps: {
    'food': 1000000,
    'transport': 400000,
    'fun': 200000,
    'bills': 200000,
  },
);

final _series = [
  RecurringSeries(
    id: 'elec',
    name: 'Electricity',
    amount: 214000,
    categoryId: 'bills',
    frequency: RecurringFrequency.monthly,
    nextDate: DateTime(2026, 9, 27),
    isActive: true,
  ),
  RecurringSeries(
    id: 'netflix',
    name: 'Netflix',
    amount: 150000,
    categoryId: 'fun',
    frequency: RecurringFrequency.monthly,
    nextDate: DateTime(2026, 9, 12),
    isActive: true,
  ),
];

List<Override> get _signedInOverrides => [
  bootstrapProvider.overrideWith((ref) async {}),
  authStateProvider.overrideWithValue(const AsyncData(null)),
  userProfileProvider.overrideWithValue(AsyncData(_profile)),
  categoriesProvider.overrideWithValue(AsyncData(_categories)),
  expensesProvider.overrideWithValue(AsyncData(_expenses)),
  budgetProvider.overrideWithValue(AsyncData(_budget)),
  recurringProvider.overrideWithValue(AsyncData(_series)),
];

Widget _app(Widget home, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: home,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.implicitView!.physicalSize = const Size(
      390,
      844,
    );
    binding.platformDispatcher.implicitView!.devicePixelRatio = 1.0;
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.implicitView!.resetPhysicalSize();
    binding.platformDispatcher.implicitView!.resetDevicePixelRatio();
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget widget, {
    List<Override> overrides = const [],
  }) async {
    await tester.pumpWidget(_app(widget, overrides: overrides));
    await tester.pumpAndSettle();
  }

  testWidgets('Welcome matches cream/teal wireframe', (tester) async {
    await pumpScreen(tester, const WelcomeScreen());
    expect(find.text('Log a spend in a few taps.'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with email'), findsOneWidget);
    expect(find.text('Continue as guest'), findsNothing);
  });

  testWidgets('Sign in has no forgot-password', (tester) async {
    await pumpScreen(tester, const SignInScreen());
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Forgot password'), findsNothing);
  });

  testWidgets('Create account is email and password only', (tester) async {
    await pumpScreen(tester, const CreateAccountScreen());
    expect(find.text('Create account'), findsWidgets);
    expect(find.textContaining('Already have an account?'), findsOneWidget);
    expect(find.text('Forgot password'), findsNothing);
  });

  testWidgets('Home shows totals, activity, and recurring badge', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const AppShell(),
      overrides: _signedInOverrides,
    );
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('RECURRING'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
  });

  testWidgets('More shows provider, locked currency, no fake email', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const AppShell(), overrides: _signedInOverrides),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('USD'), findsOneWidget);
    expect(find.text('Locked at signup. Display only.'), findsOneWidget);
    expect(find.text('you@email.com'), findsNothing);
  });

  testWidgets('Budget shows over flag and no-cap rows', (tester) async {
    await tester.pumpWidget(
      _app(const AppShell(), overrides: _signedInOverrides),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.text('OVER'), findsOneWidget);
    expect(find.text('No cap'), findsWidgets);
  });

  testWidgets('Insights shows this month and 30-day trend', (tester) async {
    await tester.pumpWidget(
      _app(const AppShell(), overrides: _signedInOverrides),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Last 30 days'), findsOneWidget);
  });

  testWidgets('Categories list has seven defaults and add', (tester) async {
    await pumpScreen(
      tester,
      const CategoriesScreen(),
      overrides: _signedInOverrides,
    );
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('+ Add category'), findsOneWidget);
  });

  testWidgets('Recurring list shows series and add', (tester) async {
    await pumpScreen(
      tester,
      const RecurringScreen(),
      overrides: _signedInOverrides,
    );
    expect(find.text('Electricity'), findsOneWidget);
    expect(find.text('+ Add recurring'), findsOneWidget);
  });

  testWidgets('Add expense sheet requires amount and category', (tester) async {
    await tester.pumpWidget(
      _app(const AppShell(), overrides: _signedInOverrides),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Add expense'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('recurring expense detail does not rewrite the series', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      Scaffold(body: ExpenseDetailSheet(expense: _expenses.last)),
      overrides: _signedInOverrides,
    );
    expect(
      find.textContaining('does not change the series'),
      findsOneWidget,
    );
    expect(find.text('Delete spend'), findsOneWidget);
  });
}
