import 'package:flutter/foundation.dart';

@immutable
class DailyEarningsItem {
  final String date;
  final int earningsMinor;
  final int shiftsCount;

  const DailyEarningsItem({
    required this.date,
    required this.earningsMinor,
    required this.shiftsCount,
  });

  double get earningsRupees => earningsMinor / 100.0;

  factory DailyEarningsItem.fromJson(Map<String, dynamic> json) {
    return DailyEarningsItem(
      date: json['date'] as String? ?? '',
      earningsMinor: (json['earningsMinor'] as num?)?.toInt() ?? 0,
      shiftsCount: (json['shiftsCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'earningsMinor': earningsMinor,
    'shiftsCount': shiftsCount,
  };
}

@immutable
class CategoryEarningsItem {
  final String categoryCode;
  final String categoryName;
  final int earningsMinor;
  final int completedShiftsCount;
  final double percentage;

  const CategoryEarningsItem({
    required this.categoryCode,
    required this.categoryName,
    required this.earningsMinor,
    required this.completedShiftsCount,
    required this.percentage,
  });

  double get earningsRupees => earningsMinor / 100.0;

  static String resolveCategoryLabel(String code, [String? fallbackName]) {
    switch (code.toUpperCase()) {
      case 'HOUSE_MAID':
        return 'House Cleaning';
      case 'COOK':
        return 'Cooking & Meal Prep';
      case 'DRIVER':
        return 'Family Driver';
      case 'BABYSITTER':
        return 'Child Supervision';
      case 'ELDERLY_CARE_HELPER':
        return 'Elderly Care';
      case 'CLEANING_HELPER':
        return 'Cleaning Helper';
      default:
        return fallbackName?.isNotEmpty == true ? fallbackName! : code;
    }
  }

  String get displayLabel => resolveCategoryLabel(categoryCode, categoryName);

  factory CategoryEarningsItem.fromJson(Map<String, dynamic> json) {
    final code = json['categoryCode'] as String? ?? '';
    final name = json['categoryName'] as String? ?? '';
    return CategoryEarningsItem(
      categoryCode: code,
      categoryName: name.isNotEmpty ? name : resolveCategoryLabel(code),
      earningsMinor: (json['earningsMinor'] as num?)?.toInt() ?? 0,
      completedShiftsCount: (json['completedShiftsCount'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'categoryCode': categoryCode,
    'categoryName': categoryName,
    'earningsMinor': earningsMinor,
    'completedShiftsCount': completedShiftsCount,
    'percentage': percentage,
  };
}

@immutable
class WalletAnalyticsResponse {
  final String period; // THIS_WEEK, THIS_MONTH, LAST_MONTH, ALL_TIME, CUSTOM
  final String from;
  final String to;
  final String currency;
  final int totalEarningsMinor;
  final int completedShiftsCount;
  final List<DailyEarningsItem> dailyEarnings;
  final List<CategoryEarningsItem> categoryBreakdown;

  const WalletAnalyticsResponse({
    this.period = 'THIS_MONTH',
    this.from = '',
    this.to = '',
    this.currency = 'INR',
    this.totalEarningsMinor = 0,
    this.completedShiftsCount = 0,
    this.dailyEarnings = const [],
    this.categoryBreakdown = const [],
  });

  double get totalEarningsRupees => totalEarningsMinor / 100.0;

  factory WalletAnalyticsResponse.fromJson(Map<String, dynamic> json) {
    return WalletAnalyticsResponse(
      period: json['period'] as String? ?? 'THIS_MONTH',
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      currency: json['currency'] as String? ?? 'INR',
      totalEarningsMinor: (json['totalEarningsMinor'] as num?)?.toInt() ?? 0,
      completedShiftsCount: (json['completedShiftsCount'] as num?)?.toInt() ?? 0,
      dailyEarnings: (json['dailyEarnings'] as List<dynamic>?)
              ?.map((e) => DailyEarningsItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      categoryBreakdown: (json['categoryBreakdown'] as List<dynamic>?)
              ?.map((e) => CategoryEarningsItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'period': period,
    'from': from,
    'to': to,
    'currency': currency,
    'totalEarningsMinor': totalEarningsMinor,
    'completedShiftsCount': completedShiftsCount,
    'dailyEarnings': dailyEarnings.map((e) => e.toJson()).toList(),
    'categoryBreakdown': categoryBreakdown.map((e) => e.toJson()).toList(),
  };
}

