import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:expense_tracker/models/expense.dart';

class ExpenseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get _currentUserId => _auth.currentUser?.uid;

  // Collection reference for expenses
  CollectionReference get _expensesCollection => 
      _firestore.collection('expenses');

  // Add a new expense
  Future<String> addExpense(Expense expense) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final expenseWithUserId = expense.copyWith(userId: _currentUserId!);
      final docRef = await _expensesCollection.add(expenseWithUserId.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add expense: $e');
    }
  }

  // Update an existing expense
  Future<void> updateExpense(Expense expense) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      if (expense.id == null) {
        throw Exception('Expense ID cannot be null for update');
      }

      final updatedExpense = expense.copyWith(
        userId: _currentUserId!,
        updatedAt: DateTime.now(),
      );

      await _expensesCollection.doc(expense.id).update(updatedExpense.toMap());
    } catch (e) {
      throw Exception('Failed to update expense: $e');
    }
  }

  // Delete an expense
  Future<void> deleteExpense(String expenseId) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      // Delete the expense document
      await _expensesCollection.doc(expenseId).delete();
    } catch (e) {
      throw Exception('Failed to delete expense: $e');
    }
  }

  // Get expenses stream for real-time updates
  Stream<List<Expense>> getExpensesStream() {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    return _expensesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
      final expenses = snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      // Sort in memory instead of using Firestore orderBy
      expenses.sort((a, b) => b.date.compareTo(a.date));
      return expenses;
    });
  }

  // Get expenses for a specific month
  Stream<List<Expense>> getExpensesForMonth(DateTime month) {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    return _expensesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
      final expenses = snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      // Filter and sort in memory
      final filteredExpenses = expenses.where((expense) {
        return expense.date.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
               expense.date.isBefore(endOfMonth.add(const Duration(days: 1)));
      }).toList();
      filteredExpenses.sort((a, b) => b.date.compareTo(a.date));
      return filteredExpenses;
    });
  }

  // Get expenses by category
  Stream<List<Expense>> getExpensesByCategory(String category) {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    return _expensesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
      final expenses = snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      // Filter and sort in memory
      final filteredExpenses = expenses.where((expense) => expense.category == category).toList();
      filteredExpenses.sort((a, b) => b.date.compareTo(a.date));
      return filteredExpenses;
    });
  }


  // Get total expenses for current month
  Future<double> getTotalExpensesThisMonth() async {
    if (_currentUserId == null) return 0.0;

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    try {
      final snapshot = await _expensesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      double total = 0.0;
      for (var doc in snapshot.docs) {
        final expense = Expense.fromFirestore(doc);
        // Filter in memory
        if (expense.date.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
            expense.date.isBefore(endOfMonth.add(const Duration(days: 1)))) {
          total += expense.amount;
        }
      }
      return total;
    } catch (e) {
      print('Failed to get total expenses: $e');
      return 0.0;
    }
  }

  // Get total expenses overall
  Future<double> getTotalExpenses() async {
    if (_currentUserId == null) return 0.0;

    try {
      final snapshot = await _expensesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      double total = 0.0;
      for (var doc in snapshot.docs) {
        final expense = Expense.fromFirestore(doc);
        total += expense.amount;
      }
      return total;
    } catch (e) {
      print('Failed to get total expenses: $e');
      return 0.0;
    }
  }

  // Get expenses summary by category
  Future<Map<String, double>> getExpensesSummaryByCategory() async {
    if (_currentUserId == null) return {};

    try {
      final snapshot = await _expensesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      Map<String, double> categoryTotals = {};
      for (var doc in snapshot.docs) {
        final expense = Expense.fromFirestore(doc);
        categoryTotals[expense.category] = 
            (categoryTotals[expense.category] ?? 0.0) + expense.amount;
      }
      return categoryTotals;
    } catch (e) {
      print('Failed to get expenses by category: $e');
      return {};
    }
  }

  // Get expenses for specific period (for reports)
  Future<List<Expense>> getExpensesForPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (_currentUserId == null) return [];

    try {
      final snapshot = await _expensesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      final expenses = snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      
      return expenses.where((expense) {
        return expense.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
               expense.date.isBefore(endDate.add(const Duration(days: 1)));
      }).toList();
    } catch (e) {
      print('Failed to get expenses for period: $e');
      return [];
    }
  }
}
