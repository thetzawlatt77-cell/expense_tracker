import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:expense_tracker/models/income.dart';

class IncomeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get _currentUserId => _auth.currentUser?.uid;

  // Collection reference for incomes
  CollectionReference get _incomesCollection => 
      _firestore.collection('incomes');

  // Add a new income
  Future<String> addIncome(Income income) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final incomeWithUserId = income.copyWith(userId: _currentUserId!);
      final docRef = await _incomesCollection.add(incomeWithUserId.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add income: $e');
    }
  }

  // Update an existing income
  Future<void> updateIncome(Income income) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      if (income.id == null) {
        throw Exception('Income ID cannot be null for update');
      }

      final updatedIncome = income.copyWith(
        userId: _currentUserId!,
        updatedAt: DateTime.now(),
      );

      await _incomesCollection.doc(income.id).update(updatedIncome.toMap());
    } catch (e) {
      throw Exception('Failed to update income: $e');
    }
  }

  // Delete an income
  Future<void> deleteIncome(String incomeId) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      await _incomesCollection.doc(incomeId).delete();
    } catch (e) {
      throw Exception('Failed to delete income: $e');
    }
  }

  // Get incomes stream for real-time updates
  Stream<List<Income>> getIncomesStream() {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    return _incomesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
      final incomes = snapshot.docs.map((doc) => Income.fromFirestore(doc)).toList();
      // Sort in memory instead of using Firestore orderBy
      incomes.sort((a, b) => b.date.compareTo(a.date));
      return incomes;
    });
  }

  // Get incomes for a specific month
  Stream<List<Income>> getIncomesForMonth(DateTime month) {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    return _incomesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
      final incomes = snapshot.docs.map((doc) => Income.fromFirestore(doc)).toList();
      // Filter and sort in memory
      final filteredIncomes = incomes.where((income) {
        return income.date.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
               income.date.isBefore(endOfMonth.add(const Duration(days: 1)));
      }).toList();
      filteredIncomes.sort((a, b) => b.date.compareTo(a.date));
      return filteredIncomes;
    });
  }

  // Get incomes by category
  Stream<List<Income>> getIncomesByCategory(String category) {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    return _incomesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
      final incomes = snapshot.docs.map((doc) => Income.fromFirestore(doc)).toList();
      // Filter and sort in memory
      final filteredIncomes = incomes.where((income) => income.category == category).toList();
      filteredIncomes.sort((a, b) => b.date.compareTo(a.date));
      return filteredIncomes;
    });
  }

  // Get total incomes for current month
  Future<double> getTotalIncomesThisMonth() async {
    if (_currentUserId == null) return 0.0;

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    try {
      final snapshot = await _incomesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      double total = 0.0;
      for (var doc in snapshot.docs) {
        final income = Income.fromFirestore(doc);
        // Filter in memory
        if (income.date.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
            income.date.isBefore(endOfMonth.add(const Duration(days: 1)))) {
          total += income.amount;
        }
      }
      return total;
    } catch (e) {
      print('Failed to get total incomes: $e');
      return 0.0;
    }
  }

  // Get total incomes overall
  Future<double> getTotalIncomes() async {
    if (_currentUserId == null) return 0.0;

    try {
      final snapshot = await _incomesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      double total = 0.0;
      for (var doc in snapshot.docs) {
        final income = Income.fromFirestore(doc);
        total += income.amount;
      }
      return total;
    } catch (e) {
      print('Failed to get total incomes: $e');
      return 0.0;
    }
  }

  // Get incomes summary by category
  Future<Map<String, double>> getIncomesSummaryByCategory() async {
    if (_currentUserId == null) return {};

    try {
      final snapshot = await _incomesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      Map<String, double> categoryTotals = {};
      for (var doc in snapshot.docs) {
        final income = Income.fromFirestore(doc);
        categoryTotals[income.category] = 
            (categoryTotals[income.category] ?? 0.0) + income.amount;
      }
      return categoryTotals;
    } catch (e) {
      print('Failed to get incomes by category: $e');
      return {};
    }
  }

  // Get incomes for specific period (for reports)
  Future<List<Income>> getIncomesForPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (_currentUserId == null) return [];

    try {
      final snapshot = await _incomesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      final incomes = snapshot.docs.map((doc) => Income.fromFirestore(doc)).toList();
      
      return incomes.where((income) {
        return income.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
               income.date.isBefore(endDate.add(const Duration(days: 1)));
      }).toList();
    } catch (e) {
      print('Failed to get incomes for period: $e');
      return [];
    }
  }
}
