import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/income.dart';

class CurrencySummary {
  final String currencyCode;
  final double totalIncome;
  final double totalExpenses;
  final double netBalance;
  final Map<String, double> incomeCategoryTotals;
  final Map<String, double> expenseCategoryTotals;
  final List<DailyTransaction> dailyTransactions;
  final List<WeeklyTransaction> weeklyTransactions;
  final List<MonthlyTransaction> monthlyTransactions;

  CurrencySummary({
    required this.currencyCode,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netBalance,
    required this.incomeCategoryTotals,
    required this.expenseCategoryTotals,
    required this.dailyTransactions,
    required this.weeklyTransactions,
    required this.monthlyTransactions,
  });
}

class MultiCurrencyData {
  final Map<String, CurrencySummary> currencySummaries;
  final List<String> currencies;

  MultiCurrencyData({
    required this.currencySummaries,
    required this.currencies,
  });

  // Get summary for a specific currency
  CurrencySummary? getCurrencySummary(String currencyCode) {
    return currencySummaries[currencyCode];
  }

  // Get all currencies sorted by net balance (highest first)
  List<String> getCurrenciesSortedByBalance() {
    final sortedCurrencies = List<String>.from(currencies);
    sortedCurrencies.sort((a, b) {
      final balanceA = currencySummaries[a]?.netBalance ?? 0;
      final balanceB = currencySummaries[b]?.netBalance ?? 0;
      return balanceB.compareTo(balanceA);
    });
    return sortedCurrencies;
  }

  // Get total number of currencies
  int get currencyCount => currencies.length;

  // Check if user has multiple currencies
  bool get isMultiCurrency => currencyCount > 1;
}

class DailyTransaction {
  final DateTime date;
  final double incomeAmount;
  final double expenseAmount;

  DailyTransaction({
    required this.date,
    required this.incomeAmount,
    required this.expenseAmount,
  });

  double get netAmount => incomeAmount - expenseAmount;
}

class WeeklyTransaction {
  final DateTime weekStart;
  final double incomeAmount;
  final double expenseAmount;

  WeeklyTransaction({
    required this.weekStart,
    required this.incomeAmount,
    required this.expenseAmount,
  });

  double get netAmount => incomeAmount - expenseAmount;
}

class MonthlyTransaction {
  final DateTime monthStart;
  final double incomeAmount;
  final double expenseAmount;

  MonthlyTransaction({
    required this.monthStart,
    required this.incomeAmount,
    required this.expenseAmount,
  });

  double get netAmount => incomeAmount - expenseAmount;
}
