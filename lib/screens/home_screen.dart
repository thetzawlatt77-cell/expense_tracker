import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carousel_slider/carousel_slider.dart' hide CarouselController;
import 'package:expense_tracker/services/auth_service.dart';
import 'package:expense_tracker/services/dashboard_service.dart';
import 'package:expense_tracker/screens/add_edit_expense_screen.dart';
import 'package:expense_tracker/screens/add_edit_income_screen.dart';
import 'package:expense_tracker/screens/dashboard_screen.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';
import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/services/ad_helper.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';
import 'package:expense_tracker/services/user_profile_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final DashboardService _dashboardService = DashboardService();
  final UserProfileService _userProfileService = UserProfileService();
  
  final CarouselSliderController _carouselController = CarouselSliderController();
  final ValueNotifier<int> _currentCardIndexNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _currentCardIndexNotifier.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error signing out: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSignOutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text('Are you sure you want to sign out?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _signOut();
              },
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _navigateToAddExpense() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEditExpenseScreen(),
      ),
    );
    
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense added successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _navigateToAddIncome() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEditIncomeScreen(),
      ),
    );
    
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Income added successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title:_buildUserGreeting(user),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: ClipRRect(
            borderRadius: BorderRadius.circular(50),
            child: Image.asset("assets/images/logo.png"),
          ),
          onPressed: () {},
        ),
        // actions: [
        //   IconButton(
        //     icon: const Icon(Icons.notifications_outlined),
        //     onPressed: () {},
        //   ),
        //   PopupMenuButton<String>(
        //     onSelected: (value) {
        //       if (value == 'signout') {
        //         _showSignOutDialog();
        //       }
        //     },
        //     itemBuilder: (BuildContext context) => [
        //       const PopupMenuItem<String>(
        //         value: 'signout',
        //         child: Row(
        //           children: [
        //             Icon(Icons.logout, color: Colors.red),
        //             SizedBox(width: 8),
        //             Text('Sign Out'),
        //           ],
        //         ),
        //       ),
        //     ],
        //   ),
        // ],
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

          // Ensure _currentCardIndex is within bounds
          if (_currentCardIndexNotifier.value >= currencies.length) {
            _currentCardIndexNotifier.value = 0;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Greeting Section

                const SizedBox(height: 24),

                // Currency Balance Cards Carousel
                _buildCurrencyCarousel(data, currencies),
                const SizedBox(height: 24),



                // Banner Ad
                const BannerAdWidget(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                ),
                const SizedBox(height: 24),

                // Transactions Section Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent Transactions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const DashboardScreen(),
                          ),
                        );
                      },
                      child: Text(
                        'See All',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Recent Transactions List
                ValueListenableBuilder<int>(
                  valueListenable: _currentCardIndexNotifier,
                  builder: (context, currentIndex, child) {
                    return _buildRecentTransactions(data, currencies[currentIndex.clamp(0, currencies.length - 1)]);
                  },
                ),
              ],
            ),
          );
        },
      ),

    );
  }

  Widget _buildUserGreeting(dynamic user) {
    return Row(
      children: [

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FutureBuilder(
                future: _userProfileService.getDisplayName(),
                builder: (context, snapshot) {
                  String displayName = 'User';
                  
                  if (snapshot.hasData) {
                    displayName = snapshot.data!;
                  }
                  
                  return Text(
                    'Hello, $displayName!',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  );
                },
              ),
              Text(
                'Welcome back to your financial dashboard',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCurrencyCarousel(MultiCurrencyData data, List<String> currencies) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Balance Overview',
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
            return _buildCurrencyCard(currencyCode, summary, index, currencies.length);
          },
          options: CarouselOptions(
            height: 210,
            viewportFraction: 0.89,
            enableInfiniteScroll: false,
            enlargeCenterPage: true,
            enlargeFactor: 0.1,
            onPageChanged: (index, reason) {
              if (index != _currentCardIndexNotifier.value) {
                _currentCardIndexNotifier.value = index;
                // Haptic feedback for smooth interaction
                //HapticFeedback.selectionClick();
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

  Widget _buildCurrencyCard(String currencyCode, CurrencySummary summary, int index, int totalCurrencies) {
    final currency = CurrencyData.getCurrencyByCode(currencyCode);
    
    return ValueListenableBuilder<int>(
      valueListenable: _currentCardIndexNotifier,
      builder: (context, currentIndex, child) {
        final isActive = currentIndex == index;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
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
        padding: const EdgeInsets.all(15),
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
                const Spacer(),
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
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            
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
        return [const Color(0xFF059669), const Color(0xFF10B981)]; // Green gradient for Myanmar Kyat
      case 'KHR':
        return [const Color(0xFFDC2626), const Color(0xFFEF4444)]; // Red gradient for Cambodian Riel
      default:
        return [const Color(0xFF8B5CF6), const Color(0xFFEC4899)];
    }
  }

  Widget _buildChartsSection(MultiCurrencyData data, String selectedCurrency) {
    final summary = data.getCurrencySummary(selectedCurrency);
    
    if (summary == null) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$selectedCurrency Analytics',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        
        // Pie Chart - Expense Categories
        if (summary.expenseCategoryTotals.isNotEmpty)
          Container(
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
                  'Expense Breakdown',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: Row(
                    children: [
                      // Pie Chart
                      Expanded(
                        flex: 2,
                        child: _buildExpensePieChart(summary.expenseCategoryTotals, selectedCurrency),
                      ),
                      const SizedBox(width: 16),
                      // Legend
                      Expanded(
                        flex: 1,
                        child: _buildPieChartLegend(summary.expenseCategoryTotals, selectedCurrency),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        
        if (summary.expenseCategoryTotals.isNotEmpty) const SizedBox(height: 16),
        
        // Bar Chart - Monthly Trends
        Container(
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
                'Monthly Trends (Last 6 Months)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: _buildMonthlyTrendsChart(summary.monthlyTransactions, selectedCurrency),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExpensePieChart(Map<String, double> categories, String currencyCode) {
    if (categories.isEmpty) {
      return const Center(child: Text('No expense data'));
    }

    final sortedEntries = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Colors.red,
      Colors.orange,
      Colors.amber,
      Colors.yellow,
      Colors.lime,
      Colors.green,
      Colors.teal,
      Colors.cyan,
      Colors.blue,
      Colors.indigo,
    ];

    return PieChart(
      PieChartData(
        sections: sortedEntries.asMap().entries.map((entry) {
          final index = entry.key;
          final categoryEntry = entry.value;
          final amount = categoryEntry.value;
          
          return PieChartSectionData(
            color: colors[index % colors.length],
            value: amount,
            title: '',
            radius: 70,
            titleStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }).toList(),
        centerSpaceRadius: 30,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildPieChartLegend(Map<String, double> categories, String currencyCode) {
    final sortedEntries = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Colors.red,
      Colors.orange,
      Colors.amber,
      Colors.yellow,
      Colors.lime,
      Colors.green,
      Colors.teal,
      Colors.cyan,
      Colors.blue,
      Colors.indigo,
    ];

    return Column(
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
    );
  }

  Widget _buildMonthlyTrendsChart(List<MonthlyTransaction> transactions, String currencyCode) {
    if (transactions.isEmpty) {
      return const Center(child: Text('No trend data available'));
    }

    // Take last 6 months
    final lastSixMonths = transactions.take(6).toList();
    
    final barGroups = lastSixMonths.asMap().entries.map((entry) {
      final index = entry.key;
      final transaction = entry.value;
      
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: transaction.incomeAmount,
            color: Colors.green,
            width: 8,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
          BarChartRodData(
            toY: transaction.expenseAmount,
            color: Colors.red,
            width: 8,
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
        maxY: [
          lastSixMonths.map((e) => e.incomeAmount).fold(0.0, (a, b) => a > b ? a : b),
          lastSixMonths.map((e) => e.expenseAmount).fold(0.0, (a, b) => a > b ? a : b),
        ].fold(0.0, (a, b) => a > b ? a : b) * 1.2,
        barGroups: barGroups,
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
                if (value.toInt() >= lastSixMonths.length) return const Text('');
                final month = lastSixMonths[value.toInt()].monthStart;
                return Text(
                  DateFormat('MMM').format(month),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        gridData: FlGridData(show: true),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                'Add Income',
                'Record earnings',
                Icons.add_circle,
                Colors.green,
                _navigateToAddIncome,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionCard(
                'Add Expense',
                'Track spending',
                Icons.remove_circle,
                Colors.red,
                _navigateToAddExpense,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(MultiCurrencyData data, String selectedCurrency) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _dashboardService.getRecentTransactions(currencyCode: selectedCurrency, limit: 5),
      builder: (context, snapshot) {
        print('Recent transactions for $selectedCurrency: ${snapshot.data?.length ?? 0} items');
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          print('Error loading recent transactions: ${snapshot.error}');
          return Center(
            child: Text(
              'Error loading transactions: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }
        
        final recentTransactions = snapshot.data ?? [];
        print('Recent transactions data: $recentTransactions');
        
        if (recentTransactions.isEmpty) {
          return _buildEmptyTransactionsState();
        }
        
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: recentTransactions.length,
          itemBuilder: (context, index) {
            final transaction = recentTransactions[index];
            return _buildTransactionCard(transaction, selectedCurrency);
          },
        );
      },
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> transaction, String currencyCode) {
    final isIncome = transaction['type'] == 'income';
    final amount = transaction['amount'] as double;
    final category = transaction['category'] as String;
    final date = transaction['date'] as DateTime;
    final description = transaction['description'] as String?;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isIncome 
                  ? Colors.green.withOpacity(0.1)
                  : Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isIncome ? Icons.trending_up : Icons.trending_down,
              color: isIncome ? Colors.green : Colors.red,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description?.isNotEmpty == true ? description! : category,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM dd, yyyy').format(date),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'}${CurrencyFormatterService.formatAmount(amount, currencyCode: currencyCode)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isIncome ? Colors.green : Colors.red,
            ),
          ),
        ],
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

  Widget _buildEmptyTransactionsState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No recent transactions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your recent transactions will appear here',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddTransactionOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Add Transaction',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildAddOptionCard(
                    'Add Income',
                    'Record earnings',
                    Icons.add_circle,
                    Colors.green,
                    _navigateToAddIncome,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildAddOptionCard(
                    'Add Expense',
                    'Track spending',
                    Icons.remove_circle,
                    Colors.red,
                    _navigateToAddExpense,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildAddOptionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}