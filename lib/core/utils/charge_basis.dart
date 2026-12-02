import 'package:flutter/foundation.dart';

/// Canonical charge basis / payment frequency aligned with the SevaNest backend
/// `ReferenceDataView.budgetPeriods` / `PricingGuidanceResponse.period` enum.
enum ChargeBasis {
  daily(
    apiValue: 'DAY',
    label: 'Daily',
    cadenceLabel: 'Per Day',
    shortUnit: '/ day',
    longUnit: 'per day',
    expectedLabel: 'Expected Daily Charge',
    rateTitle: 'Daily Rate',
    exampleHint: 'e.g. 600',
  ),
  hourly(
    apiValue: 'HOUR',
    label: 'Hourly',
    cadenceLabel: 'Per Hour',
    shortUnit: '/ hr',
    longUnit: 'per hour',
    expectedLabel: 'Expected Hourly Charge',
    rateTitle: 'Hourly Rate',
    exampleHint: 'e.g. 150',
  ),
  monthly(
    apiValue: 'MONTH',
    label: 'Monthly',
    cadenceLabel: 'Per Month',
    shortUnit: '/ mo',
    longUnit: 'per month',
    expectedLabel: 'Expected Monthly Salary',
    rateTitle: 'Monthly Retainer',
    exampleHint: 'e.g. 18000',
  ),
  oneTime(
    apiValue: 'ONE_TIME',
    label: 'One-Time',
    cadenceLabel: 'One-Time',
    shortUnit: 'fixed',
    longUnit: 'one-time',
    expectedLabel: 'Expected Charge',
    rateTitle: 'Fixed Fee',
    exampleHint: 'e.g. 800',
  );

  const ChargeBasis({
    required this.apiValue,
    required this.label,
    required this.cadenceLabel,
    required this.shortUnit,
    required this.longUnit,
    required this.expectedLabel,
    required this.rateTitle,
    required this.exampleHint,
  });

  /// Canonical backend period token (`DAY`, `HOUR`, `MONTH`, `ONE_TIME`).
  final String apiValue;

  /// Human-readable basis label shown in selectors (`Daily`, `Hourly`, `Monthly`).
  final String label;

  /// Legacy draft cadence label kept compatible with existing onboarding drafts.
  final String cadenceLabel;

  /// Short suffix unit (`'/ day'`, `'/ hr'`, `'/ mo'`, `'fixed'`).
  final String shortUnit;

  /// Long period phrase (`'per day'`, `'per hour'`, `'per month'`, `'one-time'`).
  final String longUnit;

  /// Field/profile heading label for worker charges.
  final String expectedLabel;

  /// Booking/job rate card title (`'Daily Rate'`, `'Hourly Rate'`, `'Monthly Retainer'`).
  final String rateTitle;

  /// Example amount placeholder tailored to the selected basis.
  final String exampleHint;

  /// Ordered worker-selectable charge bases during registration and profile edit.
  static const List<ChargeBasis> workerSelectable = <ChargeBasis>[
    ChargeBasis.daily,
    ChargeBasis.hourly,
    ChargeBasis.monthly,
  ];

  /// Upper sanity cap in whole rupees to catch obvious input typos.
  static const int maxReasonableRupees = 500000;

  /// Parses canonical API tokens, display labels, or legacy cadence strings.
  ///
  /// Returns `null` when [raw] is null, empty, or unrecognized so callers never
  /// silently default to an assumed frequency such as monthly.
  static ChargeBasis? tryParse(Object? raw) {
    if (raw == null) return null;
    final normalized = raw
        .toString()
        .trim()
        .toUpperCase()
        .replaceAll('-', '_')
        .replaceAll(RegExp(r'\s+'), '_');
    if (normalized.isEmpty) return null;

    switch (normalized) {
      case 'DAY':
      case 'DAILY':
      case 'PER_DAY':
      case '/DAY':
      case '/_DAY':
        return ChargeBasis.daily;
      case 'HOUR':
      case 'HOURLY':
      case 'PER_HOUR':
      case '/HR':
      case '/_HR':
      case '/HOUR':
      case '/_HOUR':
        return ChargeBasis.hourly;
      case 'MONTH':
      case 'MONTHLY':
      case 'PER_MONTH':
      case '/MO':
      case '/_MO':
      case '/MONTH':
      case '/_MONTH':
        return ChargeBasis.monthly;
      case 'ONE_TIME':
      case 'ONETIME':
      case 'FIXED':
        return ChargeBasis.oneTime;
      default:
        return null;
    }
  }

  /// Extracts a period token from JSON using documented and defensive aliases.
  static ChargeBasis? fromJson(Map<String, dynamic> json) {
    return tryParse(
      json['salaryPeriod'] ??
          json['expectedSalaryPeriod'] ??
          json['chargeBasis'] ??
          json['budgetPeriod'] ??
          json['ratePeriod'] ??
          json['salaryCadence'],
    );
  }

  /// Parses a whole-rupee positive integer amount from raw user input.
  ///
  /// Rejects decimals (`500.50`), zero/negative numbers, and embedded non-digits
  /// instead of stripping punctuation and gluing digits (`500.50` -> `50050`).
  static int? parsePositiveRupeeAmount(String raw) {
    final normalized = raw
        .trim()
        .replaceAll('₹', '')
        .replaceAll(',', '')
        .trim();
    if (normalized.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(normalized)) return null;
    final parsed = int.tryParse(normalized);
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  /// Validates the selected [basis] and raw charge [rawAmount].
  @visibleForTesting
  static ({String? basisError, String? amountError}) validateSelectionAndAmount({
    required ChargeBasis? basis,
    required String rawAmount,
  }) {
    String? basisError;
    if (basis == null) {
      basisError = 'Select Daily, Hourly, or Monthly basis';
    }

    final amountError = validateAmount(basis: basis, rawAmount: rawAmount);
    return (basisError: basisError, amountError: amountError);
  }

  /// Validates raw charge [rawAmount] cleanly without corrupting decimals.
  static String? validateAmount({
    required ChargeBasis? basis,
    required String rawAmount,
  }) {
    final cleaned = rawAmount
        .trim()
        .replaceAll('₹', '')
        .replaceAll(',', '')
        .trim();
    if (cleaned.isEmpty) {
      return basis == null
          ? 'Enter your expected charge'
          : 'Enter your ${basis.label.toLowerCase()} charge';
    }
    if (cleaned.contains('.')) {
      return 'Enter a whole rupee amount without decimals';
    }
    final parsed = parsePositiveRupeeAmount(cleaned);
    if (parsed == null) {
      return 'Enter a valid positive amount in ₹';
    }
    if (parsed > maxReasonableRupees) {
      return 'Amount exceeds ₹$maxReasonableRupees limit. Please verify.';
    }
    return null;
  }

  /// Formats a rupee charge cleanly with its unit when [basis] is known.
  ///
  /// When [basis] is `null`, returns `'₹<amount>'` without guessing a period.
  static String formatAmount({
    required int amount,
    required ChargeBasis? basis,
  }) {
    if (amount <= 0) return 'Not specified';
    if (basis == null) return '₹$amount';
    return '₹$amount ${basis.shortUnit}';
  }
}

