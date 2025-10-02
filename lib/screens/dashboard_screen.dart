import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:expense_tracker/services/dashboard_service.dart';
import 'package:expense_tracker/services/ai_analysis_service.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/income.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';
import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/services/ad_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final DashboardService _dashboardService = DashboardService();
  final AIAnalysisService _aiAnalysisService = AIAnalysisService();
  late TabController _tabController;
  final CarouselSliderController _carouselController = CarouselSliderController();
  final ValueNotifier<int> _currentCardIndexNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _currentCardIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        bottom: TabBar(

          controller: _tabController,
          labelColor: Theme.of(context).primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Theme.of(context).primaryColor,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Categories'),
           // Tab(text: 'Trends'),
            Tab(text: 'Insights'),
          ],
        ),
      ),
      body: StreamBuilder<MultiCurrencyData>(
        stream: _dashboardService.getMultiCurrencyDataStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading data: ${snapshot.error}',
                    style: const TextStyle(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final data = snapshot.data!;
          final currencies = data.getCurrenciesSortedByBalance();

          if (currencies.isEmpty) {
            return _buildEmptyState();
          }

          return Column(
            children: [
              // Currency Selector
              _buildCurrencySelector(currencies),
              
              // Dashboard Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: _currentCardIndexNotifier,
                      builder: (context, currentIndex, child) {
                        final selectedCurrency = currencies[currentIndex.clamp(0, currencies.length - 1)];
                        return _buildOverviewTab(data, selectedCurrency);
                      },
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _currentCardIndexNotifier,
                      builder: (context, currentIndex, child) {
                        final selectedCurrency = currencies[currentIndex.clamp(0, currencies.length - 1)];
                        return _buildCategoriesTab(data, selectedCurrency);
                      },
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _currentCardIndexNotifier,
                      builder: (context, currentIndex, child) {
                        final selectedCurrency = currencies[currentIndex.clamp(0, currencies.length - 1)];
                        return _buildTrendsTab(data, selectedCurrency);
                      },
                    ),
                    _buildInsightsTab(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCurrencySelector(List<String> currencies) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Currency',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          CarouselSlider.builder(
            carouselController: _carouselController,
            itemCount: currencies.length,
            itemBuilder: (context, index, realIndex) {
              final currencyCode = currencies[index];
              final currency = CurrencyData.getCurrencyByCode(currencyCode);
              return _buildCurrencySelectorCard(currencyCode, currency, index, currencies.length);
            },
            options: CarouselOptions(
              height: 80,
              viewportFraction: 0.3,
              enableInfiniteScroll: false,
              enlargeCenterPage: true,
              enlargeFactor: 0.1,
              onPageChanged: (index, reason) {
                if (index != _currentCardIndexNotifier.value) {
                  _currentCardIndexNotifier.value = index;
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          // Page indicators
          ValueListenableBuilder<int>(
            valueListenable: _currentCardIndexNotifier,
            builder: (context, currentIndex, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  currencies.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: currentIndex == index
                          ? const Color(0xFF8B5CF6)
                          : Colors.grey[300],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencySelectorCard(String currencyCode, Currency? currency, int index, int totalCurrencies) {
    return ValueListenableBuilder<int>(
      valueListenable: _currentCardIndexNotifier,
      builder: (context, currentIndex, child) {
        final isActive = currentIndex == index;
        
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _getCardGradient(currencyCode),
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: _getCardGradient(currencyCode).first.withOpacity(0.3),
                  blurRadius: isActive ? 10 : 5,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    currency?.flag ?? '🏦',
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currencyCode,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Color> _getCardGradient(String currencyCode) {
    switch (currencyCode) {
      case 'USD':
        return [const Color(0xFF8B5CF6), const Color(0xFFEC4899)];
      case 'EUR':
        return [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)];
      case 'GBP':
        return [const Color(0xFF10B981), const Color(0xFF059669)];
      case 'JPY':
        return [const Color(0xFFF59E0B), const Color(0xFFD97706)];
      case 'CAD':
        return [const Color(0xFFEF4444), const Color(0xFFDC2626)];
      case 'AUD':
        return [const Color(0xFF8B5CF6), const Color(0xFF7C3AED)];
      case 'MMK':
        return [const Color(0xFF059669), const Color(0xFF10B981)];
      case 'KHR':
        return [const Color(0xFFDC2626), const Color(0xFFEF4444)];
      default:
        return [const Color(0xFF8B5CF6), const Color(0xFFEC4899)];
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.dashboard_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No currency data available',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add some transactions to view dashboard',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(MultiCurrencyData data, String selectedCurrency) {
    final summary = data.getCurrencySummary(selectedCurrency);
    if (summary == null) {
      return const Center(child: Text('No data available for selected currency'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Ad
          const BannerAdWidget(
            padding: EdgeInsets.only(bottom: 16.0),
          ),
          
          // Currency Balance Card
          _buildCurrencyBalanceCard(selectedCurrency, summary),
          const SizedBox(height: 24),
          
          // Summary Cards - Income vs Expenses
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Total Income',
                  '+${CurrencyFormatterService.formatAmount(summary.totalIncome)}',
                  Icons.trending_up,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'Total Expenses',
                  '-${CurrencyFormatterService.formatAmount(summary.totalExpenses)}',
                  Icons.trending_down,
                  Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Net Balance',
                  '${summary.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(summary.netBalance)}',
                  Icons.balance,
                  summary.netBalance >= 0 ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'Transactions',
                  '${summary.dailyTransactions.length}',
                  Icons.calendar_today,
                  Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Daily Income vs Expenses Chart
          _buildChartCard(
            'Daily Income vs Expenses (Last 30 Days)',
            SizedBox(
              height: 200,
              child: _buildDailyTransactionChart(summary.dailyTransactions),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyBalanceCard(String currencyCode, CurrencySummary summary) {
    final currency = CurrencyData.getCurrencyByCode(currencyCode);
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _getCardGradient(currencyCode),
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _getCardGradient(currencyCode).first.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Currency Header
            Row(
              children: [
                Text(
                  currency?.flag ?? '🏦',
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(width: 12),
                Text(
                  currencyCode,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Net Balance
            Text(
              'Net Balance',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${summary.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(summary.netBalance)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            
            // Income and Expenses
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Income',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+${CurrencyFormatterService.formatAmount(summary.totalIncome)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Expenses',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '-${CurrencyFormatterService.formatAmount(summary.totalExpenses)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesTab(MultiCurrencyData data, String selectedCurrency) {
    final summary = data.getCurrencySummary(selectedCurrency);
    if (summary == null) {
      return const Center(child: Text('No data available for selected currency'));
    }

    // Combine income and expense categories
    final Map<String, double> combinedCategories = {};
    final Map<String, String> categoryTypes = {}; // Track if category is income or expense
    
    // Add income categories with positive values
    summary.incomeCategoryTotals.forEach((category, amount) {
      combinedCategories[category] = amount;
      categoryTypes[category] = 'income';
    });
    
    // Add expense categories with positive values (for pie chart display)
    summary.expenseCategoryTotals.forEach((category, amount) {
      combinedCategories[category] = amount;
      categoryTypes[category] = 'expense';
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Combined Categories Pie Chart
          if (combinedCategories.isNotEmpty) ...[
            _buildChartCard(
              'All Categories Overview',
              SizedBox(
                height: 250,
                child: _buildCombinedCategoryPieChart(combinedCategories, categoryTypes),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Combined Category Breakdown List
          if (combinedCategories.isNotEmpty) ...[
            _buildChartCard(
              'Category Breakdown',
              Column(
                children: [
                  // Legend
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text('Income', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text('Expenses', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Category list
                  ...(combinedCategories.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value)))
                      .map((entry) => _buildCombinedCategoryListItem(
                            entry.key,
                            entry.value,
                            categoryTypes[entry.key]!,
                            combinedCategories.values.reduce((a, b) => a + b),
                          ))
                      .toList(),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrendsTab(MultiCurrencyData data, String selectedCurrency) {
    final summary = data.getCurrencySummary(selectedCurrency);
    if (summary == null) {
      return const Center(child: Text('No data available for selected currency'));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Weekly Income vs Expenses
          _buildChartCard(
            'Weekly Income vs Expenses (Last 12 Weeks)',
            SizedBox(
              height: 200,
              child: _buildWeeklyTransactionChart(summary.weeklyTransactions),
            ),
          ),
          const SizedBox(height: 16),

          // Monthly Income vs Expenses
          _buildChartCard(
            'Monthly Income vs Expenses (Last 12 Months)',
            SizedBox(
              height: 200,
              child: _buildMonthlyTransactionChart(summary.monthlyTransactions),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String amount, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          chart,
        ],
      ),
    );
  }

  Widget _buildDailyExpensesChart(List<DailyExpense> dailyExpenses) {
    if (dailyExpenses.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final spots = dailyExpenses.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.amount);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: 50,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 7,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= dailyExpenses.length) return const Text('');
                final date = dailyExpenses[value.toInt()].date;
                return Text(
                  DateFormat('M/d').format(date),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Theme.of(context).primaryColor,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: Theme.of(context).primaryColor.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPieChart(Map<String, double> categoryTotals) {
    final total = categoryTotals.values.reduce((a, b) => a + b);
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
      Colors.lime,
      Colors.brown,
    ];

    final sections = sortedCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value.key;
      final amount = entry.value.value;
      final percentage = (amount / total * 100);

      return PieChartSectionData(
        color: colors[index % colors.length],
        value: amount,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildIncomeCategoryListItem(String category, double amount, double total) {
    final percentage = (amount / total * 100);
    final color = IncomeCategories.categoryColors[category] ?? Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            IncomeCategories.categoryIcons[category] ?? Icons.attach_money,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${CurrencyFormatterService.formatAmount(amount)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseCategoryListItem(String category, double amount, double total) {
    final percentage = (amount / total * 100);
    final color = ExpenseCategories.categoryColors[category] ?? Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            ExpenseCategories.categoryIcons[category] ?? Icons.receipt,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '-${CurrencyFormatterService.formatAmount(amount)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCombinedCategoryListItem(String category, double amount, String type, double total) {
    final percentage = (amount / total * 100);
    final isIncome = type == 'income';
    
    // Get color and icon based on category type
    Color color;
    IconData icon;
    if (isIncome) {
      color = IncomeCategories.categoryColors[category] ?? Colors.green;
      icon = IncomeCategories.categoryIcons[category] ?? Icons.attach_money;
    } else {
      color = ExpenseCategories.categoryColors[category] ?? Colors.red;
      icon = ExpenseCategories.categoryIcons[category] ?? Icons.receipt;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isIncome ? Colors.green : Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            icon,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${CurrencyFormatterService.formatAmount(amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isIncome ? Colors.green : Colors.red,
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyTrendsChart(List<WeeklyExpense> weeklyExpenses) {
    if (weeklyExpenses.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final barGroups = weeklyExpenses.asMap().entries.map((entry) {
      return BarChartGroupData(
        x: entry.key,
        barRods: [
          BarChartRodData(
            toY: entry.value.amount,
            color: Theme.of(context).primaryColor,
            width: 16,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: weeklyExpenses.map((e) => e.amount).reduce((a, b) => a > b ? a : b) * 1.2,
        barGroups: barGroups,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= weeklyExpenses.length) return const Text('');
                return Text(
                  'W${value.toInt() + 1}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: 50,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
      ),
    );
  }

  Widget _buildMonthlyTrendsChart(List<MonthlyExpense> monthlyExpenses) {
    if (monthlyExpenses.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final spots = monthlyExpenses.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.amount);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: 100,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 2,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= monthlyExpenses.length) return const Text('');
                final monthData = monthlyExpenses[value.toInt()];
                return Text(
                  DateFormat('MMM').format(DateTime(monthData.year, monthData.month)),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: Colors.green,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.green.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTransactionChart(List<DailyTransaction> dailyTransactions) {
    if (dailyTransactions.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final incomeSpots = dailyTransactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.incomeAmount);
    }).toList();

    final expenseSpots = dailyTransactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.expenseAmount);
    }).toList();

    final maxAmount = dailyTransactions.fold<double>(0, (max, transaction) {
      return math.max(max, math.max(transaction.incomeAmount, transaction.expenseAmount));
    });

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: maxAmount > 0 ? maxAmount / 4 : 100,
              getTitlesWidget: (value, meta) {
                return Text(
                  CurrencyFormatterService.formatAmount(value),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: math.max(1, dailyTransactions.length / 5),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < dailyTransactions.length) {
                  final date = dailyTransactions[index].date;
                  return Text(
                    DateFormat('MMM dd').format(date),
                    style: const TextStyle(fontSize: 10),
                  );
                }
                return const Text('');
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        lineBarsData: [
          LineChartBarData(
            spots: incomeSpots,
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: expenseSpots,
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyTransactionChart(List<WeeklyTransaction> weeklyTransactions) {
    if (weeklyTransactions.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final incomeSpots = weeklyTransactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.incomeAmount);
    }).toList();

    final expenseSpots = weeklyTransactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.expenseAmount);
    }).toList();

    final maxAmount = weeklyTransactions.fold<double>(0, (max, transaction) {
      return math.max(max, math.max(transaction.incomeAmount, transaction.expenseAmount));
    });

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: maxAmount > 0 ? maxAmount / 4 : 100,
              getTitlesWidget: (value, meta) {
                return Text(
                  CurrencyFormatterService.formatAmount(value),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: math.max(1, weeklyTransactions.length / 5),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < weeklyTransactions.length) {
                  final date = weeklyTransactions[index].weekStart;
                  return Text(
                    DateFormat('MMM dd').format(date),
                    style: const TextStyle(fontSize: 10),
                  );
                }
                return const Text('');
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        lineBarsData: [
          LineChartBarData(
            spots: incomeSpots,
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: expenseSpots,
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTransactionChart(List<MonthlyTransaction> monthlyTransactions) {
    if (monthlyTransactions.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final incomeSpots = monthlyTransactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.incomeAmount);
    }).toList();

    final expenseSpots = monthlyTransactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.expenseAmount);
    }).toList();

    final maxAmount = monthlyTransactions.fold<double>(0, (max, transaction) {
      return math.max(max, math.max(transaction.incomeAmount, transaction.expenseAmount));
    });

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: maxAmount > 0 ? maxAmount / 4 : 100,
              getTitlesWidget: (value, meta) {
                return Text(
                  CurrencyFormatterService.formatAmount(value),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: math.max(1, monthlyTransactions.length / 5),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < monthlyTransactions.length) {
                  final date = monthlyTransactions[index].monthStart;
                  return Text(
                    DateFormat('MMM yyyy').format(date),
                    style: const TextStyle(fontSize: 10),
                  );
                }
                return const Text('');
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        lineBarsData: [
          LineChartBarData(
            spots: incomeSpots,
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: expenseSpots,
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyComparisonChart(List<DailyExpense> dailyExpenses, List<DailyIncome> dailyIncomes) {
    if (dailyExpenses.isEmpty && dailyIncomes.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final expenseSpots = dailyExpenses.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.amount);
    }).toList();

    final incomeSpots = dailyIncomes.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.amount);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: 50,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 7,
              getTitlesWidget: (value, meta) {
                if (dailyExpenses.isEmpty || value.toInt() >= dailyExpenses.length) return const Text('');
                final date = dailyExpenses[value.toInt()].date;
                return Text(
                  DateFormat('M/d').format(date),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          // Expenses line
          if (expenseSpots.isNotEmpty)
            LineChartBarData(
              spots: expenseSpots,
              isCurved: true,
              color: Colors.red,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.red.withOpacity(0.1),
              ),
            ),
          // Income line
          if (incomeSpots.isNotEmpty)
            LineChartBarData(
              spots: incomeSpots,
              isCurved: true,
              color: Colors.green,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.green.withOpacity(0.1),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCombinedCategoryPieChart(Map<String, double> categoryTotals, Map<String, String> categoryTypes) {
    final total = categoryTotals.values.reduce((a, b) => a + b);
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final sections = sortedCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value.key;
      final amount = entry.value.value;
      final percentage = (amount / total * 100);
      final isIncome = categoryTypes[category] == 'income';
      
      // Get color based on category type and use original category colors
      Color color;
      if (isIncome) {
        color = IncomeCategories.categoryColors[category] ?? Colors.green;
      } else {
        color = ExpenseCategories.categoryColors[category] ?? Colors.red;
      }

      return PieChartSectionData(
        color: color,
        value: amount,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildIncomeCategoryPieChart(Map<String, double> categoryTotals) {
    final total = categoryTotals.values.reduce((a, b) => a + b);
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Colors.green,
      Colors.teal,
      Colors.blue,
      Colors.indigo,
      Colors.purple,
      Colors.cyan,
      Colors.lightGreen,
      Colors.blueAccent,
      Colors.deepPurple,
      Colors.greenAccent,
      Colors.tealAccent,
      Colors.blueGrey,
    ];

    final sections = sortedCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value.key;
      final amount = entry.value.value;
      final percentage = (amount / total * 100);

      return PieChartSectionData(
        color: colors[index % colors.length],
        value: amount,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildExpenseCategoryPieChart(Map<String, double> categoryTotals) {
    final total = categoryTotals.values.reduce((a, b) => a + b);
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Colors.red,
      Colors.orange,
      Colors.pink,
      Colors.deepOrange,
      Colors.redAccent,
      Colors.amber,
      Colors.orangeAccent,
      Colors.pinkAccent,
      Colors.brown,
      Colors.grey,
      Colors.blueGrey,
      Colors.yellow,
    ];

    final sections = sortedCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value.key;
      final amount = entry.value.value;
      final percentage = (amount / total * 100);

      return PieChartSectionData(
        color: colors[index % colors.length],
        value: amount,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildWeeklyComparisonChart(List<WeeklyExpense> weeklyExpenses, List<WeeklyIncome> weeklyIncomes) {
    if (weeklyExpenses.isEmpty && weeklyIncomes.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final barGroups = <BarChartGroupData>[];
    final maxLength = [weeklyExpenses.length, weeklyIncomes.length].reduce((a, b) => a > b ? a : b);
    
    for (int i = 0; i < maxLength; i++) {
      final expenseAmount = i < weeklyExpenses.length ? weeklyExpenses[i].amount : 0.0;
      final incomeAmount = i < weeklyIncomes.length ? weeklyIncomes[i].amount : 0.0;
      
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: expenseAmount,
              color: Colors.red,
              width: 8,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            BarChartRodData(
              toY: incomeAmount,
              color: Colors.green,
              width: 8,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: [
          weeklyExpenses.isNotEmpty ? weeklyExpenses.map((e) => e.amount).reduce((a, b) => a > b ? a : b) : 0,
          weeklyIncomes.isNotEmpty ? weeklyIncomes.map((e) => e.amount).reduce((a, b) => a > b ? a : b) : 0
        ].reduce((a, b) => a > b ? a : b) * 1.2,
        barGroups: barGroups,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= maxLength) return const Text('');
                return Text(
                  'W${value.toInt() + 1}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: 50,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
      ),
    );
  }

  Widget _buildMonthlyComparisonChart(List<MonthlyExpense> monthlyExpenses, List<MonthlyIncome> monthlyIncomes) {
    if (monthlyExpenses.isEmpty && monthlyIncomes.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final expenseSpots = monthlyExpenses.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.amount);
    }).toList();

    final incomeSpots = monthlyIncomes.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.amount);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: 100,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 2,
              getTitlesWidget: (value, meta) {
                if (monthlyExpenses.isEmpty || value.toInt() >= monthlyExpenses.length) return const Text('');
                final monthData = monthlyExpenses[value.toInt()];
                return Text(
                  DateFormat('MMM').format(DateTime(monthData.year, monthData.month)),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          // Expenses line
          if (expenseSpots.isNotEmpty)
            LineChartBarData(
              spots: expenseSpots,
              isCurved: true,
              color: Colors.red,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 4,
                    color: Colors.red,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.red.withOpacity(0.1),
              ),
            ),
          // Income line
          if (incomeSpots.isNotEmpty)
            LineChartBarData(
              spots: incomeSpots,
              isCurved: true,
              color: Colors.green,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 4,
                    color: Colors.green,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.green.withOpacity(0.1),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInsightsTab() {
    return FutureBuilder<MonthlyInsights>(
      future: _aiAnalysisService.generateMonthlyInsights(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Analyzing your spending patterns...'),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text('Error loading insights: ${snapshot.error}'),
              ],
            ),
          );
        }

        final insights = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Monthly Overview Card
              _buildMonthlyOverviewCard(insights),
              const SizedBox(height: 16),

              // Month-to-Month Comparison Chart
              _buildComparisonChart(insights),
              const SizedBox(height: 16),

              // AI Generated Advice
              _buildAIGeneratedAdvice(insights),
              const SizedBox(height: 16),

              // AI Suggestions
              _buildAISuggestions(insights),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMonthlyOverviewCard(MonthlyInsights insights) {
    final isIncrease = insights.totalPercentageChange > 0;
    final changeColor = isIncrease ? Colors.red : Colors.green;
    final changeIcon = isIncrease ? Icons.trending_up : Icons.trending_down;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology, color: Colors.purple, size: 24),
                const SizedBox(width: 8),
                Text(
                  'AI Insights',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Monthly comparison
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'This Month',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        CurrencyFormatterService.formatAmount(insights.currentMonthTotal),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(changeIcon, color: changeColor, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'vs Last Month',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        '${isIncrease ? '+' : ''}${insights.totalPercentageChange.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: changeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Trend indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: changeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                insights.monthlyTrend,
                style: TextStyle(
                  color: changeColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Overall insight
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb, color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      insights.overallInsight,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonChart(MonthlyInsights insights) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category Comparison',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: _buildCategoryComparisonChart(insights.categoryAnalyses),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryComparisonChart(List<CategoryAnalysis> analyses) {
    if (analyses.isEmpty) {
      return const Center(child: Text('No data available for comparison'));
    }

    // Take top 8 categories by current month amount
    final topCategories = analyses.take(8).toList();
    
    final barGroups = topCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final analysis = entry.value;
      
      return BarChartGroupData(
        x: index,
        barRods: [
          // Previous month bar
          BarChartRodData(
            toY: analysis.previousMonthAmount,
            color: Colors.grey[400]!,
            width: 12,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
          // Current month bar
          BarChartRodData(
            toY: analysis.currentMonthAmount,
            color: analysis.changeType == 'increase' ? Colors.red : Colors.green,
            width: 12,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ],
      );
    }).toList();

    final maxY = topCategories.fold<double>(0, (max, analysis) {
      final currentMax = [analysis.currentMonthAmount, analysis.previousMonthAmount]
          .reduce((a, b) => a > b ? a : b);
      return currentMax > max ? currentMax : max;
    }) * 1.2;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barGroups: barGroups,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${value.toInt()}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 60,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= topCategories.length) return const Text('');
                final category = topCategories[value.toInt()].category;
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    category.length > 10 ? '${category.substring(0, 10)}...' : category,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 9,
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 5,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300]!,
              strokeWidth: 1,
            );
          },
        ),
      ),
    );
  }

  Widget _buildAIGeneratedAdvice(MonthlyInsights insights) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  insights.isAIConfigured ? Icons.smart_toy : Icons.settings,
                  color: insights.isAIConfigured ? Colors.deepPurple : Colors.orange,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    insights.isAIConfigured ? 'Smart Financial Advisor' : 'Smart Analysis Setup',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: insights.isAIConfigured ? Colors.deepPurple : Colors.orange,
                    ),
                  ),
                ),
                if (insights.isAIConfigured)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'AI Powered',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: insights.isAIConfigured 
                    ? Colors.deepPurple.withOpacity(0.05)
                    : Colors.orange.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: insights.isAIConfigured 
                      ? Colors.deepPurple.withOpacity(0.2)
                      : Colors.orange.withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!insights.isAIConfigured) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Setup Instructions',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  
                  Text(
                    insights.aiGeneratedAdvice,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  
                  if (insights.isAIConfigured) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          color: Colors.deepPurple,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Generated by AI',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Personalized for you',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAISuggestions(MonthlyInsights insights) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tips_and_updates, color: Colors.orange, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Smart Recommendations',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            if (insights.categoryAnalyses.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('No recommendations available yet. Add some expenses to get personalized insights!'),
                ),
              )
            else
              ...insights.categoryAnalyses.map((analysis) => _buildSuggestionCard(analysis)),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCard(CategoryAnalysis analysis) {
    Color cardColor;
    Color textColor;
    
    switch (analysis.priority) {
      case 1: // High priority
        cardColor = Colors.red.withOpacity(0.1);
        textColor = Colors.red;
        break;
      case 2: // Medium priority
        cardColor = Colors.orange.withOpacity(0.1);
        textColor = Colors.orange;
        break;
      case 3: // Low priority (positive)
        cardColor = Colors.green.withOpacity(0.1);
        textColor = Colors.green;
        break;
      default:
        cardColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: textColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                analysis.emoji,
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  analysis.category,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: textColor,
                  ),
                ),
              ),
              Text(
                '${analysis.percentageChange > 0 ? '+' : ''}${analysis.percentageChange.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This Month: ${CurrencyFormatterService.formatAmount(analysis.currentMonthAmount)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Last Month: ${CurrencyFormatterService.formatAmount(analysis.previousMonthAmount)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            analysis.suggestion,
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
