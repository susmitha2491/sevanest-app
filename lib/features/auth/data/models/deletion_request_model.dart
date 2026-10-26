import 'package:flutter/foundation.dart';

@immutable
class DeletionRequestModel {
  final String id;
  final String userId;
  final String status; // REQUESTED, CANCELLED, COMPLETED
  final String requestedAt;
  final String? cancelledAt;
  final String? completedAt;

  const DeletionRequestModel({
    required this.id,
    required this.userId,
    required this.status,
    required this.requestedAt,
    this.cancelledAt,
    this.completedAt,
  });

  factory DeletionRequestModel.fromJson(Map<String, dynamic> json) {
    return DeletionRequestModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      status: json['status'] as String? ?? 'REQUESTED',
      requestedAt: json['requestedAt'] as String? ?? '',
      cancelledAt: json['cancelledAt'] as String?,
      completedAt: json['completedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'status': status,
    'requestedAt': requestedAt,
    'cancelledAt': cancelledAt,
    'completedAt': completedAt,
  };

  bool get isPending => status == 'REQUESTED';
}
