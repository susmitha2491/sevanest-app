import 'package:sevanest_worker_app/app/route_names.dart';

/// In-app notification item representation.
/// Matches backend `InboxItemView` schema:
/// - `id`: UUID string
/// - `event`: event type string (e.g. `VERIFICATION_APPROVED`, `BOOKING_REQUEST`, `SYSTEM`)
/// - `title`: heading string or null
/// - `body`: detailed body copy
/// - `route`: map with `type` and `id`, or null
/// - `readAt`: ISO timestamp or null
/// - `createdAt`: ISO timestamp
class NotificationItemModel {
  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.category,
    this.isRead = false,
    this.deepLinkRoute,
    this.targetId,
    this.createdAt,
    this.rawRoute,
  });

  final String id;
  final String title;
  final String message;
  final String time;
  final String category;
  final bool isRead;
  final String? deepLinkRoute;
  final String? targetId;
  final DateTime? createdAt;
  final Map<String, dynamic>? rawRoute;

  String get body => message;
  String get timeAgo => time;
  String? get actionRoute => deepLinkRoute;

  NotificationItemModel copyWith({
    String? id,
    String? title,
    String? message,
    String? time,
    String? category,
    bool? isRead,
    String? deepLinkRoute,
    String? targetId,
    DateTime? createdAt,
    Map<String, dynamic>? rawRoute,
  }) {
    return NotificationItemModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      time: time ?? this.time,
      category: category ?? this.category,
      isRead: isRead ?? this.isRead,
      deepLinkRoute: deepLinkRoute ?? this.deepLinkRoute,
      targetId: targetId ?? this.targetId,
      createdAt: createdAt ?? this.createdAt,
      rawRoute: rawRoute ?? this.rawRoute,
    );
  }

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    // 1. Resolve Target Route and Entity ID
    String? resolvedRoute = json['deepLinkRoute']?.toString();
    String? resolvedTargetId = json['targetId']?.toString();
    Map<String, dynamic>? routeMap;

    if (json['route'] is Map) {
      routeMap = Map<String, dynamic>.from(json['route'] as Map);
      final rType = routeMap['type']?.toString().toLowerCase().trim();
      resolvedTargetId ??= routeMap['id']?.toString();

      if (rType == 'booking' || rType == 'job' || rType == 'job_offer') {
        resolvedRoute = resolvedTargetId != null
            ? RouteNames.jobDetail
            : RouteNames.jobs;
      } else if (rType == 'ticket' || rType == 'support') {
        resolvedRoute = resolvedTargetId != null
            ? RouteNames.supportTicketDetail
            : RouteNames.support;
      } else if (rType == 'interview') {
        resolvedRoute = resolvedTargetId != null
            ? RouteNames.interviewDetail
            : RouteNames.interviewSchedule;
      } else if (rType == 'work' || rType == 'confirmed_booking') {
        resolvedRoute = resolvedTargetId != null
            ? RouteNames.confirmedBooking
            : RouteNames.activeWork;
      } else if (rType == 'attendance') {
        resolvedRoute = RouteNames.attendance;
      } else if (rType == 'verification' || rType == 'worker_verified') {
        resolvedRoute = RouteNames.verificationStatus;
      } else if (rType == 'rating' || rType == 'ratings') {
        resolvedRoute = RouteNames.ratings;
      } else if (rType == 'wallet' ||
          rType == 'payment' ||
          rType == 'earnings') {
        resolvedRoute = RouteNames.wallet;
      }
    } else if (json['route'] != null) {
      resolvedRoute = json['route'].toString();
    }

    // 2. Parse Event / Category
    final eventType = (json['event'] ?? json['type'] ?? json['category'])
        ?.toString()
        .trim();
    final upperEvent = eventType?.toUpperCase() ?? 'SYSTEM';

    if (resolvedRoute == null) {
      if (upperEvent.contains('VERIF') ||
          upperEvent.contains('RECHECK') ||
          upperEvent.contains('RESUBMIT') ||
          upperEvent.contains('ACTION_REQUIRED') ||
          upperEvent.contains('CHECK_REOPEN')) {
        resolvedRoute = RouteNames.verificationStatus;
      } else if (upperEvent.contains('DOC')) {
        resolvedRoute = RouteNames.documents;
      } else if (upperEvent.contains('ACTIVAT')) {
        resolvedRoute = RouteNames.jobs;
      } else if (upperEvent.contains('BOOKING') || upperEvent.contains('JOB')) {
        resolvedRoute = RouteNames.jobs;
      } else if (upperEvent.contains('INTERVIEW')) {
        resolvedRoute = RouteNames.interviewSchedule;
      } else if (upperEvent.contains('TICKET') ||
          upperEvent.contains('SUPPORT')) {
        resolvedRoute = RouteNames.support;
      } else if (upperEvent.contains('RATING')) {
        resolvedRoute = RouteNames.ratings;
      } else if (upperEvent.contains('PAYOUT') ||
          upperEvent.contains('WALLET')) {
        resolvedRoute = RouteNames.wallet;
      }
    }

    // 3. Fallback Title generation if null
    String resolvedTitle = json['title']?.toString() ?? '';
    if (resolvedTitle.isEmpty) {
      if (upperEvent == 'VERIFICATION_APPROVED') {
        resolvedTitle = 'Verification approved';
      } else if (upperEvent == 'VERIFICATION_REJECTED') {
        resolvedTitle = 'Verification update required';
      } else if (upperEvent == 'WORKER_ACTIVATED') {
        resolvedTitle = 'Account activated!';
      } else if (upperEvent == 'BOOKING_REQUEST' || upperEvent == 'JOB_MATCH') {
        resolvedTitle = 'New booking request';
      } else if (upperEvent == 'INTERVIEW_SCHEDULED') {
        resolvedTitle = 'Interview scheduled';
      } else if (upperEvent == 'TICKET_REPLY') {
        resolvedTitle = 'Support ticket reply';
      } else {
        resolvedTitle = 'Notification';
      }
    }

    // 4. Timestamp resolution
    DateTime? parsedCreatedAt;
    final rawCreatedAt =
        json['createdAt']?.toString() ?? json['time']?.toString();
    if (rawCreatedAt != null) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    }

    final String displayTime = _formatDisplayTime(
      parsedCreatedAt,
      json['time']?.toString(),
    );

    // 5. Read status
    final isRead =
        json['readAt'] != null ||
        json['isRead'] == true ||
        json['read'] == true;

    return NotificationItemModel(
      id:
          json['id']?.toString() ??
          'ntf_${DateTime.now().millisecondsSinceEpoch}',
      title: resolvedTitle,
      message: json['body']?.toString() ?? json['message']?.toString() ?? '',
      time: displayTime,
      category: upperEvent,
      isRead: isRead,
      deepLinkRoute: resolvedRoute,
      targetId: resolvedTargetId,
      createdAt: parsedCreatedAt,
      rawRoute: routeMap,
    );
  }

  static String _formatDisplayTime(DateTime? date, String? fallback) {
    if (date == null) return fallback ?? 'Just now';
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final month = months[date.month - 1];
      return '${date.day} $month ${date.year}';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'time': time,
      'category': category,
      'isRead': isRead,
      'deepLinkRoute': deepLinkRoute,
      'targetId': targetId,
      'createdAt': createdAt?.toIso8601String(),
      'route': rawRoute,
    };
  }
}
