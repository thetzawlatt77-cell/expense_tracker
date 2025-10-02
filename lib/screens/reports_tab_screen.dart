import 'package:flutter/material.dart';
import 'package:expense_tracker/screens/reports_screen.dart';
import 'package:expense_tracker/services/dashboard_service.dart';
import 'package:expense_tracker/models/multi_currency_data.dart';
import 'package:expense_tracker/models/currency.dart';

class ReportsTabScreen extends StatefulWidget {
  const ReportsTabScreen({super.key});

  @override
  State<ReportsTabScreen> createState() => _ReportsTabScreenState();
}

class _ReportsTabScreenState extends State<ReportsTabScreen> {
  final DashboardService _dashboardService = DashboardService();
  List<String> _currencies = [];
  String? _selectedCurrency;

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildSimpleAppBar(),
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

          // Initialize selected currency if currencies changed
          if (_currencies != currencies) {
            _currencies = currencies;
            // Only set default currency if no currency is selected or if the selected currency is not in the new list
            if (_selectedCurrency == null || !currencies.contains(_selectedCurrency)) {
              _selectedCurrency = currencies.isNotEmpty ? currencies[0] : null;
            }
          }

          return _buildMainContent(currencies);
        },
      ),
    );
  }

  Widget _buildMainContent(List<String> currencies) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCurrencyChipSelector(currencies),
        Expanded(
          child: _selectedCurrency != null
              ? ReportsScreen(
                  key: ValueKey(_selectedCurrency),
                  selectedCurrency: _selectedCurrency,
                )
              : const Center(
                  child: Text('Please select a currency'),
                ),
        ),
      ],
    );
  }

  PreferredSizeWidget _buildSimpleAppBar() {
    return AppBar(
      title: const Text(
        'Reports',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
      ),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 0,
    );
  }

  Widget _buildCurrencyChipSelector(List<String> currencies) {
    // Define colors for different currencies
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

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Currency',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: currencies.asMap().entries.map((entry) {
              final index = entry.key;
              final currencyCode = entry.value;
              final currency = CurrencyData.getCurrencyByCode(currencyCode);
              final isSelected = _selectedCurrency == currencyCode;
              final color = colors[index % colors.length];
              
              return _buildCurrencyChip(
                currencyCode,
                currency?.flag ?? '🏦',
                isSelected,
                color,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyChip(String currencyCode, String flag, bool isSelected, Color color) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCurrency = currencyCode;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              flag,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(width: 8),
            Text(
              currencyCode,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isSelected ? color : Colors.grey[700],
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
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


  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 64, color: Colors.grey[400]),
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
            'Add some transactions to generate reports',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

