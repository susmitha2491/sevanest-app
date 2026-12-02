import 'package:flutter/foundation.dart';

@immutable
class WorkerBankAccountModel {
  final String id;
  final String accountHolderName;
  final String bankName;
  final String accountNumberMasked;
  final String ifscCode;
  final String verificationStatus; // 'UNVERIFIED', 'PENDING', 'VERIFIED', 'REJECTED'
  final bool isPrimary;
  final String? createdAt;
  final String? updatedAt;

  const WorkerBankAccountModel({
    required this.id,
    required this.accountHolderName,
    required this.bankName,
    required this.accountNumberMasked,
    required this.ifscCode,
    this.verificationStatus = 'PENDING',
    this.isPrimary = false,
    this.createdAt,
    this.updatedAt,
  });

  bool get isVerified => verificationStatus.toUpperCase() == 'VERIFIED';
  bool get isPending => verificationStatus.toUpperCase() == 'PENDING';
  bool get isRejected => verificationStatus.toUpperCase() == 'REJECTED';

  factory WorkerBankAccountModel.fromJson(Map<String, dynamic> json) {
    return WorkerBankAccountModel(
      id: json['id'] as String? ?? '',
      accountHolderName: json['accountHolderName'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      accountNumberMasked: json['accountNumberMasked'] as String? ??
          (json['maskedAccountNumber'] as String? ?? '••••••••'),
      ifscCode: (json['ifscCode'] as String? ?? '').toUpperCase(),
      verificationStatus: (json['verificationStatus'] as String? ?? 'PENDING').toUpperCase(),
      isPrimary: (json['isPrimary'] as bool?) ?? false,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'accountHolderName': accountHolderName,
    'bankName': bankName,
    'accountNumberMasked': accountNumberMasked,
    'ifscCode': ifscCode,
    'verificationStatus': verificationStatus,
    'isPrimary': isPrimary,
    if (createdAt != null) 'createdAt': createdAt,
    if (updatedAt != null) 'updatedAt': updatedAt,
  };

  WorkerBankAccountModel copyWith({
    String? id,
    String? accountHolderName,
    String? bankName,
    String? accountNumberMasked,
    String? ifscCode,
    String? verificationStatus,
    bool? isPrimary,
    String? createdAt,
    String? updatedAt,
  }) {
    return WorkerBankAccountModel(
      id: id ?? this.id,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      bankName: bankName ?? this.bankName,
      accountNumberMasked: accountNumberMasked ?? this.accountNumberMasked,
      ifscCode: ifscCode ?? this.ifscCode,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      isPrimary: isPrimary ?? this.isPrimary,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

@immutable
class CreateWorkerBankAccountDto {
  final String accountHolderName;
  final String bankName;
  final String accountNumber;
  final String ifscCode;
  final bool isPrimary;

  const CreateWorkerBankAccountDto({
    required this.accountHolderName,
    required this.bankName,
    required this.accountNumber,
    required this.ifscCode,
    this.isPrimary = false,
  });

  Map<String, dynamic> toJson() => {
    'accountHolderName': accountHolderName.trim(),
    'bankName': bankName.trim(),
    'accountNumber': accountNumber.trim(),
    'ifscCode': ifscCode.trim().toUpperCase(),
    'isPrimary': isPrimary,
  };
}

@immutable
class UpdateWorkerBankAccountDto {
  final String? accountHolderName;
  final String? bankName;
  final String? accountNumber;
  final String? ifscCode;
  final bool? isPrimary;

  const UpdateWorkerBankAccountDto({
    this.accountHolderName,
    this.bankName,
    this.accountNumber,
    this.ifscCode,
    this.isPrimary,
  });

  Map<String, dynamic> toJson() => {
    if (accountHolderName != null) 'accountHolderName': accountHolderName!.trim(),
    if (bankName != null) 'bankName': bankName!.trim(),
    if (accountNumber != null) 'accountNumber': accountNumber!.trim(),
    if (ifscCode != null) 'ifscCode': ifscCode!.trim().toUpperCase(),
    if (isPrimary != null) 'isPrimary': isPrimary,
  };
}

