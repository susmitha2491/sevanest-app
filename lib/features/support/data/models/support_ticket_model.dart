import 'package:sevanest_worker_app/core/utils/display_formatters.dart';

class SupportTicketModel {
  const SupportTicketModel({
    required this.id,
    required this.category,
    this.subject,
    required this.description,
    required this.status,
    required this.createdAt,
    this.bookingReference,
    this.resolutionNotes,
    this.updatedAt,
  });

  final String id;
  final String category; // 'PAYMENT', 'JOB_ISSUE', 'VERIFICATION', 'TECHNICAL'
  final String? subject;
  final String description;
  final String status; // 'OPEN', 'IN_PROGRESS', 'RESOLVED'
  final String createdAt;
  final String? bookingReference;
  final String? resolutionNotes;
  final String? updatedAt;

  bool get isResolved =>
      status.toUpperCase() == 'RESOLVED' || status.toUpperCase() == 'CLOSED';

  String get displaySubject {
    if (subject != null && subject!.trim().isNotEmpty) {
      return subject!.trim();
    }
    return 'Support Request';
  }

  String get displayCategory {
    switch (category) {
      case 'PAYMENT':
        return 'Payment & Escrow';
      case 'JOB_ISSUE':
        return 'Job & Customer Issue';
      case 'VERIFICATION':
        return 'Verification Issue';
      case 'TECHNICAL':
        return 'App & Technical Problem';
      default:
        return category.toDisplayLabel();
    }
  }

  String get displayStatus {
    switch (status.toUpperCase()) {
      case 'OPEN':
      case 'PENDING':
        return 'Sent';
      case 'IN_PROGRESS':
      case 'ASSIGNED':
      case 'ESCALATED':
        return 'Being handled';
      case 'RESOLVED':
      case 'CLOSED':
        return 'Resolved';
      default:
        return status.toDisplayLabel();
    }
  }

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    String resolvedCategory = 'PAYMENT';
    if (json['category'] is Map) {
      resolvedCategory =
          (json['category'] as Map)['name']?.toString() ??
          (json['category'] as Map)['id']?.toString() ??
          'PAYMENT';
    } else if (json['category'] != null) {
      resolvedCategory = json['category'].toString();
    }

    final resolution =
        json['resolution']?.toString() ??
        json['resolutionNotes']?.toString() ??
        json['response']?.toString();

    // Subject can be string, null, or title in backend response
    final rawSubject = json['subject'] ?? json['title'];
    final resolvedSubject = rawSubject?.toString().trim();

    return SupportTicketModel(
      id: json['id']?.toString() ?? json['ticketId']?.toString() ?? 'TKT-001',
      category: resolvedCategory,
      subject: resolvedSubject,
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'OPEN',
      createdAt: json['createdAt']?.toString() ?? 'Recent',
      bookingReference:
          json['bookingReference']?.toString() ?? json['bookingId']?.toString(),
      resolutionNotes: resolution,
      updatedAt: json['updatedAt']?.toString() ?? json['closedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      if (subject != null) 'subject': subject,
      'description': description,
      'status': status,
      'createdAt': createdAt,
      if (bookingReference != null) 'bookingReference': bookingReference,
      if (resolutionNotes != null) 'resolutionNotes': resolutionNotes,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }
}
