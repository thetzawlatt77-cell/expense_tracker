import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:expense_tracker/services/dashboard_service.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';
import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/services/ad_helper.dart';

import '../services/ai_analysis_service.dart';

class MultiCurrencyDashboardScreen extends StatefulWidget {
  const MultiCurrencyDashboardScreen({super.key});

  @override
  State<MultiCurrencyDashboardScreen> createState() => _MultiCurrencyDashboardScreenState();
}

class _MultiCurrencyDashboardScreenState extends State<MultiCurrencyDashboardScreen>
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
          'Multi-Currency Dashboard',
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
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Categories'),
            Tab(text: 'Trends'),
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
            // Handle specific error types
            String errorMessage = 'An error occurred';
            if (snapshot.error.toString().contains('permission-denied')) {
              errorMessage = 'Permission denied. Please sign in again.';
            } else if (snapshot.error.toString().contains('unavailable')) {
              errorMessage = 'Service temporarily unavailable. Please try again.';
            } else {
              errorMessage = 'Error: ${snapshot.error}';
            }
            
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // Refresh the stream
                      setState(() {});
                    },
                    child: const Text('Retry'),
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

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(data, currencies),
              _buildCategoriesTab(data, currencies),
              _buildTrendsTab(data, currencies),
              _buildInsightsTab(data, currencies),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start tracking your finances by adding your first transaction',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(MultiCurrencyData data, List<String> currencies) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Ad
          const BannerAdWidget(
            padding: EdgeInsets.only(bottom: 16.0),
          ),
          
          // Currency Balance Cards
          _buildCurrencyBalanceCards(data, currencies),
          const SizedBox(height: 24),

          // Summary Stats for Selected Currency
          ValueListenableBuilder<int>(
            valueListenable: _currentCardIndexNotifier,
            builder: (context, currentIndex, child) {
              return currencies.isNotEmpty 
                  ? _buildSelectedCurrencySummary(data, currencies[currentIndex.clamp(0, currencies.length - 1)])
                  : const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyBalanceCards(MultiCurrencyData data, List<String> currencies) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Currency Balances',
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
            final summary = data.getCurrencySummary(currencyCode)!;
            return _buildBalanceCard(currencyCode, summary, index, currencies.length);
          },
          options: CarouselOptions(
            height: 210,
            viewportFraction: 0.89,
            enableInfiniteScroll: false,
            enlargeCenterPage: true,
            enlargeFactor: 0.04,
            onPageChanged: (index, reason) {
              if (index != _currentCardIndexNotifier.value) {
                _currentCardIndexNotifier.value = index;
                HapticFeedback.selectionClick();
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
    );
  }

  Widget _buildBalanceCard(String currencyCode, CurrencySummary summary, int index, int totalCurrencies) {
    final currency = CurrencyData.getCurrencyByCode(currencyCode);
    
    return ValueListenableBuilder<int>(
      valueListenable: _currentCardIndexNotifier,
      builder: (context, currentIndex, child) {
        final isActive = currentIndex == index;
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: EdgeInsets.symmetric(
        horizontal: isActive ? 0 : 8,
        vertical: isActive ? 0 : 8,
      ),
      child: Container(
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
              blurRadius: isActive ? 20 : 10,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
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


                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      totalCurrencies > 1 ? '${index + 1}/$totalCurrencies' : '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              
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
                '${summary.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(summary.netBalance, currencyCode: currencyCode)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 7),
              
              // Income and Expenses
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.trending_up,
                              color: Colors.white.withOpacity(0.8),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Income',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatterService.formatAmount(summary.totalIncome, currencyCode: currencyCode),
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
                        Row(
                          children: [
                            Icon(
                              Icons.trending_down,
                              color: Colors.white.withOpacity(0.8),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Expenses',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatterService.formatAmount(summary.totalExpenses, currencyCode: currencyCode),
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
      default:
        return [const Color(0xFF8B5CF6), const Color(0xFFEC4899)];
    }
  }

  Widget _buildSelectedCurrencySummary(MultiCurrencyData data, String selectedCurrency) {
    final summary = data.getCurrencySummary(selectedCurrency)!;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$selectedCurrency Summary',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'Total Income',
                  CurrencyFormatterService.formatAmount(summary.totalIncome, currencyCode: selectedCurrency),
                  Icons.trending_up,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryItem(
                  'Total Expenses',
                  CurrencyFormatterService.formatAmount(summary.totalExpenses, currencyCode: selectedCurrency),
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
                child: _buildSummaryItem(
                  'Net Balance',
                  '${summary.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(summary.netBalance, currencyCode: selectedCurrency)}',
                  Icons.account_balance_wallet,
                  summary.netBalance >= 0 ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryItem(
                  'Transactions',
                  '${summary.incomeCategoryTotals.length + summary.expenseCategoryTotals.length}',
                  Icons.receipt_long,
                  Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesTab(MultiCurrencyData data, List<String> currencies) {
    if (currencies.isEmpty) {
      return const Center(
        child: Text(
          'No transactions found',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ValueListenableBuilder<int>(
      valueListenable: _currentCardIndexNotifier,
      builder: (context, currentIndex, child) {
        final selectedCurrency = currencies[currentIndex.clamp(0, currencies.length - 1)];
        final summary = data.getCurrencySummary(selectedCurrency)!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Ad
          const BannerAdWidget(
            padding: EdgeInsets.only(bottom: 16.0),
          ),
          
          // Currency Balance Cards
          _buildCurrencyBalanceCards(data, currencies),
          const SizedBox(height: 24),

          // Categories for Selected Currency
          _buildCurrencyCategoriesSection(selectedCurrency, summary),
        ],
      ),
    );
      },
    );
  }

  Widget _buildCurrencyCategoriesSection(String currencyCode, CurrencySummary summary) {
    final currency = CurrencyData.getCurrencyByCode(currencyCode);
    
    // Combine income and expense categories
    final Map<String, double> combinedCategories = {};
    final Map<String, String> categoryTypes = {};
    
    // Add income categories
    summary.incomeCategoryTotals.forEach((category, amount) {
      combinedCategories[category] = amount;
      categoryTypes[category] = 'income';
    });
    
    // Add expense categories
    summary.expenseCategoryTotals.forEach((category, amount) {
      combinedCategories[category] = amount;
      categoryTypes[category] = 'expense';
    });

    if (combinedCategories.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            'No categories found for $currencyCode',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Currency Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Text(
                  currency?.flag ?? '🏦',
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(width: 8),
                Text(
                  '$currencyCode Categories',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          
          // Pie Chart
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  height: 250,
                  child: _buildCategoryPieChart(combinedCategories, categoryTypes, currencyCode),
                ),
                const SizedBox(height: 16),
                
                // Category List
                ..._buildCategoryListItems(combinedCategories, categoryTypes, currencyCode),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPieChart(Map<String, double> categories, Map<String, String> categoryTypes, String currencyCode) {
    if (categories.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final sortedEntries = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
    ];

    return Row(
      children: [
        // Pie Chart
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              sections: sortedEntries.asMap().entries.map((entry) {
                final index = entry.key;
                final categoryEntry = entry.value;
                final amount = categoryEntry.value;
                
                return PieChartSectionData(
                  color: colors[index % colors.length],
                  value: amount,
                  title: '',
                  radius: 80,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }).toList(),
              centerSpaceRadius: 40,
              sectionsSpace: 2,
            ),
          ),
        ),
        
        // Legend
        Expanded(
          flex: 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: sortedEntries.take(5).map((entry) {
              final index = sortedEntries.indexOf(entry);
              final category = entry.key;
              final amount = entry.value;
              
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colors[index % colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        category,
                        style: const TextStyle(fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      CurrencyFormatterService.formatAmount(amount, currencyCode: currencyCode),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCategoryListItems(Map<String, double> categories, Map<String, String> categoryTypes, String currencyCode) {
    final sortedEntries = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedEntries.take(10).map((entry) => _buildCategoryListItem(
      entry.key,
      entry.value,
      categoryTypes[entry.key]!,
      currencyCode,
    )).toList();
  }

  Widget _buildCategoryListItem(String category, double amount, String type, String currencyCode) {
    final isIncome = type == 'income';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isIncome ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isIncome ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isIncome ? Icons.trending_up : Icons.trending_down,
            color: isIncome ? Colors.green : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
          Text(
            CurrencyFormatterService.formatAmount(amount, currencyCode: currencyCode),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isIncome ? Colors.green : Colors.red,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendsTab(MultiCurrencyData data, List<String> currencies) {
    if (currencies.isEmpty) {
      return const Center(
        child: Text(
          'No transactions found',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ValueListenableBuilder<int>(
      valueListenable: _currentCardIndexNotifier,
      builder: (context, currentIndex, child) {
        final selectedCurrency = currencies[currentIndex.clamp(0, currencies.length - 1)];
        final summary = data.getCurrencySummary(selectedCurrency)!;

        return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Ad
          const BannerAdWidget(
            padding: EdgeInsets.only(bottom: 16.0),
          ),
          
          // Currency Balance Cards
          _buildCurrencyBalanceCards(data, currencies),
          const SizedBox(height: 24),

          // Trends for Selected Currency
          _buildCurrencyTrendsSection(selectedCurrency, summary),
        ],
      ),
    );
      },
    );
  }
  Widget _buildInsightsTab(MultiCurrencyData multiCurrencyData, List<String> currencies) {
    if (currencies.isEmpty) {
      return _buildEmptyState();
    }

        return FutureBuilder<MultiCurrencyInsights>(
          future: _aiAnalysisService.generateMultiCurrencyInsights(),
          builder: (context, insightsSnapshot) {
            if (insightsSnapshot.connectionState == ConnectionState.waiting) {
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

            if (insightsSnapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text('Error loading insights: ${insightsSnapshot.error}'),
                  ],
                ),
              );
            }

            final multiCurrencyInsights = insightsSnapshot.data!;

            return ValueListenableBuilder<int>(
              valueListenable: _currentCardIndexNotifier,
              builder: (context, currentIndex, child) {
                final selectedCurrency = currencies[currentIndex.clamp(0, currencies.length - 1)];
                final currencyInsights = multiCurrencyInsights.getCurrencyInsights(selectedCurrency);

                if (currencyInsights == null) {
                  return const Center(
                    child: Text('No insights available for selected currency'),
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Debug button
                      // ElevatedButton(
                      //   onPressed: () async {
                      //     await _aiAnalysisService.debugExpenses();
                      //   },
                      //   child: const Text('Debug Expenses'),
                      //),
                      const SizedBox(height: 16),

                      // Currency Balance Cards
                      _buildCurrencyBalanceCards(multiCurrencyData, currencies),
                      const SizedBox(height: 24),

                      // Monthly Overview Card for Selected Currency
                      _buildMonthlyOverviewCard(currencyInsights, selectedCurrency),
                      const SizedBox(height: 16),

                      // Month-to-Month Comparison Chart
                      _buildComparisonChart(currencyInsights, selectedCurrency),
                      const SizedBox(height: 16),

                      // AI Generated Advice
                      _buildAIGeneratedAdvice(currencyInsights),
                      const SizedBox(height: 16),

                      // AI Suggestions
                      _buildAISuggestions(currencyInsights, selectedCurrency),
                    ],
                  ),
                );
              },
            );
          },
        );
  }

  Widget _buildMonthlyOverviewCard(CurrencyInsights insights, String currencyCode) {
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
                  'AI Insights - $currencyCode',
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
                        CurrencyFormatterService.formatAmount(insights.currentMonthTotal, currencyCode: currencyCode),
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

  Widget _buildComparisonChart(CurrencyInsights insights, String currencyCode) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category Comparison - $currencyCode',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: _buildCategoryComparisonChart(insights.categoryAnalyses, currencyCode),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryComparisonChart(List<CategoryAnalysis> analyses, String currencyCode) {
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
                  CurrencyFormatterService.formatAmount(value, currencyCode: currencyCode),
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

  Widget _buildAIGeneratedAdvice(CurrencyInsights insights) {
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
                // if (insights.isAIConfigured)
                //   Container(
                //     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                //     decoration: BoxDecoration(
                //       color: Colors.deepPurple.withOpacity(0.1),
                //       borderRadius: BorderRadius.circular(12),
                //     ),
                //     child: const Text(
                //       'AI Powered',
                //       style: TextStyle(
                //         fontSize: 10,
                //         fontWeight: FontWeight.bold,
                //         color: Colors.deepPurple,
                //       ),
                //     ),
                //   ),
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

                  // if (insights.isAIConfigured) ...[
                  //   const SizedBox(height: 12),
                  //   Row(
                  //     children: [
                  //       Icon(
                  //         Icons.auto_awesome,
                  //         color: Colors.deepPurple,
                  //         size: 16,
                  //       ),
                  //       const SizedBox(width: 4),
                  //       Text(
                  //         'Generated by AI',
                  //         style: TextStyle(
                  //           fontSize: 12,
                  //           color: Colors.grey[600],
                  //           fontStyle: FontStyle.italic,
                  //         ),
                  //       ),
                  //       const Spacer(),
                  //       Text(
                  //         'Personalized for you',
                  //         style: TextStyle(
                  //           fontSize: 12,
                  //           color: Colors.grey[600],
                  //           fontStyle: FontStyle.italic,
                  //         ),
                  //       ),
                  //     ],
                  //   ),
                  // ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAISuggestions(CurrencyInsights insights, String currencyCode) {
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
                  'Smart Recommendations - $currencyCode',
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
              ...insights.categoryAnalyses.map((analysis) => _buildSuggestionCard(analysis, currencyCode)),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCard(CategoryAnalysis analysis, String currencyCode) {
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
                      'This Month: ${CurrencyFormatterService.formatAmount(analysis.currentMonthAmount, currencyCode: currencyCode)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Last Month: ${CurrencyFormatterService.formatAmount(analysis.previousMonthAmount, currencyCode: currencyCode)}',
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
  Widget _buildCurrencyTrendsSection(String currencyCode, CurrencySummary summary) {
    final currency = CurrencyData.getCurrencyByCode(currencyCode);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Currency Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Text(
                  currency?.flag ?? '🏦',
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(width: 8),
                Text(
                  '$currencyCode Trends',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          
          // Charts
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Daily Trends
                _buildChartCard(
                  'Daily Income vs Expenses (Last 30 Days)',
                  SizedBox(
                    height: 200,
                    child: _buildDailyTrendsChart(summary.dailyTransactions, currencyCode),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Monthly Trends
                _buildChartCard(
                  'Monthly Income vs Expenses (Last 12 Months)',
                  SizedBox(
                    height: 200,
                    child: _buildMonthlyTrendsChart(summary.monthlyTransactions, currencyCode),
                  ),
                ),
              ],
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
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          chart,
        ],
      ),
    );
  }

  Widget _buildDailyTrendsChart(List<DailyTransaction> transactions, String currencyCode) {
    if (transactions.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final incomeSpots = transactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.incomeAmount);
    }).toList();

    final expenseSpots = transactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.expenseAmount);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  CurrencyFormatterService.formatAmount(value, currencyCode: currencyCode),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (value.toInt() % 5 == 0) {
                  return Text(
                    '${value.toInt()}d',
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
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: expenseSpots,
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTrendsChart(List<MonthlyTransaction> transactions, String currencyCode) {
    if (transactions.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final incomeSpots = transactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.incomeAmount);
    }).toList();

    final expenseSpots = transactions.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.expenseAmount);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  CurrencyFormatterService.formatAmount(value, currencyCode: currencyCode),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (value.toInt() % 2 == 0 && value.toInt() < transactions.length) {
                  final month = transactions[value.toInt()].monthStart;
                  return Text(
                    DateFormat('MMM').format(month),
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
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: expenseSpots,
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}