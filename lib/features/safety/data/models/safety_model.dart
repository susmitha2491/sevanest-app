import 'package:flutter/foundation.dart';

@immutable
class SafetyBlockModel {
  final String id;
  final String? workerId;
  final String createdAt;

  const SafetyBlockModel({
    required this.id,
    this.workerId,
    required this.createdAt,
  });

  factory SafetyBlockModel.fromJson(Map<String, dynamic> json) {
    return SafetyBlockModel(
      id: json['id'] as String? ?? '',
      workerId: json['workerId'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'workerId': workerId,
    'createdAt': createdAt,
  };
}

@immutable
class SafetyReportModel {
  final String id;
  final String reasonCode;
  final String createdAt;

  const SafetyReportModel({
    required this.id,
    required this.reasonCode,
    required this.createdAt,
  });

  factory SafetyReportModel.fromJson(Map<String, dynamic> json) {
    return SafetyReportModel(
      id: json['id'] as String? ?? '',
      reasonCode: json['reasonCode'] as String? ?? 'OTHER',
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'reasonCode': reasonCode,
    'createdAt': createdAt,
  };
}
