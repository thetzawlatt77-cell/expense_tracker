import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/expense_service.dart';
import 'package:expense_tracker/services/ai_advisor_service.dart';
import 'package:expense_tracker/services/user_profile_service.dart';
import 'package:expense_tracker/services/dashboard_service.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';

class CategoryAnalysis {
  final String category;
  final double currentMonthAmount;
  final double previousMonthAmount;
  final double percentageChange;
  final String changeType; // 'increase', 'decrease', 'new', 'unchanged'
  final String suggestion;
  final String emoji;
  final int priority; // 1 = high, 2 = medium, 3 = low

  CategoryAnalysis({
    required this.category,
    required this.currentMonthAmount,
    required this.previousMonthAmount,
    required this.percentageChange,
    required this.changeType,
    required this.suggestion,
    required this.emoji,
    required this.priority,
  });
}

class MonthlyInsights {
  final DateTime currentMonth;
  final DateTime previousMonth;
  final double currentMonthTotal;
  final double previousMonthTotal;
  final double totalPercentageChange;
  final List<CategoryAnalysis> categoryAnalyses;
  final String overallInsight;
  final String monthlyTrend;
  final String aiGeneratedAdvice;
  final bool isAIConfigured;

  MonthlyInsights({
    required this.currentMonth,
    required this.previousMonth,
    required this.currentMonthTotal,
    required this.previousMonthTotal,
    required this.totalPercentageChange,
    required this.categoryAnalyses,
    required this.overallInsight,
    required this.monthlyTrend,
    required this.aiGeneratedAdvice,
    required this.isAIConfigured,
  });
}

class CurrencyInsights {
  final String currencyCode;
  final String currentMonth;
  final String previousMonth;
  final double currentMonthTotal;
  final double previousMonthTotal;
  final double totalPercentageChange;
  final List<CategoryAnalysis> categoryAnalyses;
  final String overallInsight;
  final String monthlyTrend;
  final String aiGeneratedAdvice;
  final bool isAIConfigured;

  CurrencyInsights({
    required this.currencyCode,
    required this.currentMonth,
    required this.previousMonth,
    required this.currentMonthTotal,
    required this.previousMonthTotal,
    required this.totalPercentageChange,
    required this.categoryAnalyses,
    required this.overallInsight,
    required this.monthlyTrend,
    required this.aiGeneratedAdvice,
    required this.isAIConfigured,
  });
}

class MultiCurrencyInsights {
  final Map<String, CurrencyInsights> currencyInsights;
  final List<String> currencies;
  final bool isAIConfigured;

  MultiCurrencyInsights({
    required this.currencyInsights,
    required this.currencies,
    required this.isAIConfigured,
  });

  CurrencyInsights? getCurrencyInsights(String currencyCode) {
    return currencyInsights[currencyCode];
  }

  List<String> getCurrenciesSortedByBalance() {
    final sortedCurrencies = List<String>.from(currencies);
    sortedCurrencies.sort((a, b) {
      final balanceA = currencyInsights[a]?.currentMonthTotal ?? 0;
      final balanceB = currencyInsights[b]?.currentMonthTotal ?? 0;
      return balanceB.compareTo(balanceA);
    });
    return sortedCurrencies;
  }
}

class AIAnalysisService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ExpenseService _expenseService = ExpenseService();
  final AIAdvisorService _aiAdvisorService = AIAdvisorService();
  final UserProfileService _userProfileService = UserProfileService();

  String? get _currentUserId => _auth.currentUser?.uid;

  // Generate AI insights for monthly spending
  Future<MonthlyInsights> generateMonthlyInsights() async {
    if (_currentUserId == null) {
      return _getEmptyInsights();
    }

    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final previousMonth = DateTime(now.year, now.month - 1, 1);
    final previousMonthEnd = DateTime(now.year, now.month, 0);

    // Get expenses for current and previous month
    final currentMonthExpenses = await _expenseService.getExpensesForPeriod(
      startDate: currentMonth,
      endDate: now,
    );

    final previousMonthExpenses = await _expenseService.getExpensesForPeriod(
      startDate: previousMonth,
      endDate: previousMonthEnd,
    );

    // Calculate category totals
    final currentMonthCategories = _calculateCategoryTotals(currentMonthExpenses);
    final previousMonthCategories = _calculateCategoryTotals(previousMonthExpenses);

    // Calculate total amounts
    final currentMonthTotal = currentMonthCategories.values.fold(0.0, (sum, amount) => sum + amount);
    final previousMonthTotal = previousMonthCategories.values.fold(0.0, (sum, amount) => sum + amount);

    // Calculate overall percentage change
    final totalPercentageChange = previousMonthTotal > 0 
        ? ((currentMonthTotal - previousMonthTotal) / previousMonthTotal) * 100
        : 0.0;

    // Generate category analyses
    final categoryAnalyses = _generateCategoryAnalyses(
      currentMonthCategories,
      previousMonthCategories,
    );

    // Generate overall insights
    final overallInsight = _generateOverallInsight(
      currentMonthTotal,
      previousMonthTotal,
      totalPercentageChange,
      categoryAnalyses,
    );

    final monthlyTrend = _generateMonthlyTrend(totalPercentageChange);

    // Generate smart analysis advice (rule-based)
    String aiGeneratedAdvice;
    bool isAIConfigured = true; // Always show as configured since we use rule-based analysis
    
    try {
      // Get user's display name for personalization
      final userName = await _userProfileService.getDisplayName();
      
      aiGeneratedAdvice = await _aiAdvisorService.generateFinancialAdvice(
        currentMonthCategories: currentMonthCategories,
        previousMonthCategories: previousMonthCategories,
        totalCurrentMonth: currentMonthTotal,
        totalPreviousMonth: previousMonthTotal,
        userName: userName,
      );
    } catch (e) {
      print('Smart analysis generation failed: $e');
      aiGeneratedAdvice = 'Smart analysis temporarily unavailable. Please check your internet connection and try again.';
      isAIConfigured = false;
    }

    return MonthlyInsights(
      currentMonth: currentMonth,
      previousMonth: previousMonth,
      currentMonthTotal: currentMonthTotal,
      previousMonthTotal: previousMonthTotal,
      totalPercentageChange: totalPercentageChange,
      categoryAnalyses: categoryAnalyses,
      overallInsight: overallInsight,
      monthlyTrend: monthlyTrend,
      aiGeneratedAdvice: aiGeneratedAdvice,
      isAIConfigured: isAIConfigured,
    );
  }

  Map<String, double> _calculateCategoryTotals(List<Expense> expenses) {
    final Map<String, double> categoryTotals = {};
    for (final expense in expenses) {
      categoryTotals[expense.category] = 
          (categoryTotals[expense.category] ?? 0) + expense.amount;
    }
    return categoryTotals;
  }

  List<CategoryAnalysis> _generateCategoryAnalyses(
    Map<String, double> currentMonth,
    Map<String, double> previousMonth,
  ) {
    final List<CategoryAnalysis> analyses = [];
    final allCategories = {...currentMonth.keys, ...previousMonth.keys};

    for (final category in allCategories) {
      final currentAmount = currentMonth[category] ?? 0.0;
      final previousAmount = previousMonth[category] ?? 0.0;

      String changeType;
      double percentageChange = 0.0;
      String suggestion;
      String emoji;
      int priority;

      if (previousAmount == 0 && currentAmount > 0) {
        // New category this month
        changeType = 'new';
        percentageChange = 100.0;
        suggestion = 'New spending category detected. Monitor this category to ensure it aligns with your budget goals.';
        emoji = '🆕';
        priority = 2;
      } else if (currentAmount == 0 && previousAmount > 0) {
        // Category disappeared this month
        changeType = 'eliminated';
        percentageChange = -100.0;
        suggestion = 'Great job eliminating spending in this category! This shows excellent financial discipline.';
        emoji = '🎉';
        priority = 3;
      } else if (previousAmount > 0) {
        // Calculate percentage change
        percentageChange = ((currentAmount - previousAmount) / previousAmount) * 100;
        
        if (percentageChange > 20) {
          changeType = 'increase';
          suggestion = _generateIncreaseAdvice(category, percentageChange);
          emoji = '⚠️';
          priority = 1;
        } else if (percentageChange < -10) {
          changeType = 'decrease';
          suggestion = _generateDecreaseAdvice(category, percentageChange.abs());
          emoji = '👍';
          priority = 3;
        } else {
          changeType = 'stable';
          suggestion = 'Spending in this category is relatively stable. Keep monitoring to maintain consistency.';
          emoji = '📊';
          priority = 2;
        }
      } else {
        continue; // Skip if both amounts are 0
      }

      analyses.add(CategoryAnalysis(
        category: category,
        currentMonthAmount: currentAmount,
        previousMonthAmount: previousAmount,
        percentageChange: percentageChange,
        changeType: changeType,
        suggestion: suggestion,
        emoji: emoji,
        priority: priority,
      ));
    }

    // Sort by priority (high to low) then by absolute percentage change
    analyses.sort((a, b) {
      if (a.priority != b.priority) {
        return a.priority.compareTo(b.priority);
      }
      return b.percentageChange.abs().compareTo(a.percentageChange.abs());
    });

    return analyses;
  }

  String _generateIncreaseAdvice(String category, double percentageChange) {
    final increase = percentageChange.toStringAsFixed(1);
    
    switch (category.toLowerCase()) {
      case 'food & dining':
        return 'Your dining expenses increased by $increase%. Consider meal planning, cooking at home more often, or setting a weekly dining budget to control costs.';
      case 'transportation':
        return 'Transportation costs rose by $increase%. Look into carpooling, public transit options, or combining errands to reduce fuel and travel expenses.';
      case 'shopping':
        return 'Shopping expenses jumped by $increase%. Try the 24-hour rule before purchases, create shopping lists, and compare prices before buying.';
      case 'entertainment':
        return 'Entertainment spending increased by $increase%. Consider free activities, streaming instead of cinema, or setting a monthly entertainment budget.';
      case 'bills & utilities':
        return 'Utility costs rose by $increase%. Check for energy-saving opportunities, review service plans, or consider switching providers for better rates.';
      case 'healthcare':
        return 'Healthcare expenses increased by $increase%. While health is priority, review if all expenses were necessary and consider generic alternatives when possible.';
      default:
        return 'Spending in $category increased by $increase%. Review recent purchases in this category and consider setting a monthly limit to control future expenses.';
    }
  }

  String _generateDecreaseAdvice(String category, double percentageDecrease) {
    final decrease = percentageDecrease.toStringAsFixed(1);
    
    return 'Excellent work! You reduced spending in $category by $decrease%. This shows great financial discipline. Keep up the good habits that led to this improvement.';
  }

  String _generateOverallInsight(
    double currentTotal,
    double previousTotal,
    double totalChange,
    List<CategoryAnalysis> analyses,
  ) {
    final highPriorityIssues = analyses.where((a) => a.priority == 1).length;
    final positiveChanges = analyses.where((a) => a.changeType == 'decrease').length;
    
    if (totalChange > 15) {
      return 'Your overall spending increased by ${totalChange.toStringAsFixed(1)}% this month. Focus on the $highPriorityIssues categories that increased significantly. Small changes in these areas can have a big impact on your budget.';
    } else if (totalChange < -10) {
      return 'Great news! Your overall spending decreased by ${totalChange.abs().toStringAsFixed(1)}% this month. You made positive changes in $positiveChanges categories. Keep up the excellent financial management!';
    } else {
      return 'Your spending is relatively stable with a ${totalChange.toStringAsFixed(1)}% change from last month. This consistency shows good budget control. Continue monitoring categories with significant changes.';
    }
  }

  String _generateMonthlyTrend(double totalChange) {
    if (totalChange > 20) {
      return 'High Increase';
    } else if (totalChange > 5) {
      return 'Moderate Increase';
    } else if (totalChange > -5) {
      return 'Stable';
    } else if (totalChange > -15) {
      return 'Moderate Decrease';
    } else {
      return 'Significant Decrease';
    }
  }

  MonthlyInsights _getEmptyInsights() {
    final now = DateTime.now();
    return MonthlyInsights(
      currentMonth: DateTime(now.year, now.month, 1),
      previousMonth: DateTime(now.year, now.month - 1, 1),
      currentMonthTotal: 0,
      previousMonthTotal: 0,
      totalPercentageChange: 0,
      categoryAnalyses: [],
      overallInsight: 'No expense data available for analysis.',
      monthlyTrend: 'No Data',
      aiGeneratedAdvice: 'Start tracking your expenses to get personalized AI financial advice!',
      isAIConfigured: AIAdvisorService.isConfigured(),
    );
  }

  // Generate multi-currency AI insights
  Future<MultiCurrencyInsights> generateMultiCurrencyInsights() async {
    if (_currentUserId == null) {
      print('No current user ID found');
      return MultiCurrencyInsights(
        currencyInsights: {},
        currencies: [],
        isAIConfigured: AIAdvisorService.isConfigured(),
      );
    }

    try {
      print('Generating multi-currency insights for user: $_currentUserId');
      
      // Get multi-currency data
      final dashboardService = DashboardService();
      final multiCurrencyData = await dashboardService.getMultiCurrencyDataStream().first;

      print('Multi-currency data currencies: ${multiCurrencyData.currencies}');

      if (multiCurrencyData.currencies.isEmpty) {
        print('No currencies found in multi-currency data');
        return MultiCurrencyInsights(
          currencyInsights: {},
          currencies: [],
          isAIConfigured: AIAdvisorService.isConfigured(),
        );
      }

      final Map<String, CurrencyInsights> currencyInsights = {};

      // Generate insights for each currency
      for (final currencyCode in multiCurrencyData.currencies) {
        print('Processing currency: $currencyCode');
        
        final currencySummary = multiCurrencyData.getCurrencySummary(currencyCode)!;
        print('Currency summary for $currencyCode: Total expenses: ${currencySummary.totalExpenses}, Total income: ${currencySummary.totalIncome}');
        
        // Get current and previous month data for this currency
        final now = DateTime.now();
        final currentMonthStart = DateTime(now.year, now.month, 1);
        final previousMonthStart = DateTime(now.year, now.month - 1, 1);
        final previousMonthEnd = DateTime(now.year, now.month, 0);

        print('Current month range: $currentMonthStart to $now');
        print('Previous month range: $previousMonthStart to $previousMonthEnd');

        // Filter transactions by currency and date
        final currentMonthExpenses = await _getExpensesForPeriod(
          currentMonthStart,
          now,
          currencyCode,
        );
        
        final previousMonthExpenses = await _getExpensesForPeriod(
          previousMonthStart,
          previousMonthEnd,
          currencyCode,
        );

        // Calculate totals
        final currentMonthTotal = currentMonthExpenses.fold(0.0, (sum, expense) => sum + expense.amount);
        final previousMonthTotal = previousMonthExpenses.fold(0.0, (sum, expense) => sum + expense.amount);

        print('Current month total for $currencyCode: $currentMonthTotal (${currentMonthExpenses.length} expenses)');
        print('Previous month total for $currencyCode: $previousMonthTotal (${previousMonthExpenses.length} expenses)');

        // Calculate percentage change
        final totalPercentageChange = previousMonthTotal > 0
            ? ((currentMonthTotal - previousMonthTotal) / previousMonthTotal) * 100
            : 0;

        // Generate category analyses
        final currentMonthCategories = _calculateCategoryTotals(currentMonthExpenses);
        final previousMonthCategories = _calculateCategoryTotals(previousMonthExpenses);
        final categoryAnalyses = _generateCategoryAnalyses(currentMonthCategories, previousMonthCategories);

        // Generate rule-based insights
        final overallInsight = _generateOverallInsight(currentMonthTotal, previousMonthTotal, totalPercentageChange.toDouble(), categoryAnalyses);
        final monthlyTrend = _generateMonthlyTrend(totalPercentageChange.toDouble());

        // Generate smart analysis advice for this currency (rule-based)
        String aiGeneratedAdvice;
        bool isAIConfigured = true; // Always show as configured since we use rule-based analysis
        
        try {
          // Get user's display name for personalization
          final userName = await _userProfileService.getDisplayName();
          
          // Prepare category data for smart analysis
          final currentMonthCategories = <String, double>{};
          final previousMonthCategories = <String, double>{};
          
          for (final expense in currentMonthExpenses) {
            currentMonthCategories[expense.category] = 
                (currentMonthCategories[expense.category] ?? 0) + expense.amount;
          }
          
          for (final expense in previousMonthExpenses) {
            previousMonthCategories[expense.category] = 
                (previousMonthCategories[expense.category] ?? 0) + expense.amount;
          }
          
          aiGeneratedAdvice = await _aiAdvisorService.generateFinancialAdvice(
            currentMonthCategories: currentMonthCategories,
            previousMonthCategories: previousMonthCategories,
            totalCurrentMonth: currentMonthTotal,
            totalPreviousMonth: previousMonthTotal,
            userName: userName,
          );
        } catch (e) {
          print('Error generating smart analysis for currency $currencyCode: $e');
          aiGeneratedAdvice = 'Smart analysis temporarily unavailable for $currencyCode. Please try again later.';
        }

        currencyInsights[currencyCode] = CurrencyInsights(
          currencyCode: currencyCode,
          currentMonth: DateFormat('MMM yyyy').format(currentMonthStart),
          previousMonth: DateFormat('MMM yyyy').format(previousMonthStart),
          currentMonthTotal: currentMonthTotal,
          previousMonthTotal: previousMonthTotal,
          totalPercentageChange: totalPercentageChange.toDouble(),
          categoryAnalyses: categoryAnalyses,
          overallInsight: overallInsight,
          monthlyTrend: monthlyTrend,
          aiGeneratedAdvice: aiGeneratedAdvice,
          isAIConfigured: isAIConfigured,
        );
      }

      return MultiCurrencyInsights(
        currencyInsights: currencyInsights,
        currencies: multiCurrencyData.currencies,
        isAIConfigured: AIAdvisorService.isConfigured(),
      );
    } catch (e) {
      print('Error generating multi-currency insights: $e');
      return MultiCurrencyInsights(
        currencyInsights: {},
        currencies: [],
        isAIConfigured: AIAdvisorService.isConfigured(),
      );
    }
  }

  // Get expenses for a specific period and currency
  Future<List<Expense>> _getExpensesForPeriod(DateTime startDate, DateTime endDate, String currencyCode) async {
    try {
      // First, get all expenses for the user (to avoid compound query issues)
      final querySnapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      final allExpenses = querySnapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      
      // Filter in memory by date and currency
      final filteredExpenses = allExpenses.where((expense) {
        final isInDateRange = expense.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                             expense.date.isBefore(endDate.add(const Duration(days: 1)));
        final isCorrectCurrency = expense.currency == currencyCode;
        
        print('Expense: ${expense.category}, Date: ${expense.date}, Currency: ${expense.currency}, Amount: ${expense.amount}');
        print('Date range check: $isInDateRange, Currency check: $isCorrectCurrency');
        
        return isInDateRange && isCorrectCurrency;
      }).toList();

      print('Found ${filteredExpenses.length} expenses for $currencyCode between $startDate and $endDate');
      
      return filteredExpenses;
    } catch (e) {
      print('Error getting expenses for period and currency: $e');
      return [];
    }
  }

  // Debug method to check what expenses exist
  Future<void> debugExpenses() async {
    if (_currentUserId == null) {
      print('No current user ID found');
      return;
    }

    try {
      print('=== DEBUG: Checking all expenses ===');
      final querySnapshot = await _firestore
          .collection('expenses')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      final allExpenses = querySnapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList();
      print('Total expenses found: ${allExpenses.length}');

      for (final expense in allExpenses) {
        print('Expense: ${expense.category}, Amount: ${expense.amount}, Currency: ${expense.currency}, Date: ${expense.date}');
      }

      // Check current month expenses
      final now = DateTime.now();
      final currentMonthStart = DateTime(now.year, now.month, 1);
      final currentMonthExpenses = allExpenses.where((expense) {
        return expense.date.isAfter(currentMonthStart.subtract(const Duration(days: 1))) &&
               expense.date.isBefore(now.add(const Duration(days: 1)));
      }).toList();

      print('Current month expenses: ${currentMonthExpenses.length}');
      for (final expense in currentMonthExpenses) {
        print('Current month expense: ${expense.category}, Amount: ${expense.amount}, Currency: ${expense.currency}, Date: ${expense.date}');
      }

      // Check currencies
      final currencies = allExpenses.map((e) => e.currency).toSet();
      print('All currencies found: $currencies');

    } catch (e) {
      print('Error in debug: $e');
    }
  }
}
