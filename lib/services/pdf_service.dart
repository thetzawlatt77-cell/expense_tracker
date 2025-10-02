import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/income.dart';
import 'package:expense_tracker/services/expense_service.dart';
import 'package:expense_tracker/services/income_service.dart';
import 'package:expense_tracker/services/ai_analysis_service.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';
import 'package:expense_tracker/models/currency.dart';

class ReportData {
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final List<Expense> expenses;
  final List<Income> incomes;
  final double totalExpenses;
  final double totalIncomes;
  final double netBalance; // Income - Expenses
  final Map<String, double> expenseCategoryTotals;
  final Map<String, double> incomeCategoryTotals;
  final Map<String, int> expenseCategoryCount;
  final Map<String, int> incomeCategoryCount;
  final String? currencyCode;

  ReportData({
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.expenses,
    required this.incomes,
    required this.totalExpenses,
    required this.totalIncomes,
    required this.netBalance,
    required this.expenseCategoryTotals,
    required this.incomeCategoryTotals,
    required this.expenseCategoryCount,
    required this.incomeCategoryCount,
    this.currencyCode,
  });

  // Getter methods for backward compatibility with reports_screen.dart
  double get totalAmount => totalExpenses;
  Map<String, double> get categoryTotals => expenseCategoryTotals;
  Map<String, int> get categoryCount => expenseCategoryCount;
}

class PdfService {
  final ExpenseService _expenseService = ExpenseService();
  final IncomeService _incomeService = IncomeService();
  final AIAnalysisService _aiAnalysisService = AIAnalysisService();

  // Generate report data for a date range
  Future<ReportData> generateReportData({
    required DateTime startDate,
    required DateTime endDate,
    String? title,
    String? selectedCurrency,
  }) async {
    // Fetch both expenses and incomes for the period
    final expenses = await _expenseService.getExpensesForPeriod(
      startDate: startDate,
      endDate: endDate,
    );
    
    final incomes = await _incomeService.getIncomesForPeriod(
      startDate: startDate,
      endDate: endDate,
    );

    // Filter by currency if specified
    final filteredExpenses = selectedCurrency != null 
        ? expenses.where((expense) => expense.currency == selectedCurrency).toList()
        : expenses;
    
    final filteredIncomes = selectedCurrency != null 
        ? incomes.where((income) => income.currency == selectedCurrency).toList()
        : incomes;

    // Calculate expense totals
    double totalExpenses = 0;
    Map<String, double> expenseCategoryTotals = {};
    Map<String, int> expenseCategoryCount = {};

    for (final expense in filteredExpenses) {
      totalExpenses += expense.amount;
      
      expenseCategoryTotals[expense.category] = 
          (expenseCategoryTotals[expense.category] ?? 0) + expense.amount;
      
      expenseCategoryCount[expense.category] = 
          (expenseCategoryCount[expense.category] ?? 0) + 1;
    }

    // Calculate income totals
    double totalIncomes = 0;
    Map<String, double> incomeCategoryTotals = {};
    Map<String, int> incomeCategoryCount = {};

    for (final income in filteredIncomes) {
      totalIncomes += income.amount;
      
      incomeCategoryTotals[income.category] = 
          (incomeCategoryTotals[income.category] ?? 0) + income.amount;
      
      incomeCategoryCount[income.category] = 
          (incomeCategoryCount[income.category] ?? 0) + 1;
    }

    // Sort by date (newest first)
    filteredExpenses.sort((a, b) => b.date.compareTo(a.date));
    filteredIncomes.sort((a, b) => b.date.compareTo(a.date));

    return ReportData(
      title: title ?? _generateReportTitle(startDate, endDate, selectedCurrency),
      startDate: startDate,
      endDate: endDate,
      expenses: filteredExpenses,
      incomes: filteredIncomes,
      totalExpenses: totalExpenses,
      totalIncomes: totalIncomes,
      netBalance: totalIncomes - totalExpenses,
      expenseCategoryTotals: expenseCategoryTotals,
      incomeCategoryTotals: incomeCategoryTotals,
      expenseCategoryCount: expenseCategoryCount,
      incomeCategoryCount: incomeCategoryCount,
      currencyCode: selectedCurrency,
    );
  }

  String _generateReportTitle(DateTime startDate, DateTime endDate, String? selectedCurrency) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final currencySuffix = selectedCurrency != null ? ' ($selectedCurrency)' : '';
    return 'Financial Report$currencySuffix: ${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}';
  }

  // Generate PDF document
  Future<pw.Document> generatePdfDocument(ReportData reportData) async {
    final pdf = pw.Document();

    // Load font for better text rendering
    final font = await PdfGoogleFonts.nunitoRegular();
    final fontBold = await PdfGoogleFonts.nunitoBold();
    
    // Generate AI insights for the report period
    MonthlyInsights? aiInsights;
    try {
      // Only generate AI insights if the report covers the current month
      final now = DateTime.now();
      final currentMonth = DateTime(now.year, now.month, 1);
      
      if (reportData.startDate.isBefore(currentMonth.add(const Duration(days: 32))) &&
          reportData.endDate.isAfter(currentMonth)) {
        aiInsights = await _aiAnalysisService.generateMonthlyInsights();
      }
    } catch (e) {
      print('Failed to generate AI insights for PDF: $e');
    }

    // Load logo image
    pw.ImageProvider? logoImage;
    try {
      final logoBytes = await rootBundle.load('assets/images/logo.png');
      logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (e) {
      print('Failed to load logo: $e');
      // Continue without logo if it fails to load
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) {
          return _buildHeader(reportData, fontBold, logoImage);
        },
        footer: (pw.Context context) {
          return _buildFooter(context, font, logoImage);
        },
        build: (pw.Context context) {
          return [
            // Summary Section
            _buildSummarySection(reportData, font, fontBold),
            pw.SizedBox(height: 20),

            // AI Insights Section
            if (aiInsights != null) ...[
              _buildAIInsightsSection(aiInsights, font, fontBold),
              pw.SizedBox(height: 20),
            ],

            // Income Category Breakdown
            if (reportData.incomes.isNotEmpty) ...[
              _buildIncomeCategorySection(reportData, font, fontBold),
              pw.SizedBox(height: 20),
            ],

            // Expense Category Breakdown
            if (reportData.expenses.isNotEmpty) ...[
              _buildExpenseCategorySection(reportData, font, fontBold),
              pw.SizedBox(height: 20),
            ],

            // Income Details
            if (reportData.incomes.isNotEmpty) ...[
              _buildIncomeDetailsSection(reportData, font, fontBold),
              pw.SizedBox(height: 20),
            ],

            // Expense Details
            if (reportData.expenses.isNotEmpty) ...[
              _buildExpenseDetailsSection(reportData, font, fontBold),
            ],
          ];
        },
      ),
    );

    return pdf;
  }

  pw.Widget _buildHeader(ReportData reportData, pw.Font fontBold, pw.ImageProvider? logoImage) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(
              children: [
                // Logo in top left corner
                if (logoImage != null) ...[
                  pw.Container(
                    width: 50,
                    height: 50,
                    child: pw.Image(logoImage),
                  ),
                  pw.SizedBox(width: 16),
                ],
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'EXPENSE TRACKER',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 24,
                        color: PdfColors.deepPurple,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      reportData.title,
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Generated on:',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  DateFormat('MMM dd, yyyy HH:mm').format(DateTime.now()),
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(thickness: 2, color: PdfColors.deepPurple),
      ],
    );
  }

  pw.Widget _buildFooter(pw.Context context, pw.Font font, pw.ImageProvider? logoImage) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(
            children: [
              if (logoImage != null) ...[
                pw.Container(
                  width: 20,
                  height: 20,
                  child: pw.Image(logoImage),
                ),
                pw.SizedBox(width: 8),
              ],
              pw.Text(
                'Generated by Expense Tracker',
                style: pw.TextStyle(
                  font: font,
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          pw.Text(
            'Page ${context.pageNumber}',
            style: pw.TextStyle(
              font: font,
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummarySection(ReportData reportData, pw.Font font, pw.Font fontBold) {
    final totalTransactions = reportData.expenses.length + reportData.incomes.length;
    final totalDays = reportData.endDate.difference(reportData.startDate).inDays.abs();
    final averageExpensePerDay = totalDays > 0 ? reportData.totalExpenses / totalDays : 0.0;
    final averageIncomePerDay = totalDays > 0 ? reportData.totalIncomes / totalDays : 0.0;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'FINANCIAL SUMMARY',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 14,
            color: PdfColors.deepPurple,
          ),
        ),
        pw.SizedBox(height: 10),
        
        // Overview Cards
        pw.Row(
          children: [
            pw.Expanded(
              child: _buildSummaryCard('Total Income', CurrencyFormatterService.formatAmount(reportData.totalIncomes), 
                PdfColors.green, font, fontBold),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _buildSummaryCard('Total Expenses', CurrencyFormatterService.formatAmount(reportData.totalExpenses), 
                PdfColors.red, font, fontBold),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _buildSummaryCard('Net Balance', CurrencyFormatterService.formatAmount(reportData.netBalance), 
                reportData.netBalance >= 0 ? PdfColors.green : PdfColors.red, font, fontBold),
            ),
          ],
        ),
        
        pw.SizedBox(height: 12),
        
        // Additional Statistics
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('Total Transactions', '$totalTransactions', font, fontBold),
              _buildSummaryItem('Income Transactions', '${reportData.incomes.length}', font, fontBold),
              _buildSummaryItem('Expense Transactions', '${reportData.expenses.length}', font, fontBold),
              _buildSummaryItem('Avg Daily Income', CurrencyFormatterService.formatAmount(averageIncomePerDay), font, fontBold),
              _buildSummaryItem('Avg Daily Expense', CurrencyFormatterService.formatAmount(averageExpensePerDay), font, fontBold),
            ],
          ),
        ),
      ],
    );
  }
  
  pw.Widget _buildSummaryCard(String label, String value, PdfColor color, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#F8F9FA'),
        border: pw.Border.all(color: color),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              font: fontBold,
              fontSize: 16,
              color: color,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            label,
            style: pw.TextStyle(
              font: font,
              fontSize: 10,
              color: PdfColors.grey700,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryItem(String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 18,
            color: PdfColors.deepPurple,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          label,
          style: pw.TextStyle(
            font: font,
            fontSize: 10,
            color: PdfColors.grey600,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildExpenseCategorySection(ReportData reportData, pw.Font font, pw.Font fontBold) {
    final sortedCategories = reportData.expenseCategoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
      
    if (sortedCategories.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'EXPENSES BY CATEGORY',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 14,
            color: PdfColors.deepPurple,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(1),
            3: const pw.FlexColumnWidth(1),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [
                _buildTableHeader('Category', fontBold),
                _buildTableHeader('Amount', fontBold),
                _buildTableHeader('Count', fontBold),
                _buildTableHeader('Percentage', fontBold),
              ],
            ),
            // Data rows
            ...sortedCategories.map((entry) {
              final percentage = (entry.value / reportData.totalExpenses * 100);
              final count = reportData.expenseCategoryCount[entry.key] ?? 0;
              
              return pw.TableRow(
                children: [
                  _buildTableCell(entry.key, font),
                  _buildTableCell(CurrencyFormatterService.formatAmount(entry.value), font),
                  _buildTableCell('$count', font),
                  _buildTableCell('${percentage.toStringAsFixed(1)}%', font),
                ],
              );
            }).toList(),
          ],
        ),
      ],
    );
  }
  
  pw.Widget _buildIncomeCategorySection(ReportData reportData, pw.Font font, pw.Font fontBold) {
    final sortedCategories = reportData.incomeCategoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
      
    if (sortedCategories.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'INCOME BY CATEGORY',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 14,
            color: PdfColors.green,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [
                _buildTableHeader('Category', fontBold),
                _buildTableHeader('Amount', fontBold),
                _buildTableHeader('Count', fontBold),
                _buildTableHeader('Percentage', fontBold),
              ],
            ),
            // Data rows
            ...sortedCategories.map((entry) {
              final percentage = (entry.value / reportData.totalIncomes * 100);
              return pw.TableRow(
                children: [
                  _buildTableCell(entry.key, font),
                  _buildTableCell(CurrencyFormatterService.formatAmount(entry.value), font),
                  _buildTableCell('${reportData.incomeCategoryCount[entry.key] ?? 0}', font),
                  _buildTableCell('${percentage.toStringAsFixed(1)}%', font),
                ],
              );
            }).toList(),
          ],
        ),
      ],
    );
  }
  
  pw.Widget _buildIncomeDetailsSection(ReportData reportData, pw.Font font, pw.Font fontBold) {
    if (reportData.incomes.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'INCOME DETAILS',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 14,
            color: PdfColors.green,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [
                _buildTableHeader('Date', fontBold),
                _buildTableHeader('Description', fontBold),
                _buildTableHeader('Category', fontBold),
                _buildTableHeader('Amount', fontBold),
              ],
            ),
            // Data rows
            ...reportData.incomes.map((income) {
              return pw.TableRow(
                children: [
                  _buildTableCell(DateFormat('MMM dd, yyyy').format(income.date), font),
                  _buildTableCell(income.description, font),
                  _buildTableCell(income.category, font),
                  _buildTableCell(CurrencyFormatterService.formatIncomeAmount(income), font),
                ],
              );
            }).toList(),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildExpenseDetailsSection(ReportData reportData, pw.Font font, pw.Font fontBold) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'EXPENSE DETAILS',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 14,
            color: PdfColors.deepPurple,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: {
            0: const pw.FlexColumnWidth(2),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(3),
            3: const pw.FlexColumnWidth(1),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [
                _buildTableHeader('Date', fontBold),
                _buildTableHeader('Category', fontBold),
                _buildTableHeader('Description', fontBold),
                _buildTableHeader('Amount', fontBold),
              ],
            ),
            // Data rows
            ...reportData.expenses.map((expense) {
              return pw.TableRow(
                children: [
                  _buildTableCell(DateFormat('MMM dd, yyyy').format(expense.date), font),
                  _buildTableCell(expense.category, font),
                  _buildTableCell(expense.description, font),
                  _buildTableCell(CurrencyFormatterService.formatExpenseAmount(expense), font),
                ],
              );
            }).toList(),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text, pw.Font fontBold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: fontBold,
          fontSize: 10,
        ),
      ),
    );
  }

  pw.Widget _buildTableCell(String text, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 9,
        ),
      ),
    );
  }

  // Print PDF
  Future<void> printPdf(ReportData reportData) async {
    final pdf = await generatePdfDocument(reportData);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: '${reportData.title}.pdf',
    );
  }

  // Share PDF
  Future<void> sharePdf(ReportData reportData) async {
    try {
      final pdf = await generatePdfDocument(reportData);
      final output = await getTemporaryDirectory();
      final fileName = '${reportData.title.replaceAll(RegExp(r'[^\w\s-]'), '')}.pdf';
      final file = File('${output.path}/$fileName');
      
      await file.writeAsBytes(await pdf.save());
      
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: reportData.title,
        text: 'Expense report generated by Expense Tracker app',
      );
    } catch (e) {
      throw Exception('Failed to share PDF: $e');
    }
  }

  // Save PDF to internal storage Download folder
  Future<String> savePdf(ReportData reportData) async {
    // Generate PDF and filename outside try block for scope access
    final pdf = await generatePdfDocument(reportData);
    final fileName = 'ExpenseReport_${DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now())}.pdf';
    
    if (Platform.isAndroid) {
      // Try to save to Downloads folder first
      try {
        final downloadsPath = '/storage/emulated/0/Download';
        final downloadsDir = Directory(downloadsPath);
        
        if (await downloadsDir.exists()) {
          final file = File('$downloadsPath/$fileName');
          await file.writeAsBytes(await pdf.save());
          
          if (await file.exists()) {
            return 'Internal Storage/Download/$fileName';
          }
        }
      } catch (e) {
        print('Failed to save to Downloads: $e');
      }
      
      // Fallback to external storage (accessible via file manager)
      try {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          final file = File('${externalDir.path}/$fileName');
          await file.writeAsBytes(await pdf.save());
          return 'External Storage/$fileName\n(Accessible via File Manager)';
        }
      } catch (e) {
        print('Failed to save to external storage: $e');
      }
      
      // Final fallback to app documents
      final documentsDir = await getApplicationDocumentsDirectory();
      final file = File('${documentsDir.path}/$fileName');
      await file.writeAsBytes(await pdf.save());
      return 'App Documents/$fileName';
    } else {
      // For non-Android platforms
      final documentsDir = await getApplicationDocumentsDirectory();
      final file = File('${documentsDir.path}/$fileName');
      await file.writeAsBytes(await pdf.save());
      return 'Documents/$fileName';
    }
  }

  // Get predefined date ranges
  static List<DateRangeOption> getPredefinedRanges() {
    final now = DateTime.now();
    
    return [
      DateRangeOption(
        title: 'This Week',
        startDate: now.subtract(Duration(days: now.weekday - 1)),
        endDate: now,
      ),
      DateRangeOption(
        title: 'Last Week',
        startDate: now.subtract(Duration(days: now.weekday + 6)),
        endDate: now.subtract(Duration(days: now.weekday)),
      ),
      DateRangeOption(
        title: 'This Month',
        startDate: DateTime(now.year, now.month, 1),
        endDate: now,
      ),
      DateRangeOption(
        title: 'Last Month',
        startDate: DateTime(now.year, now.month - 1, 1),
        endDate: DateTime(now.year, now.month, 0),
      ),
      DateRangeOption(
        title: 'Last 30 Days',
        startDate: now.subtract(const Duration(days: 30)),
        endDate: now,
      ),
      DateRangeOption(
        title: 'This Year',
        startDate: DateTime(now.year, 1, 1),
        endDate: now,
      ),
      DateRangeOption(
        title: 'Last Year',
        startDate: DateTime(now.year - 1, 1, 1),
        endDate: DateTime(now.year - 1, 12, 31),
      ),
    ];
  }

  pw.Widget _buildAIInsightsSection(MonthlyInsights insights, pw.Font font, pw.Font fontBold) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'AI FINANCIAL INSIGHTS',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 14,
            color: PdfColors.deepPurple,
          ),
        ),
        pw.SizedBox(height: 10),
        
        // Overall Analysis
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#F8F9FA'),
            border: pw.Border.all(color: PdfColors.deepPurple),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  pw.Text(
                    'Monthly Analysis',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 12,
                      color: PdfColors.deepPurple,
                    ),
                  ),
                  pw.Spacer(),
                  pw.Text(
                    'Change: ${insights.totalPercentageChange > 0 ? '+' : ''}${insights.totalPercentageChange.toStringAsFixed(1)}%',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 10,
                      color: insights.totalPercentageChange > 0 ? PdfColors.red : PdfColors.green,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                insights.overallInsight,
                style: pw.TextStyle(
                  font: font,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        
        pw.SizedBox(height: 12),
        
        // AI Generated Advice
        if (insights.isAIConfigured) ...[
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F3F4F6'),
              border: pw.Border.all(color: PdfColors.deepPurple),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  children: [
                    pw.Text(
                      'AI Financial Advisor',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 12,
                        color: PdfColors.deepPurple,
                      ),
                    ),
                    pw.Spacer(),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.deepPurple,
                        borderRadius: pw.BorderRadius.circular(8),
                      ),
                      child: pw.Text(
                        'AI POWERED',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 8,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  insights.aiGeneratedAdvice,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Generated by AI • Personalized for you',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 8,
                    color: PdfColors.grey600,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FEF3C7'),
              border: pw.Border.all(color: PdfColors.orange),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Smart Analysis Setup',
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 12,
                    color: PdfColors.orange,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Configure OpenAI or Gemini API to get personalized AI financial advice in your reports.',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class DateRangeOption {
  final String title;
  final DateTime startDate;
  final DateTime endDate;

  DateRangeOption({
    required this.title,
    required this.startDate,
    required this.endDate,
  });
}

class MultiCurrencyReportData {
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final MultiCurrencyData multiCurrencyData;

  MultiCurrencyReportData({
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.multiCurrencyData,
  });
}

extension MultiCurrencyPdfService on PdfService {
  // Generate multi-currency PDF document
  Future<pw.Document> generateMultiCurrencyPdfDocument(MultiCurrencyReportData reportData) async {
    final doc = pw.Document();
    
    // Load fonts
    final font = await PdfGoogleFonts.robotoRegular();
    final fontBold = await PdfGoogleFonts.robotoBold();

    // Add AI insights if applicable
    MonthlyInsights? monthlyInsights;
    if (_isCurrentMonthReport(reportData.startDate, reportData.endDate)) {
      try {
        monthlyInsights = await _aiAnalysisService.generateMonthlyInsights();
      } catch (e) {
        print('Error generating AI insights: $e');
      }
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildMultiCurrencyHeader(reportData),
            pw.SizedBox(height: 20),
            _buildMultiCurrencySummary(reportData, font, fontBold),
            pw.SizedBox(height: 20),
            ..._buildCurrencySections(reportData, font, fontBold),
            if (monthlyInsights != null) ...[
              pw.SizedBox(height: 20),
              _buildAIInsightsSection(monthlyInsights, font, fontBold),
            ],
          ];
        },
      ),
    );

    return doc;
  }

  // Build multi-currency header
  pw.Widget _buildMultiCurrencyHeader(MultiCurrencyReportData reportData) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue50,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            reportData.title,
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${DateFormat('MMM dd, yyyy').format(reportData.startDate)} - ${DateFormat('MMM dd, yyyy').format(reportData.endDate)}',
            style: pw.TextStyle(
              fontSize: 14,
              color: PdfColors.blue700,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Multi-Currency Financial Report',
            style: pw.TextStyle(
              fontSize: 16,
              color: PdfColors.blue800,
            ),
          ),
        ],
      ),
    );
  }

  // Build multi-currency summary
  pw.Widget _buildMultiCurrencySummary(MultiCurrencyReportData reportData, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Summary',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem(
                'Total Currencies',
                '${reportData.multiCurrencyData.currencyCount}',
                font,
                fontBold,
              ),
              _buildSummaryItem(
                'Multi-Currency',
                reportData.multiCurrencyData.isMultiCurrency ? 'Yes' : 'No',
                font,
                fontBold,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Build currency sections
  List<pw.Widget> _buildCurrencySections(MultiCurrencyReportData reportData, pw.Font font, pw.Font fontBold) {
    final sections = <pw.Widget>[];
    
    for (final currencyCode in reportData.multiCurrencyData.getCurrenciesSortedByBalance()) {
      final summary = reportData.multiCurrencyData.getCurrencySummary(currencyCode)!;
      sections.add(_buildCurrencySection(currencyCode, summary, reportData, font, fontBold));
      sections.add(pw.SizedBox(height: 20));
    }
    
    return sections;
  }

  // Build individual currency section
  pw.Widget _buildCurrencySection(String currencyCode, CurrencySummary summary, MultiCurrencyReportData reportData, pw.Font font, pw.Font fontBold) {
    final currency = CurrencyData.getCurrencyByCode(currencyCode);
    
    return pw.Container(
      width: double.infinity,
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Currency Header
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(8),
                topRight: pw.Radius.circular(8),
              ),
            ),
            child: pw.Row(
              children: [
                pw.Text(
                  '${currency?.flag ?? '🏦'} $currencyCode',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.Spacer(),
                pw.Text(
                  'Balance: ${summary.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(summary.netBalance, currencyCode: currencyCode)}',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: summary.netBalance >= 0 ? PdfColors.green : PdfColors.red,
                  ),
                ),
              ],
            ),
          ),
          
          // Currency Summary Cards
          pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  'Income',
                  CurrencyFormatterService.formatAmount(summary.totalIncome, currencyCode: currencyCode),
                  font,
                  fontBold,
                ),
                _buildSummaryItem(
                  'Expenses',
                  CurrencyFormatterService.formatAmount(summary.totalExpenses, currencyCode: currencyCode),
                  font,
                  fontBold,
                ),
                _buildSummaryItem(
                  'Net Balance',
                  '${summary.netBalance >= 0 ? '+' : ''}${CurrencyFormatterService.formatAmount(summary.netBalance, currencyCode: currencyCode)}',
                  font,
                  fontBold,
                ),
              ],
            ),
          ),
          
          // Income Categories
          if (summary.incomeCategoryTotals.isNotEmpty) ...[
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 16),
              child: pw.Text(
                'Income Categories',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            _buildCategoryTable(summary.incomeCategoryTotals, currencyCode, true),
            pw.SizedBox(height: 16),
          ],
          
          // Expense Categories
          if (summary.expenseCategoryTotals.isNotEmpty) ...[
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 16),
              child: pw.Text(
                'Expense Categories',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.red,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            _buildCategoryTable(summary.expenseCategoryTotals, currencyCode, false),
            pw.SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  // Build category table
  pw.Widget _buildCategoryTable(Map<String, double> categoryTotals, String currencyCode, bool isIncome) {
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: isIncome ? PdfColors.green100 : PdfColors.red100,
          ),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(
                'Category',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(
                'Amount',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        ...sortedCategories.map((entry) {
          return pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(
                  entry.key,
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(
                  CurrencyFormatterService.formatAmount(entry.value, currencyCode: currencyCode),
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: isIncome ? PdfColors.green : PdfColors.red,
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  // Check if report is for current month
  bool _isCurrentMonthReport(DateTime startDate, DateTime endDate) {
    final now = DateTime.now();
    final currentMonthStart = DateTime(now.year, now.month, 1);
    final currentMonthEnd = DateTime(now.year, now.month + 1, 0);
    
    return startDate.isAtSameMomentAs(currentMonthStart) && 
           endDate.isAtSameMomentAs(currentMonthEnd);
  }

  // Print multi-currency report
  Future<void> printMultiCurrencyReport(MultiCurrencyReportData reportData) async {
    try {
      final doc = await generateMultiCurrencyPdfDocument(reportData);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save(),
        name: 'Multi-Currency_Financial_Report_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf',
      );
    } catch (e) {
      print('Error printing multi-currency report: $e');
      rethrow;
    }
  }

  // Share multi-currency report
  Future<void> shareMultiCurrencyReport(MultiCurrencyReportData reportData) async {
    try {
      final doc = await generateMultiCurrencyPdfDocument(reportData);
      final bytes = await doc.save();
      
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/Multi-Currency_Financial_Report_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf');
      await file.writeAsBytes(bytes);
      
      await Share.shareXFiles([XFile(file.path)], text: 'Multi-Currency Financial Report');
    } catch (e) {
      print('Error sharing multi-currency report: $e');
      rethrow;
    }
  }

  // Save multi-currency report
  Future<void> saveMultiCurrencyReport(MultiCurrencyReportData reportData) async {
    try {
      // Request storage permission
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw Exception('Storage permission denied');
      }

      final doc = await generateMultiCurrencyPdfDocument(reportData);
      final bytes = await doc.save();
      
      final directory = await getExternalStorageDirectory();
      if (directory == null) {
        throw Exception('External storage not available');
      }
      
      final downloadsPath = Directory('${directory.path}/Download');
      if (!await downloadsPath.exists()) {
        await downloadsPath.create(recursive: true);
      }
      
      final fileName = 'Multi-Currency_Financial_Report_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf';
      final file = File('${downloadsPath.path}/$fileName');
      await file.writeAsBytes(bytes);
      
      print('Multi-currency report saved to: ${file.path}');
    } catch (e) {
      print('Error saving multi-currency report: $e');
      rethrow;
    }
  }
}
