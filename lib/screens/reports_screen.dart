import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:expense_tracker/services/pdf_service.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/income.dart';
import 'package:expense_tracker/services/ad_helper.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';

class ReportsScreen extends StatefulWidget {
  final String? selectedCurrency;
  
  const ReportsScreen({super.key, this.selectedCurrency});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final PdfService _pdfService = PdfService();
  
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  DateRangeOption? _selectedRange;
  ReportData? _currentReportData;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _generateReport();
  }

  @override
  void didUpdateWidget(ReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Regenerate report if selected currency changed
    if (oldWidget.selectedCurrency != widget.selectedCurrency) {
      _generateReport();
    }
  }

  Future<void> _generateReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      final reportData = await _pdfService.generateReportData(
        startDate: _startDate,
        endDate: _endDate,
        selectedCurrency: widget.selectedCurrency,
      );
      
      setState(() {
        _currentReportData = reportData;
        _isGenerating = false;
      });
    } catch (e) {
      setState(() {
        _isGenerating = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _selectedRange = null; // Clear predefined selection
      });
      _generateReport();
    }
  }

  void _selectPredefinedRange(DateRangeOption range) {
    setState(() {
      _selectedRange = range;
      _startDate = range.startDate;
      _endDate = range.endDate;
    });
    _generateReport();
  }

  Future<void> _printReport() async {
    if (_currentReportData == null) return;

    try {
      await _pdfService.printPdf(_currentReportData!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to print report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareReport() async {
    if (_currentReportData == null) return;

    try {
      await _pdfService.sharePdf(_currentReportData!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveReport() async {
    if (_currentReportData == null) return;

    // Show reward ad first, then save PDF
    AdHelper.showRewardAdForPdfSave(
      onAdWatched: () {
        // User watched the ad, proceed with PDF save
        _proceedWithPdfSave();
      },
      onAdFailed: () {
        // Ad failed to load or user didn't watch, still allow PDF save
        _showAdFailedDialog();
      },
    );
  }
  
  Future<void> _proceedWithPdfSave() async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Generating PDF...'),
          ],
        ),
      ),
    );

    try {
      final path = await _pdfService.savePdf(_currentReportData!);
      
      // Close loading dialog
      if (mounted) Navigator.of(context).pop();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('✅ Report saved successfully!'),
                Text(
                  'Location: $path',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.of(context).pop();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save report: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
  
  void _showAdFailedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ad Not Available'),
        content: const Text('The ad could not be loaded. Would you like to save the PDF anyway?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _proceedWithPdfSave();
            },
            child: const Text('Save Anyway'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Range Selection
            _buildDateRangeSection(),
            const SizedBox(height: 20),
            


            // Predefined Ranges
            _buildPredefinedRangesSection(),
            const SizedBox(height: 20),

            // Report Preview
            if (_isGenerating)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_currentReportData != null)
              _buildReportPreview(_currentReportData!)
            else
              _buildEmptyState(),

            const SizedBox(height: 20),
            // Native Advanced Ad
            const NativeAdWidget(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              height: 280,
            ),
            // Action Buttons
            if (_currentReportData != null && !_isGenerating)
              _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRangeSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Date Range',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _selectDateRange,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.date_range),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${DateFormat('MMM dd, yyyy').format(_startDate)} - ${DateFormat('MMM dd, yyyy').format(_endDate)}',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPredefinedRangesSection() {
    final predefinedRanges = PdfService.getPredefinedRanges();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Select',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildThreeColumnLayout(predefinedRanges),
          ],
        ),
      ),
    );
  }

  Widget _buildThreeColumnLayout(List<DateRangeOption> predefinedRanges) {
    List<Widget> rows = [];
    
    // Define colors for different date ranges
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
      Colors.amber,
    ];
    
    for (int i = 0; i < predefinedRanges.length; i += 2) {
      List<Widget> rowChildren = [];
      
      for (int j = i; j < i + 2 && j < predefinedRanges.length; j++) {
        final range = predefinedRanges[j];
        final isSelected = _selectedRange?.title == range.title;
        final color = colors[j % colors.length];
        
        rowChildren.add(
          Expanded(
            child: _buildDateRangeCard(range, isSelected, color),
          ),
        );
        
        // Add spacing between cards (except for the last card in the row)
        if (j < i + 2 - 1 && j < predefinedRanges.length - 1) {
          rowChildren.add(const SizedBox(width: 12));
        }
      }
      
      rows.add(
        Row(
          children: rowChildren,
        ),
      );
      
      // Add spacing between rows (except for the last row)
      if (i + 2 < predefinedRanges.length) {
        rows.add(const SizedBox(height: 12));
      }
    }
    
    return Column(
      children: rows,
    );
  }

  Widget _buildDateRangeCard(DateRangeOption range, bool isSelected, Color color) {
    return GestureDetector(
      onTap: () => _selectPredefinedRange(range),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ] : null,
        ),
        child: Column(
          children: [
            Icon(
              _getIconForRange(range.title),
              color: isSelected ? color : color.withOpacity(0.7),
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              range.title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isSelected ? color : Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Icon(
                Icons.check_circle,
                color: color,
                size: 16,
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _getIconForRange(String title) {
    switch (title.toLowerCase()) {
      case 'this week':
        return Icons.today;
      case 'last week':
        return Icons.view_week;
      case 'this month':
        return Icons.calendar_month;
      case 'last month':
        return Icons.calendar_today;
      case 'this year':
        return Icons.date_range;
      case 'last year':
        return Icons.event;
      case 'all time':
        return Icons.all_inclusive;
      case 'custom':
        return Icons.edit_calendar;
      default:
        return Icons.event;
    }
  }

  Widget _buildReportPreview(ReportData reportData) {
    return Column(
      children: [
        // Summary Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report Summary',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                // Income, Expenses, Net Balance Row
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryItem(
                        'Total Income',
                        '+${CurrencyFormatterService.formatAmount(reportData.totalIncomes, currencyCode: reportData.currencyCode)}',
                        Icons.trending_up,
                        Colors.green,
                      ),
                    ),
                    SizedBox(width: 2,),
                    Expanded(
                      child: _buildSummaryItem(
                        'Total Expenses',
                        '-${CurrencyFormatterService.formatAmount(reportData.totalExpenses, currencyCode: reportData.currencyCode)}',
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
                        '${reportData.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(reportData.netBalance, currencyCode: reportData.currencyCode)}',
                        Icons.account_balance_wallet,
                        reportData.netBalance >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                    SizedBox(width: 2,),
                    Expanded(
                      child: _buildSummaryItem(
                        'Total Transactions',
                        '${reportData.expenses.length + reportData.incomes.length}',
                        Icons.receipt_long,
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryItem(
                        'Income Sources',
                        '${reportData.incomeCategoryTotals.length}',
                        Icons.category,
                        Colors.green,
                      ),
                    ),
                    SizedBox(width: 2,),
                    Expanded(
                      child: _buildSummaryItem(
                        'Expense Categories',
                        '${reportData.expenseCategoryTotals.length}',
                        Icons.category,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Income Categories
        if (reportData.incomeCategoryTotals.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Income by Category',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...(reportData.incomeCategoryTotals.entries
                      .toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                      .take(5)
                      .map((entry) => _buildIncomeCategoryItem(
                            entry.key,
                            entry.value,
                            reportData.totalIncomes,
                            reportData.currencyCode,
                          ))
                      .toList(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Expense Categories
        if (reportData.expenseCategoryTotals.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Expenses by Category',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...(reportData.expenseCategoryTotals.entries
                      .toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                      .take(5)
                      .map((entry) => _buildExpenseCategoryItem(
                            entry.key,
                            entry.value,
                            reportData.totalExpenses,
                            reportData.currencyCode,
                          ))
                      .toList(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Recent Income Preview
        if (reportData.incomes.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Income (${reportData.incomes.length > 5 ? 'Top 5 of ${reportData.incomes.length}' : '${reportData.incomes.length}'})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...reportData.incomes
                      .take(5)
                      .map((income) => _buildIncomeItem(income))
                      .toList(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Recent Expenses Preview
        if (reportData.expenses.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Expenses (${reportData.expenses.length > 5 ? 'Top 5 of ${reportData.expenses.length}' : '${reportData.expenses.length}'})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...reportData.expenses
                      .take(5)
                      .map((expense) => _buildExpenseItem(expense))
                      .toList(),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.description_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try selecting a different date range',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeCategoryItem(String category, double amount, double total, String? currencyCode) {
    final percentage = (amount / total * 100);
    final color = IncomeCategories.categoryColors[category] ?? Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            IncomeCategories.categoryIcons[category] ?? Icons.attach_money,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(category),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatterService.formatAmount(amount, currencyCode: currencyCode),
                style: const TextStyle(fontWeight: FontWeight.bold),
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

  Widget _buildExpenseCategoryItem(String category, double amount, double total, String? currencyCode) {
    final percentage = (amount / total * 100);
    final color = ExpenseCategories.categoryColors[category] ?? Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            ExpenseCategories.categoryIcons[category] ?? Icons.receipt,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(category),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatterService.formatAmount(amount, currencyCode: currencyCode),
                style: const TextStyle(fontWeight: FontWeight.bold),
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

  Widget _buildIncomeItem(Income income) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            DateFormat('MMM dd').format(income.date),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            IncomeCategories.categoryIcons[income.category] ?? Icons.attach_money,
            size: 16,
            color: IncomeCategories.categoryColors[income.category],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              income.description,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            CurrencyFormatterService.formatIncomeAmount(income),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseItem(Expense expense) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            DateFormat('MMM dd').format(expense.date),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            ExpenseCategories.categoryIcons[expense.category] ?? Icons.receipt,
            size: 16,
            color: ExpenseCategories.categoryColors[expense.category],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              expense.description,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            CurrencyFormatterService.formatExpenseAmount(expense),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _printReport,
                icon: const Icon(Icons.print),
                label: const Text('Print'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _shareReport,
                icon: const Icon(Icons.share),
                label: const Text('Share'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _saveReport,
            icon: const Icon(Icons.save),
            label: const Text('Save to Device'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }
}
