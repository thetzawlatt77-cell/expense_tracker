import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:expense_tracker/models/currency.dart';

class Expense {
  final String? id;
  final String userId;
  final double amount;
  final String category;
  final DateTime date;
  final String description;
  final String currency; // Currency code (e.g., 'USD', 'EUR')
  final DateTime createdAt;
  final DateTime updatedAt;

  Expense({
    this.id,
    required this.userId,
    required this.amount,
    required this.category,
    required this.date,
    required this.description,
    String? currency,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : currency = currency ?? CurrencyData.defaultCurrency.code,
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  // Convert Expense to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'amount': amount,
      'category': category,
      'date': Timestamp.fromDate(date),
      'description': description,
      'currency': currency,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Create Expense from Firestore document
  factory Expense.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return Expense(
      id: doc.id,
      userId: data['userId'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      category: data['category'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      description: data['description'] ?? '',
      currency: data['currency'] ?? CurrencyData.defaultCurrency.code,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  // Create a copy of this expense with some modified fields
  Expense copyWith({
    String? id,
    String? userId,
    double? amount,
    String? category,
    DateTime? date,
    String? description,
    String? currency,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      description: description ?? this.description,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'Expense(id: $id, amount: $amount, category: $category, date: $date, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Expense && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// Predefined expense categories
class ExpenseCategories {
  static const List<String> categories = [
    'Food & Dining',
    'Transportation',
    'Shopping',
    'Entertainment',
    'Bills & Utilities',
    'Healthcare',
    'Travel',
    'Education',
    'Business',
    'Personal Care',
    'Gifts & Donations',
    'Other',
  ];

  static const Map<String, IconData> categoryIcons = {
    'Food & Dining': Icons.restaurant,
    'Transportation': Icons.directions_car,
    'Shopping': Icons.shopping_bag,
    'Entertainment': Icons.movie,
    'Bills & Utilities': Icons.receipt_long,
    'Healthcare': Icons.local_hospital,
    'Travel': Icons.flight,
    'Education': Icons.school,
    'Business': Icons.business_center,
    'Personal Care': Icons.spa,
    'Gifts & Donations': Icons.card_giftcard,
    'Other': Icons.more_horiz,
  };

  static const Map<String, Color> categoryColors = {
    'Food & Dining': Colors.orange,
    'Transportation': Colors.blue,
    'Shopping': Colors.pink,
    'Entertainment': Colors.purple,
    'Bills & Utilities': Colors.red,
    'Healthcare': Colors.green,
    'Travel': Colors.teal,
    'Education': Colors.indigo,
    'Business': Colors.brown,
    'Personal Care': Colors.cyan,
    'Gifts & Donations': Colors.amber,
    'Other': Colors.grey,
  };
}
