import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/income.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';

class DashboardData {
  final double weeklyExpenseTotal;
  final double monthlyExpenseTotal;
  final double yearlyExpenseTotal;
  final double weeklyIncomeTotal;
  final double monthlyIncomeTotal;
  final double yearlyIncomeTotal;
  final Map<String, double> expenseCategoryTotals;
  final Map<String, double> incomeCategoryTotals;
  final List<DailyExpense> dailyExpenses;
  final List<DailyIncome> dailyIncomes;
  final List<WeeklyExpense> weeklyExpenses;
  final List<WeeklyIncome> weeklyIncomes;
  final List<MonthlyExpense> monthlyExpenses;
  final List<MonthlyIncome> monthlyIncomes;

  DashboardData({
    required this.weeklyExpenseTotal,
    required this.monthlyExpenseTotal,
    required this.yearlyExpenseTotal,
    required this.weeklyIncomeTotal,
    required this.monthlyIncomeTotal,
    required this.yearlyIncomeTotal,
    required this.expenseCategoryTotals,
    required this.incomeCategoryTotals,
    required this.dailyExpenses,
    required this.dailyIncomes,
    required this.weeklyExpenses,
    required this.weeklyIncomes,
    required this.monthlyExpenses,
    required this.monthlyIncomes,
  });

  // Backward compatibility getters
  double get weeklyTotal => weeklyExpenseTotal;
  double get monthlyTotal => monthlyExpenseTotal;
  double get yearlyTotal => yearlyExpenseTotal;
  Map<String, double> get categoryTotals => expenseCategoryTotals;

  // Net balance calculations
  double get weeklyNetBalance => weeklyIncomeTotal - weeklyExpenseTotal;
  double get monthlyNetBalance => monthlyIncomeTotal - monthlyExpenseTotal;
  double get yearlyNetBalance => yearlyIncomeTotal - yearlyExpenseTotal;
}

class DailyExpense {
  final DateTime date;
  final double amount;

  DailyExpense({required this.date, required this.amount});
}

class DailyIncome {
  final DateTime date;
  final double amount;

  DailyIncome({required this.date, required this.amount});
}

class WeeklyExpense {
  final int weekNumber;
  final double amount;
  final DateTime weekStart;

  WeeklyExpense({
    required this.weekNumber,
    required this.amount,
    required this.weekStart,
  });
}

class WeeklyIncome {
  final int weekNumber;
  final double amount;
  final DateTime weekStart;

  WeeklyIncome({
    required this.weekNumber,
    required this.amount,
    required this.weekStart,
  });
}

class MonthlyExpense {
  final int month;
  final int year;
  final double amount;

  MonthlyExpense({
    required this.month,
    required this.year,
    required this.amount,
  });
}

class MonthlyIncome {
  final int month;
  final int year;
  final double amount;

  MonthlyIncome({
    required this.month,
    required this.year,
    required this.amount,
  });
}

class DashboardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;
  CollectionReference get _expensesCollection => _firestore.collection('expenses');
  CollectionReference get _incomesCollection => _firestore.collection('incomes');

  // Get real-time dashboard data stream
  Stream<DashboardData> getDashboardDataStream() {
    if (_currentUserId == null) {
      return Stream.value(DashboardData(
        weeklyExpenseTotal: 0,
        monthlyExpenseTotal: 0,
        yearlyExpenseTotal: 0,
        weeklyIncomeTotal: 0,
        monthlyIncomeTotal: 0,
        yearlyIncomeTotal: 0,
        expenseCategoryTotals: {},
        incomeCategoryTotals: {},
        dailyExpenses: [],
        dailyIncomes: [],
        weeklyExpenses: [],
        weeklyIncomes: [],
        monthlyExpenses: [],
        monthlyIncomes: [],
      ));
    }

    // Combine expense and income streams
    return _expensesCollection
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .asyncMap((expenseSnapshot) async {
      final expenses = expenseSnapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      
      // Get income data
      final incomeSnapshot = await _incomesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();
      final incomes = incomeSnapshot.docs.map((doc) => Income.fromFirestore(doc)).toList();
      
      return _calculateDashboardData(expenses, incomes);
    });
  }

  DashboardData _calculateDashboardData(List<Expense> expenses, List<Income> incomes) {
    final now = DateTime.now();
    
    // Calculate date ranges
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfYear = DateTime(now.year, 1, 1);

    // Expense totals
    double weeklyExpenseTotal = 0;
    double monthlyExpenseTotal = 0;
    double yearlyExpenseTotal = 0;
    Map<String, double> expenseCategoryTotals = {};
    Map<String, double> dailyExpenseTotals = {};
    Map<int, double> weeklyExpenseTotals = {};
    Map<String, double> monthlyExpenseTotals = {};

    // Income totals
    double weeklyIncomeTotal = 0;
    double monthlyIncomeTotal = 0;
    double yearlyIncomeTotal = 0;
    Map<String, double> incomeCategoryTotals = {};
    Map<String, double> dailyIncomeTotals = {};
    Map<int, double> weeklyIncomeTotals = {};
    Map<String, double> monthlyIncomeTotals = {};

    // Process expenses
    for (final expense in expenses) {
      final expenseDate = expense.date;

      // Weekly total (current week)
      if (expenseDate.isAfter(startOfWeek.subtract(const Duration(days: 1)))) {
        weeklyExpenseTotal += expense.amount;
      }

      // Monthly total (current month)
      if (expenseDate.isAfter(startOfMonth.subtract(const Duration(days: 1)))) {
        monthlyExpenseTotal += expense.amount;
      }

      // Yearly total (current year)
      if (expenseDate.isAfter(startOfYear.subtract(const Duration(days: 1)))) {
        yearlyExpenseTotal += expense.amount;
      }

      // Category totals (all time)
      expenseCategoryTotals[expense.category] = 
          (expenseCategoryTotals[expense.category] ?? 0) + expense.amount;

      // Daily totals for last 30 days
      if (expenseDate.isAfter(now.subtract(const Duration(days: 30)))) {
        final dateKey = '${expenseDate.year}-${expenseDate.month}-${expenseDate.day}';
        dailyExpenseTotals[dateKey] = (dailyExpenseTotals[dateKey] ?? 0) + expense.amount;
      }

      // Weekly totals for last 12 weeks
      if (expenseDate.isAfter(now.subtract(const Duration(days: 84)))) {
        final weekNumber = _getWeekNumber(expenseDate);
        weeklyExpenseTotals[weekNumber] = (weeklyExpenseTotals[weekNumber] ?? 0) + expense.amount;
      }

      // Monthly totals for last 12 months
      if (expenseDate.isAfter(now.subtract(const Duration(days: 365)))) {
        final monthKey = '${expenseDate.year}-${expenseDate.month}';
        monthlyExpenseTotals[monthKey] = (monthlyExpenseTotals[monthKey] ?? 0) + expense.amount;
      }
    }

    // Process incomes
    for (final income in incomes) {
      final incomeDate = income.date;

      // Weekly total (current week)
      if (incomeDate.isAfter(startOfWeek.subtract(const Duration(days: 1)))) {
        weeklyIncomeTotal += income.amount;
      }

      // Monthly total (current month)
      if (incomeDate.isAfter(startOfMonth.subtract(const Duration(days: 1)))) {
        monthlyIncomeTotal += income.amount;
      }

      // Yearly total (current year)
      if (incomeDate.isAfter(startOfYear.subtract(const Duration(days: 1)))) {
        yearlyIncomeTotal += income.amount;
      }

      // Category totals (all time)
      incomeCategoryTotals[income.category] = 
          (incomeCategoryTotals[income.category] ?? 0) + income.amount;

      // Daily totals for last 30 days
      if (incomeDate.isAfter(now.subtract(const Duration(days: 30)))) {
        final dateKey = '${incomeDate.year}-${incomeDate.month}-${incomeDate.day}';
        dailyIncomeTotals[dateKey] = (dailyIncomeTotals[dateKey] ?? 0) + income.amount;
      }

      // Weekly totals for last 12 weeks
      if (incomeDate.isAfter(now.subtract(const Duration(days: 84)))) {
        final weekNumber = _getWeekNumber(incomeDate);
        weeklyIncomeTotals[weekNumber] = (weeklyIncomeTotals[weekNumber] ?? 0) + income.amount;
      }

      // Monthly totals for last 12 months
      if (incomeDate.isAfter(now.subtract(const Duration(days: 365)))) {
        final monthKey = '${incomeDate.year}-${incomeDate.month}';
        monthlyIncomeTotals[monthKey] = (monthlyIncomeTotals[monthKey] ?? 0) + income.amount;
      }
    }

    // Convert to lists for charts
    final dailyExpenses = _generateDailyExpenses(dailyExpenseTotals, now);
    final dailyIncomes = _generateDailyIncomes(dailyIncomeTotals, now);
    final weeklyExpenses = _generateWeeklyExpenses(weeklyExpenseTotals, now);
    final weeklyIncomes = _generateWeeklyIncomes(weeklyIncomeTotals, now);
    final monthlyExpensesList = _generateMonthlyExpenses(monthlyExpenseTotals, now);
    final monthlyIncomesList = _generateMonthlyIncomes(monthlyIncomeTotals, now);

    return DashboardData(
      weeklyExpenseTotal: weeklyExpenseTotal,
      monthlyExpenseTotal: monthlyExpenseTotal,
      yearlyExpenseTotal: yearlyExpenseTotal,
      weeklyIncomeTotal: weeklyIncomeTotal,
      monthlyIncomeTotal: monthlyIncomeTotal,
      yearlyIncomeTotal: yearlyIncomeTotal,
      expenseCategoryTotals: expenseCategoryTotals,
      incomeCategoryTotals: incomeCategoryTotals,
      dailyExpenses: dailyExpenses,
      dailyIncomes: dailyIncomes,
      weeklyExpenses: weeklyExpenses,
      weeklyIncomes: weeklyIncomes,
      monthlyExpenses: monthlyExpensesList,
      monthlyIncomes: monthlyIncomesList,
    );
  }

  List<DailyExpense> _generateDailyExpenses(Map<String, double> dailyTotals, DateTime now) {
    final List<DailyExpense> dailyExpenses = [];
    
    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = '${date.year}-${date.month}-${date.day}';
      final amount = dailyTotals[dateKey] ?? 0;
      
      dailyExpenses.add(DailyExpense(date: date, amount: amount));
    }
    
    return dailyExpenses;
  }

  List<WeeklyExpense> _generateWeeklyExpenses(Map<int, double> weeklyTotals, DateTime now) {
    final List<WeeklyExpense> weeklyExpenses = [];
    
    for (int i = 11; i >= 0; i--) {
      final weekStart = now.subtract(Duration(days: (i * 7) + now.weekday - 1));
      final weekNumber = _getWeekNumber(weekStart);
      final amount = weeklyTotals[weekNumber] ?? 0;
      
      weeklyExpenses.add(WeeklyExpense(
        weekNumber: weekNumber,
        amount: amount,
        weekStart: weekStart,
      ));
    }
    
    return weeklyExpenses;
  }

  List<MonthlyExpense> _generateMonthlyExpenses(Map<String, double> monthlyTotals, DateTime now) {
    final List<MonthlyExpense> monthlyExpenses = [];
    
    for (int i = 11; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final monthKey = '${date.year}-${date.month}';
      final amount = monthlyTotals[monthKey] ?? 0;
      
      monthlyExpenses.add(MonthlyExpense(
        month: date.month,
        year: date.year,
        amount: amount,
      ));
    }
    
    return monthlyExpenses;
  }

  List<DailyIncome> _generateDailyIncomes(Map<String, double> dailyTotals, DateTime now) {
    final List<DailyIncome> dailyIncomes = [];
    
    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = '${date.year}-${date.month}-${date.day}';
      final amount = dailyTotals[dateKey] ?? 0;
      
      dailyIncomes.add(DailyIncome(date: date, amount: amount));
    }
    
    return dailyIncomes;
  }

  List<WeeklyIncome> _generateWeeklyIncomes(Map<int, double> weeklyTotals, DateTime now) {
    final List<WeeklyIncome> weeklyIncomes = [];
    
    for (int i = 11; i >= 0; i--) {
      final weekStart = now.subtract(Duration(days: (i * 7) + now.weekday - 1));
      final weekNumber = _getWeekNumber(weekStart);
      final amount = weeklyTotals[weekNumber] ?? 0;
      
      weeklyIncomes.add(WeeklyIncome(
        weekNumber: weekNumber,
        amount: amount,
        weekStart: weekStart,
      ));
    }
    
    return weeklyIncomes;
  }

  List<MonthlyIncome> _generateMonthlyIncomes(Map<String, double> monthlyTotals, DateTime now) {
    final List<MonthlyIncome> monthlyIncomes = [];
    
    for (int i = 11; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final monthKey = '${date.year}-${date.month}';
      final amount = monthlyTotals[monthKey] ?? 0;
      
      monthlyIncomes.add(MonthlyIncome(
        month: date.month,
        year: date.year,
        amount: amount,
      ));
    }
    
    return monthlyIncomes;
  }

  int _getWeekNumber(DateTime date) {
    final startOfYear = DateTime(date.year, 1, 1);
    final daysDifference = date.difference(startOfYear).inDays;
    return (daysDifference / 7).floor() + 1;
  }

  // Get expenses for specific period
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

  // Get top spending categories
  Future<Map<String, double>> getTopCategories({int limit = 5}) async {
    if (_currentUserId == null) return {};

    try {
      final snapshot = await _expensesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      final expenses = snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      Map<String, double> categoryTotals = {};

      for (final expense in expenses) {
        categoryTotals[expense.category] = 
            (categoryTotals[expense.category] ?? 0) + expense.amount;
      }

      // Sort by amount and take top categories
      final sortedCategories = categoryTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final topCategories = <String, double>{};
      for (int i = 0; i < limit && i < sortedCategories.length; i++) {
        topCategories[sortedCategories[i].key] = sortedCategories[i].value;
      }

      return topCategories;
    } catch (e) {
      print('Failed to get top categories: $e');
      return {};
    }
  }

  // Multi-Currency Dashboard Data
  Stream<MultiCurrencyData> getMultiCurrencyDataStream() {
    if (_currentUserId == null) {
      // Return empty data if user is not authenticated
      return Stream.value(MultiCurrencyData(
        currencySummaries: {},
        currencies: [],
      ));
    }

    try {
      // Combine expense and income streams filtered by current user
      return Rx.combineLatest2(
        _expensesCollection
            .where('userId', isEqualTo: _currentUserId)
            .snapshots(),
        _incomesCollection
            .where('userId', isEqualTo: _currentUserId)
            .snapshots(),
        (QuerySnapshot expenseSnapshot, QuerySnapshot incomeSnapshot) {
          try {
            final expenses = expenseSnapshot.docs
                .map((doc) => Expense.fromFirestore(doc))
                .toList();
            final incomes = incomeSnapshot.docs
                .map((doc) => Income.fromFirestore(doc))
                .toList();
            
            return _calculateMultiCurrencyData(expenses, incomes);
          } catch (e) {
            print('Error processing Firestore documents: $e');
            // Return empty data if there's an error processing documents
            return MultiCurrencyData(
              currencySummaries: {},
              currencies: [],
            );
          }
        },
      );
    } catch (e) {
      print('Error setting up multi-currency data stream: $e');
      // Return empty data stream if there's an error setting up the stream
      return Stream.value(MultiCurrencyData(
        currencySummaries: {},
        currencies: [],
      ));
    }
  }

  MultiCurrencyData _calculateMultiCurrencyData(List<Expense> expenses, List<Income> incomes) {
    print('Calculating multi-currency data for ${expenses.length} expenses and ${incomes.length} incomes');
    
    // Group transactions by currency
    final Map<String, List<Expense>> expensesByCurrency = {};
    final Map<String, List<Income>> incomesByCurrency = {};
    
    // Group expenses by currency
    for (final expense in expenses) {
      final currency = expense.currency;
      print('Expense: ${expense.category}, Amount: ${expense.amount}, Currency: $currency, Date: ${expense.date}');
      expensesByCurrency.putIfAbsent(currency, () => []).add(expense);
    }
    
    // Group incomes by currency
    for (final income in incomes) {
      final currency = income.currency;
      print('Income: ${income.category}, Amount: ${income.amount}, Currency: $currency, Date: ${income.date}');
      incomesByCurrency.putIfAbsent(currency, () => []).add(income);
    }
    
    // Get all unique currencies
    final Set<String> allCurrencies = {...expensesByCurrency.keys, ...incomesByCurrency.keys};
    print('Found currencies: $allCurrencies');
    
    final Map<String, CurrencySummary> currencySummaries = {};
    
    for (final currencyCode in allCurrencies) {
      final currencyExpenses = expensesByCurrency[currencyCode] ?? [];
      final currencyIncomes = incomesByCurrency[currencyCode] ?? [];
      
      currencySummaries[currencyCode] = _calculateCurrencySummary(
        currencyCode,
        currencyExpenses,
        currencyIncomes,
      );
    }
    
    return MultiCurrencyData(
      currencySummaries: currencySummaries,
      currencies: allCurrencies.toList()..sort(),
    );
  }

  CurrencySummary _calculateCurrencySummary(
    String currencyCode,
    List<Expense> expenses,
    List<Income> incomes,
  ) {
    // Calculate totals
    double totalIncome = 0;
    double totalExpenses = 0;
    
    for (final income in incomes) {
      totalIncome += income.amount;
    }
    
    for (final expense in expenses) {
      totalExpenses += expense.amount;
    }
    
    // Calculate category totals
    final Map<String, double> incomeCategoryTotals = {};
    final Map<String, double> expenseCategoryTotals = {};
    
    for (final income in incomes) {
      incomeCategoryTotals[income.category] = 
          (incomeCategoryTotals[income.category] ?? 0) + income.amount;
    }
    
    for (final expense in expenses) {
      expenseCategoryTotals[expense.category] = 
          (expenseCategoryTotals[expense.category] ?? 0) + expense.amount;
    }
    
    // Generate time series data
    final dailyTransactions = _generateDailyTransactions(expenses, incomes);
    final weeklyTransactions = _generateWeeklyTransactions(expenses, incomes);
    final monthlyTransactions = _generateMonthlyTransactions(expenses, incomes);
    
    return CurrencySummary(
      currencyCode: currencyCode,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netBalance: totalIncome - totalExpenses,
      incomeCategoryTotals: incomeCategoryTotals,
      expenseCategoryTotals: expenseCategoryTotals,
      dailyTransactions: dailyTransactions,
      weeklyTransactions: weeklyTransactions,
      monthlyTransactions: monthlyTransactions,
    );
  }

  List<DailyTransaction> _generateDailyTransactions(List<Expense> expenses, List<Income> incomes) {
    final Map<DateTime, DailyTransaction> dailyMap = {};
    
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    
    // Initialize all days with zero amounts
    for (int i = 0; i < 30; i++) {
      final date = thirtyDaysAgo.add(Duration(days: i));
      final dateOnly = DateTime(date.year, date.month, date.day);
      dailyMap[dateOnly] = DailyTransaction(
        date: dateOnly,
        incomeAmount: 0,
        expenseAmount: 0,
      );
    }
    
    // Add income transactions
    for (final income in incomes) {
      final dateOnly = DateTime(income.date.year, income.date.month, income.date.day);
      if (dailyMap.containsKey(dateOnly)) {
        final existing = dailyMap[dateOnly]!;
        dailyMap[dateOnly] = DailyTransaction(
          date: dateOnly,
          incomeAmount: existing.incomeAmount + income.amount,
          expenseAmount: existing.expenseAmount,
        );
      }
    }
    
    // Add expense transactions
    for (final expense in expenses) {
      final dateOnly = DateTime(expense.date.year, expense.date.month, expense.date.day);
      if (dailyMap.containsKey(dateOnly)) {
        final existing = dailyMap[dateOnly]!;
        dailyMap[dateOnly] = DailyTransaction(
          date: dateOnly,
          incomeAmount: existing.incomeAmount,
          expenseAmount: existing.expenseAmount + expense.amount,
        );
      }
    }
    
    return dailyMap.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  List<WeeklyTransaction> _generateWeeklyTransactions(List<Expense> expenses, List<Income> incomes) {
    final Map<DateTime, WeeklyTransaction> weeklyMap = {};
    
    final now = DateTime.now();
    
    // Initialize last 12 weeks
    for (int i = 0; i < 12; i++) {
      final weekStart = now.subtract(Duration(days: 7 * i));
      final weekStartDate = DateTime(weekStart.year, weekStart.month, weekStart.day);
      weeklyMap[weekStartDate] = WeeklyTransaction(
        weekStart: weekStartDate,
        incomeAmount: 0,
        expenseAmount: 0,
      );
    }
    
    // Add income transactions
    for (final income in incomes) {
      final weekStart = _getWeekStart(income.date);
      if (weeklyMap.containsKey(weekStart)) {
        final existing = weeklyMap[weekStart]!;
        weeklyMap[weekStart] = WeeklyTransaction(
          weekStart: weekStart,
          incomeAmount: existing.incomeAmount + income.amount,
          expenseAmount: existing.expenseAmount,
        );
      }
    }
    
    // Add expense transactions
    for (final expense in expenses) {
      final weekStart = _getWeekStart(expense.date);
      if (weeklyMap.containsKey(weekStart)) {
        final existing = weeklyMap[weekStart]!;
        weeklyMap[weekStart] = WeeklyTransaction(
          weekStart: weekStart,
          incomeAmount: existing.incomeAmount,
          expenseAmount: existing.expenseAmount + expense.amount,
        );
      }
    }
    
    return weeklyMap.values.toList()..sort((a, b) => a.weekStart.compareTo(b.weekStart));
  }

  List<MonthlyTransaction> _generateMonthlyTransactions(List<Expense> expenses, List<Income> incomes) {
    final Map<DateTime, MonthlyTransaction> monthlyMap = {};
    
    final now = DateTime.now();
    
    // Initialize last 12 months
    for (int i = 0; i < 12; i++) {
      final monthStart = DateTime(now.year, now.month - i, 1);
      monthlyMap[monthStart] = MonthlyTransaction(
        monthStart: monthStart,
        incomeAmount: 0,
        expenseAmount: 0,
      );
    }
    
    // Add income transactions
    for (final income in incomes) {
      final monthStart = DateTime(income.date.year, income.date.month, 1);
      if (monthlyMap.containsKey(monthStart)) {
        final existing = monthlyMap[monthStart]!;
        monthlyMap[monthStart] = MonthlyTransaction(
          monthStart: monthStart,
          incomeAmount: existing.incomeAmount + income.amount,
          expenseAmount: existing.expenseAmount,
        );
      }
    }
    
    // Add expense transactions
    for (final expense in expenses) {
      final monthStart = DateTime(expense.date.year, expense.date.month, 1);
      if (monthlyMap.containsKey(monthStart)) {
        final existing = monthlyMap[monthStart]!;
        monthlyMap[monthStart] = MonthlyTransaction(
          monthStart: monthStart,
          incomeAmount: existing.incomeAmount,
          expenseAmount: existing.expenseAmount + expense.amount,
        );
      }
    }
    
    return monthlyMap.values.toList()..sort((a, b) => a.monthStart.compareTo(b.monthStart));
  }

  DateTime _getWeekStart(DateTime date) {
    final weekDay = date.weekday;
    return date.subtract(Duration(days: weekDay - 1));
  }

  // Get recent transactions for a specific currency
  Future<List<Map<String, dynamic>>> getRecentTransactions({
    required String currencyCode,
    int limit = 5,
  }) async {
    if (_currentUserId == null) {
      print('No current user ID for recent transactions');
      return [];
    }

    print('Getting recent transactions for currency: $currencyCode, user: $_currentUserId');

    try {
      // Get all expenses for the user (without orderBy to avoid composite index requirement)
      final expenseSnapshot = await _expensesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      print('Found ${expenseSnapshot.docs.length} expense documents');

      // Get all incomes for the user (without orderBy to avoid composite index requirement)
      final incomeSnapshot = await _incomesCollection
          .where('userId', isEqualTo: _currentUserId)
          .get();

      print('Found ${incomeSnapshot.docs.length} income documents');

      final List<Map<String, dynamic>> recentTransactions = [];

      // Add expense transactions (filter by currency in memory)
      for (final doc in expenseSnapshot.docs) {
        final expense = Expense.fromFirestore(doc);
        print('Expense: ${expense.category}, amount: ${expense.amount}, currency: ${expense.currency}, date: ${expense.date}');
        if (expense.currency == currencyCode) {
          recentTransactions.add({
            'type': 'expense',
            'category': expense.category,
            'amount': expense.amount,
            'date': expense.date,
            'description': expense.description,
          });
          print('Added expense transaction for $currencyCode');
        }
      }

      // Add income transactions (filter by currency in memory)
      for (final doc in incomeSnapshot.docs) {
        final income = Income.fromFirestore(doc);
        print('Income: ${income.category}, amount: ${income.amount}, currency: ${income.currency}, date: ${income.date}');
        if (income.currency == currencyCode) {
          recentTransactions.add({
            'type': 'income',
            'category': income.category,
            'amount': income.amount,
            'date': income.date,
            'description': income.description,
          });
          print('Added income transaction for $currencyCode');
        }
      }

      print('Total transactions found for $currencyCode: ${recentTransactions.length}');

      // Sort by date (most recent first) and limit results
      // Since we can't use orderBy in Firestore without composite index, we sort in memory
      recentTransactions.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      
      final result = recentTransactions.take(limit).toList();
      print('Returning ${result.length} recent transactions');
      
      return result;
    } catch (e) {
      print('Failed to get recent transactions: $e');
      return [];
    }
  }
}
