import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/budget.dart';
import '../models/category.dart';
import '../models/expense.dart';
import '../models/recurring_series.dart';
import '../models/user_profile.dart';
import 'currency.dart';
import 'dates.dart';
import 'recurring_catchup.dart';

class AppRepository {
  AppRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _categories(String uid) =>
      _userDoc(uid).collection('categories');

  CollectionReference<Map<String, dynamic>> _expenses(String uid) =>
      _userDoc(uid).collection('expenses');

  CollectionReference<Map<String, dynamic>> _budgets(String uid) =>
      _userDoc(uid).collection('budgets');

  CollectionReference<Map<String, dynamic>> _recurring(String uid) =>
      _userDoc(uid).collection('recurring');

  Stream<UserProfile?> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromDoc(doc);
    });
  }

  Stream<List<SpendCategory>> watchCategories(String uid) {
    return _categories(uid).orderBy('sortOrder').snapshots().map((snap) {
      return snap.docs.map(SpendCategory.fromDoc).toList();
    });
  }

  Stream<List<Expense>> watchExpenses(String uid) {
    return _expenses(uid).orderBy('date', descending: true).snapshots().map((
      snap,
    ) {
      return snap.docs.map(Expense.fromDoc).toList();
    });
  }

  Stream<MonthBudget?> watchBudget(String uid, String monthId) {
    return _budgets(uid).doc(monthId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return MonthBudget.fromDoc(doc);
    });
  }

  Stream<List<RecurringSeries>> watchRecurring(String uid) {
    return _recurring(uid).snapshots().map((snap) {
      final items = snap.docs.map(RecurringSeries.fromDoc).toList();
      items.sort((a, b) => a.nextDate.compareTo(b.nextDate));
      return items;
    });
  }

  Future<void> ensureProfileAndSeed({
    required User user,
    required String authProvider,
  }) async {
    final ref = _userDoc(user.uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        tx.update(ref, {
          'email': user.email,
          'displayName': user.displayName,
          'photoUrl': user.photoURL,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      tx.set(ref, {
        'email': user.email,
        'displayName': user.displayName,
        'photoUrl': user.photoURL,
        'currency': currencyCodeFromLocale(),
        'authProvider': authProvider,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    await _seedDefaultCategories(user.uid);
  }

  Future<void> _seedDefaultCategories(String uid) async {
    final existing = await _categories(uid).limit(1).get();
    if (existing.docs.isNotEmpty) return;
    final batch = _db.batch();
    for (final seed in defaultCategorySeeds) {
      batch.set(_categories(uid).doc(seed.id), seed.toMap());
    }
    await batch.commit();
  }

  Future<void> catchUpRecurring(String uid, {DateTime? now}) async {
    final today = dateOnly(now ?? DateTime.now());
    final profile = await _userDoc(uid).get();
    final currency = (profile.data()?['currency'] as String?) ?? 'USD';
    final seriesSnap = await _recurring(uid).get();
    for (final doc in seriesSnap.docs) {
      final series = RecurringSeries.fromDoc(doc);
      if (!series.isActive) continue;
      final dues = dueDatesUntil(
        nextDate: series.nextDate,
        today: today,
        frequency: series.frequency,
      );
      if (dues.isEmpty) continue;
      for (final due in dues) {
        final expenseId = recurringExpenseId(series.id, due);
        final expenseRef = _expenses(uid).doc(expenseId);
        await _db.runTransaction((tx) async {
          final existing = await tx.get(expenseRef);
          if (existing.exists) return;
          tx.set(expenseRef, {
            'amount': series.amount,
            'currency': currency,
            'categoryId': series.categoryId,
            'note': series.name,
            'date': Timestamp.fromDate(
              DateTime(due.year, due.month, due.day, 8),
            ),
            'source': 'recurring',
            'recurringSeriesId': series.id,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
      }
      final next = advanceRecurring(dues.last, series.frequency);
      await doc.reference.update({
        'nextDate': Timestamp.fromDate(next),
      });
    }
  }

  Future<void> addExpense({
    required String uid,
    required int amount,
    required String currency,
    required String categoryId,
    required DateTime date,
    String? note,
  }) async {
    await _expenses(uid).add({
      'amount': amount,
      'currency': currency,
      'categoryId': categoryId,
      'date': Timestamp.fromDate(date),
      'source': 'manual',
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateExpense({
    required String uid,
    required String expenseId,
    required int amount,
    required String categoryId,
    required DateTime date,
    String? note,
  }) async {
    await _expenses(uid).doc(expenseId).update({
      'amount': amount,
      'categoryId': categoryId,
      'date': Timestamp.fromDate(date),
      'note': (note == null || note.trim().isEmpty) ? FieldValue.delete() : note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteExpense({
    required String uid,
    required String expenseId,
  }) {
    return _expenses(uid).doc(expenseId).delete();
  }

  Future<void> saveBudget({
    required String uid,
    required String monthId,
    int? overallCap,
    Map<String, int>? categoryCaps,
  }) async {
    final ref = _budgets(uid).doc(monthId);
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (overallCap != null) updates['overallCap'] = overallCap;
    if (categoryCaps != null) updates['categoryCaps'] = categoryCaps;
    await ref.set(updates, SetOptions(merge: true));
  }

  Future<void> addCategory({
    required String uid,
    required String name,
    int sortOrder = 100,
  }) async {
    await _categories(uid).add({
      'name': name.trim(),
      'color': 0xFFE5E4DC,
      'icon': 'other',
      'sortOrder': sortOrder,
      'isArchived': false,
      'isDefault': false,
    });
  }

  Future<void> renameCategory({
    required String uid,
    required String categoryId,
    required String name,
  }) {
    return _categories(uid).doc(categoryId).update({'name': name.trim()});
  }

  Future<void> archiveCategory({
    required String uid,
    required String categoryId,
  }) {
    return _categories(uid).doc(categoryId).update({'isArchived': true});
  }

  Future<void> deleteCategory({
    required String uid,
    required String categoryId,
  }) {
    return _categories(uid).doc(categoryId).delete();
  }

  Future<String> addRecurring({
    required String uid,
    required RecurringSeries series,
  }) async {
    final ref = await _recurring(uid).add(series.toMap());
    return ref.id;
  }

  Future<void> updateRecurring({
    required String uid,
    required RecurringSeries series,
  }) {
    return _recurring(uid).doc(series.id).set(series.toMap());
  }

  Future<void> stopRecurring({
    required String uid,
    required String seriesId,
  }) {
    return _recurring(uid).doc(seriesId).update({'isActive': false});
  }
}
