import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:expense_tracker/models/currency.dart';

class Income {
  final String? id;
  final String userId;
  final double amount;
  final String category;
  final DateTime date;
  final String description;
  final String currency; // Currency code (e.g., 'USD', 'EUR')
  final DateTime createdAt;
  final DateTime updatedAt;

  Income({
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

  // Convert Income to Map for Firestore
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

  // Create Income from Firestore document
  factory Income.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return Income(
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

  // Create a copy of this income with some modified fields
  Income copyWith({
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
    return Income(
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
    return 'Income(id: $id, amount: $amount, category: $category, date: $date, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Income && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// Predefined income categories
class IncomeCategories {
  static const List<String> categories = [
    'Salary',
    'Freelance',
    'Business',
    'Investments',
    'Rental Income',
    'Dividends',
    'Interest',
    'Bonus',
    'Commission',
    'Gifts',
    'Side Hustle',
    'Other',
  ];

  static const Map<String, IconData> categoryIcons = {
    'Salary': Icons.work,
    'Freelance': Icons.laptop_mac,
    'Business': Icons.business_center,
    'Investments': Icons.trending_up,
    'Rental Income': Icons.home,
    'Dividends': Icons.account_balance,
    'Interest': Icons.savings,
    'Bonus': Icons.card_giftcard,
    'Commission': Icons.percent,
    'Gifts': Icons.redeem,
    'Side Hustle': Icons.handyman,
    'Other': Icons.more_horiz,
  };

  static const Map<String, Color> categoryColors = {
    'Salary': Colors.blue,
    'Freelance': Colors.purple,
    'Business': Colors.indigo,
    'Investments': Colors.green,
    'Rental Income': Colors.orange,
    'Dividends': Colors.teal,
    'Interest': Colors.cyan,
    'Bonus': Colors.amber,
    'Commission': Colors.deepOrange,
    'Gifts': Colors.pink,
    'Side Hustle': Colors.brown,
    'Other': Colors.grey,
  };
}
