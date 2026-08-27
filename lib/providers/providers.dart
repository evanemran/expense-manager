import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_repository.dart';
import '../data/auth_repository.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/expense.dart';
import '../models/recurring_series.dart';
import '../models/user_profile.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

final appRepositoryProvider = Provider<AppRepository>((ref) => AppRepository());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authState();
});

final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final auth = ref.watch(authStateProvider).value;
  if (auth == null) return Stream.value(null);
  return ref.watch(appRepositoryProvider).watchProfile(auth.uid);
});

final categoriesProvider = StreamProvider<List<SpendCategory>>((ref) {
  final auth = ref.watch(authStateProvider).value;
  if (auth == null) return Stream.value(const []);
  return ref.watch(appRepositoryProvider).watchCategories(auth.uid);
});

final activeCategoriesProvider = Provider<List<SpendCategory>>((ref) {
  final categories = ref.watch(categoriesProvider).value ?? const [];
  return categories.where((c) => !c.isArchived).toList();
});

final expensesProvider = StreamProvider<List<Expense>>((ref) {
  final auth = ref.watch(authStateProvider).value;
  if (auth == null) return Stream.value(const []);
  return ref.watch(appRepositoryProvider).watchExpenses(auth.uid);
});

final monthIdProvider = Provider<String>((ref) => MonthBudget.idFor(DateTime.now()));

final budgetProvider = StreamProvider<MonthBudget?>((ref) {
  final auth = ref.watch(authStateProvider).value;
  if (auth == null) return Stream.value(null);
  final monthId = ref.watch(monthIdProvider);
  return ref.watch(appRepositoryProvider).watchBudget(auth.uid, monthId);
});

final recurringProvider = StreamProvider<List<RecurringSeries>>((ref) {
  final auth = ref.watch(authStateProvider).value;
  if (auth == null) return Stream.value(const []);
  return ref.watch(appRepositoryProvider).watchRecurring(auth.uid);
});

final bootstrapProvider = FutureProvider<void>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return;
  final auth = ref.read(authRepositoryProvider);
  final repo = ref.read(appRepositoryProvider);
  await repo.ensureProfileAndSeed(
    user: user,
    authProvider: auth.providerIdFor(user),
  );
  await repo.catchUpRecurring(user.uid);
});
