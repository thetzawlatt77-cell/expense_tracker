import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/income.dart';
import 'package:expense_tracker/services/user_profile_service.dart';

class CurrencyFormatterService {
  static final UserProfileService _userProfileService = UserProfileService();
  static Currency? _userDefaultCurrency;
  
  // Cache the user's default currency
  static Future<void> _loadUserDefaultCurrency() async {
    if (_userDefaultCurrency == null) {
      _userDefaultCurrency = await _userProfileService.getDefaultCurrency();
    }
  }

  // Format amount with currency symbol
  static String formatAmount(double amount, {String? currencyCode}) {
    final currency = currencyCode != null 
        ? CurrencyData.getCurrencyByCode(currencyCode) 
        : _userDefaultCurrency ?? CurrencyData.defaultCurrency;
    
    return '${currency?.symbol ?? CurrencyData.defaultCurrency.symbol}${amount.toStringAsFixed(2)}';
  }

  // Format amount with currency symbol and sign (for income/expense display)
  static String formatAmountWithSign(double amount, {String? currencyCode, bool isIncome = false}) {
    final currency = currencyCode != null 
        ? CurrencyData.getCurrencyByCode(currencyCode) 
        : _userDefaultCurrency ?? CurrencyData.defaultCurrency;
    
    final sign = isIncome ? '+' : '-';
    return '$sign${currency?.symbol ?? CurrencyData.defaultCurrency.symbol}${amount.toStringAsFixed(2)}';
  }

  // Format amount for transaction list (compact format)
  static String formatAmountCompact(double amount, {String? currencyCode}) {
    final currency = currencyCode != null 
        ? CurrencyData.getCurrencyByCode(currencyCode) 
        : _userDefaultCurrency ?? CurrencyData.defaultCurrency;
    
    final symbol = currency?.symbol ?? CurrencyData.defaultCurrency.symbol;
    
    // For compact display, show whole numbers for large amounts
    if (amount >= 1000) {
      return '$symbol${amount.toStringAsFixed(0)}';
    }
    return '$symbol${amount.toStringAsFixed(2)}';
  }

  // Format amount with sign for compact display
  static String formatAmountCompactWithSign(double amount, {String? currencyCode, bool isIncome = false}) {
    final currency = currencyCode != null 
        ? CurrencyData.getCurrencyByCode(currencyCode) 
        : _userDefaultCurrency ?? CurrencyData.defaultCurrency;
    
    final sign = isIncome ? '+' : '-';
    final symbol = currency?.symbol ?? CurrencyData.defaultCurrency.symbol;
    
    // For compact display, show whole numbers for large amounts
    if (amount >= 1000) {
      return '$sign$symbol${amount.toStringAsFixed(0)}';
    }
    return '$sign$symbol${amount.toStringAsFixed(2)}';
  }

  // Format expense amount
  static String formatExpenseAmount(Expense expense) {
    return formatAmountWithSign(expense.amount, currencyCode: expense.currency, isIncome: false);
  }

  // Format income amount
  static String formatIncomeAmount(Income income) {
    return formatAmountWithSign(income.amount, currencyCode: income.currency, isIncome: true);
  }

  // Format expense amount compact
  static String formatExpenseAmountCompact(Expense expense) {
    return formatAmountCompactWithSign(expense.amount, currencyCode: expense.currency, isIncome: false);
  }

  // Format income amount compact
  static String formatIncomeAmountCompact(Income income) {
    return formatAmountCompactWithSign(income.amount, currencyCode: income.currency, isIncome: true);
  }

  // Initialize the service (call this when app starts)
  static Future<void> initialize() async {
    await _loadUserDefaultCurrency();
  }

  // Get user's default currency
  static Currency getDefaultCurrency() {
    return _userDefaultCurrency ?? CurrencyData.defaultCurrency;
  }

  // Update user's default currency
  static void updateDefaultCurrency(Currency currency) {
    _userDefaultCurrency = currency;
  }
}
