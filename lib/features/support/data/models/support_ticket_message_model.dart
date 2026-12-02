import 'package:flutter/foundation.dart';

@immutable
class SupportTicketMessageModel {
  final String id;
  final String from; // USER, STAFF, SYSTEM
  final String body;
  final String createdAt;

  const SupportTicketMessageModel({
    required this.id,
    required this.from,
    required this.body,
    required this.createdAt,
  });

  factory SupportTicketMessageModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketMessageModel(
      id: json['id'] as String? ?? '',
      from: json['from'] as String? ?? 'USER',
      body: json['body'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'from': from,
    'body': body,
    'createdAt': createdAt,
  };

  bool get isFromUser =>
      from.toUpperCase() == 'USER' || from.toUpperCase() == 'WORKER';
}
