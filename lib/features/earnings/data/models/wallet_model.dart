import 'package:flutter/foundation.dart';

@immutable
class BankAccountModel {
  final String accountHolderName;
  final String bankName;
  final String accountNumber;
  final String maskedAccountNumber;
  final String ifscCode;
  final String branchName;
  final String accountType;
  final bool isVerified;
  final String verifiedAt;

  const BankAccountModel({
    this.accountHolderName = 'Ananya Sharma',
    this.bankName = 'State Bank of India',
    this.accountNumber = '123456789012',
    this.maskedAccountNumber = '••••••••9012',
    this.ifscCode = 'SBIN0004210',
    this.branchName = 'Gachibowli, Hyderabad',
    this.accountType = 'Savings',
    this.isVerified = true,
    this.verifiedAt = 'Verified via Penny-Drop (₹1.00)',
  });

  factory BankAccountModel.fromJson(Map<String, dynamic> json) {
    return BankAccountModel(
      accountHolderName: json['accountHolderName'] as String? ?? 'Ananya Sharma',
      bankName: json['bankName'] as String? ?? 'State Bank of India',
      accountNumber: json['accountNumber'] as String? ?? '123456789012',
      maskedAccountNumber: json['maskedAccountNumber'] as String? ?? '••••••••9012',
      ifscCode: json['ifscCode'] as String? ?? 'SBIN0004210',
      branchName: json['branchName'] as String? ?? 'Gachibowli, Hyderabad',
      accountType: json['accountType'] as String? ?? 'Savings',
      isVerified: json['isVerified'] as bool? ?? true,
      verifiedAt: json['verifiedAt'] as String? ?? 'Verified via Penny-Drop (₹1.00)',
    );
  }

  Map<String, dynamic> toJson() => {
    'accountHolderName': accountHolderName,
    'bankName': bankName,
    'accountNumber': accountNumber,
    'maskedAccountNumber': maskedAccountNumber,
    'ifscCode': ifscCode,
    'branchName': branchName,
    'accountType': accountType,
    'isVerified': isVerified,
    'verifiedAt': verifiedAt,
  };

  BankAccountModel copyWith({
    String? accountHolderName,
    String? bankName,
    String? accountNumber,
    String? maskedAccountNumber,
    String? ifscCode,
    String? branchName,
    String? accountType,
    bool? isVerified,
    String? verifiedAt,
  }) {
    return BankAccountModel(
      accountHolderName: accountHolderName ?? this.accountHolderName,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      maskedAccountNumber: maskedAccountNumber ?? this.maskedAccountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      branchName: branchName ?? this.branchName,
      accountType: accountType ?? this.accountType,
      isVerified: isVerified ?? this.isVerified,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }
}

@immutable
class WalletTransactionModel {
  final String id;
  final String type; // 'earning' | 'withdrawal'
  final String title;
  final String subtitle;
  final double amount;
  final String date;
  final int timestamp;
  final String status; // 'completed' | 'pending' | 'processing' | 'failed'
  final String category; // 'cook' | 'cleaning' | 'care' | 'driver' | 'payout' | 'bonus'
  final String? bookingReference;
  final String? householdName;
  final String? locality;

  const WalletTransactionModel({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.timestamp,
    required this.status,
    required this.category,
    this.bookingReference,
    this.householdName,
    this.locality,
  });

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    return WalletTransactionModel(
      id: json['id'] as String,
      type: json['type'] as String? ?? 'earning',
      title: json['title'] as String? ?? 'Shift Completed',
      subtitle: json['subtitle'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] as String? ?? 'Today',
      timestamp: json['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      status: json['status'] as String? ?? 'completed',
      category: json['category'] as String? ?? 'cook',
      bookingReference: json['bookingReference'] as String?,
      householdName: json['householdName'] as String?,
      locality: json['locality'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'subtitle': subtitle,
    'amount': amount,
    'date': date,
    'timestamp': timestamp,
    'status': status,
    'category': category,
    'bookingReference': bookingReference,
    'householdName': householdName,
    'locality': locality,
  };
}

@immutable
class PayoutRecordModel {
  final String id;
  final double amount;
  final String requestedAt;
  final int timestamp;
  final String bankName;
  final String accountMasked;
  final String status; // 'completed' | 'processing'
  final String estimatedArrival;
  final String referenceNumber;

  const PayoutRecordModel({
    required this.id,
    required this.amount,
    required this.requestedAt,
    required this.timestamp,
    required this.bankName,
    required this.accountMasked,
    required this.status,
    required this.estimatedArrival,
    required this.referenceNumber,
  });

  factory PayoutRecordModel.fromJson(Map<String, dynamic> json) {
    return PayoutRecordModel(
      id: json['id'] as String,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      requestedAt: json['requestedAt'] as String? ?? 'Today',
      timestamp: json['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      bankName: json['bankName'] as String? ?? 'State Bank of India',
      accountMasked: json['accountMasked'] as String? ?? '••••••••9012',
      status: json['status'] as String? ?? 'completed',
      estimatedArrival: json['estimatedArrival'] as String? ?? 'Instant (< 60s)',
      referenceNumber: json['referenceNumber'] as String? ?? 'SN-PAY-8921',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'requestedAt': requestedAt,
    'timestamp': timestamp,
    'bankName': bankName,
    'accountMasked': accountMasked,
    'status': status,
    'estimatedArrival': estimatedArrival,
    'referenceNumber': referenceNumber,
  };
}

@immutable
class WalletStateModel {
  final bool isLoading;
  final String? errorMessage;
  final double availableBalance;
  final double pendingBalance;
  final double totalEarnings;
  final int paymentCount;
  final double thisWeekEarnings;
  final double thisMonthEarnings;
  final BankAccountModel bankAccount;
  final List<WalletTransactionModel> transactions;
  final List<PayoutRecordModel> payouts;

  const WalletStateModel({
    this.isLoading = false,
    this.errorMessage,
    this.availableBalance = 0.0,
    this.pendingBalance = 0.0,
    this.totalEarnings = 0.0,
    this.paymentCount = 0,
    this.thisWeekEarnings = 0.0,
    this.thisMonthEarnings = 0.0,
    this.bankAccount = const BankAccountModel(
      isVerified: false,
      accountNumber: '',
      bankName: '',
      maskedAccountNumber: '',
      ifscCode: '',
      accountHolderName: '',
      branchName: '',
      accountType: '',
      verifiedAt: '',
    ),
    this.transactions = const [],
    this.payouts = const [],
  });

  WalletStateModel copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    double? availableBalance,
    double? pendingBalance,
    double? totalEarnings,
    int? paymentCount,
    double? thisWeekEarnings,
    double? thisMonthEarnings,
    BankAccountModel? bankAccount,
    List<WalletTransactionModel>? transactions,
    List<PayoutRecordModel>? payouts,
  }) {
    return WalletStateModel(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      availableBalance: availableBalance ?? this.availableBalance,
      pendingBalance: pendingBalance ?? this.pendingBalance,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      paymentCount: paymentCount ?? this.paymentCount,
      thisWeekEarnings: thisWeekEarnings ?? this.thisWeekEarnings,
      thisMonthEarnings: thisMonthEarnings ?? this.thisMonthEarnings,
      bankAccount: bankAccount ?? this.bankAccount,
      transactions: transactions ?? this.transactions,
      payouts: payouts ?? this.payouts,
    );
  }
}

