import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';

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
    this.checkType,
    this.checkId,
    this.remarks,
    this.rejectionCode,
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
  final String? checkType;
  final String? checkId;
  final String? remarks;
  final String? rejectionCode;
  final DateTime? createdAt;
  final Map<String, dynamic>? rawRoute;

  String get body => message;
  String get timeAgo => time;
  String? get actionRoute => deepLinkRoute;

  bool get isVerificationNotification {
    final c = category.toUpperCase();
    return c.contains('VERIF') ||
        c.contains('RECHECK') ||
        c.contains('RESUBMIT') ||
        c.contains('CORRECTION') ||
        c.contains('REOPEN') ||
        c.contains('CHECK_') ||
        c.contains('CHECKS_') ||
        c.contains('DOCUMENTS_SUBMITTED') ||
        c.contains('DOCUMENT') ||
        c.contains('ACTION_REQUIRED') ||
        c.contains('APPLICATION_') ||
        c.contains('WORKER_ACTIVAT') ||
        c.contains('WORKER_VERIF') ||
        c.contains('WORKER_REJECT') ||
        c.contains('SIGN_OFF') ||
        c.contains('SIGNED_OFF') ||
        c.contains('REVIEW_STARTED') ||
        c.contains('ADDITIONAL_INFO') ||
        c.contains('EXPIR') ||
        c.contains('REMIND') ||
        deepLinkRoute == RouteNames.verificationStatus ||
        deepLinkRoute == RouteNames.documents ||
        deepLinkRoute == RouteNames.resubmitDocument;
  }

  /// True only for events that require worker upload/correction action on a check/document.
  /// Informational lifecycle events (submitted, review started, check approved, sign-off,
  /// activation, application rejection) route to status/activation screens instead of upload UI.
  bool get isActionableCorrectionEvent {
    final c = category.toUpperCase();
    if (c.contains('APPLICATION_REJECT') || c.contains('WORKER_REJECT')) {
      return false;
    }
    if (c.contains('REVERIF') ||
        c.contains('RECHECK') ||
        c.contains('RESUBMIT') ||
        c.contains('REOPEN') ||
        c.contains('ACTION_REQUIRED') ||
        c.contains('CORRECTION') ||
        c.contains('ADDITIONAL_') ||
        c.contains('INFO_REQUESTED') ||
        c.contains('EXPIR') ||
        c.contains('REMIND') ||
        c.contains('REJECT')) {
      return true;
    }
    if (deepLinkRoute == RouteNames.resubmitDocument &&
        !c.contains('SUBMITTED') &&
        !c.contains('REVIEW_STARTED') &&
        !c.contains('APPROVED') &&
        !c.contains('SIGN_OFF') &&
        !c.contains('SIGNED_OFF') &&
        !c.contains('ACTIVAT')) {
      return true;
    }
    return false;
  }

  NotificationItemModel copyWith({
    String? id,
    String? title,
    String? message,
    String? time,
    String? category,
    bool? isRead,
    String? deepLinkRoute,
    String? targetId,
    String? checkType,
    String? checkId,
    String? remarks,
    String? rejectionCode,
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
      checkType: checkType ?? this.checkType,
      checkId: checkId ?? this.checkId,
      remarks: remarks ?? this.remarks,
      rejectionCode: rejectionCode ?? this.rejectionCode,
      createdAt: createdAt ?? this.createdAt,
      rawRoute: rawRoute ?? this.rawRoute,
    );
  }

  static bool isReverificationEvent(String upperEvent) {
    return upperEvent.contains('REVERIF') ||
        upperEvent.contains('RECHECK') ||
        upperEvent.contains('RESUBMIT') ||
        upperEvent.contains('CHECK_REOPEN') ||
        upperEvent.contains('CHECK_REJECT') ||
        upperEvent.contains('ADDITIONAL_') ||
        upperEvent.contains('INFO_REQUESTED') ||
        upperEvent == 'DOCUMENT_REJECTED' ||
        upperEvent == 'VERIFICATION_REJECTED';
  }

  static ({String title, String body}) formatReverificationCopy({
    required String upperEvent,
    String? title,
    String? body,
    String? checkType,
    String? remarks,
  }) {
    final isReverify = upperEvent.contains('REVERIF') ||
        upperEvent.contains('RECHECK') ||
        upperEvent.contains('RESUBMIT') ||
        upperEvent.contains('CHECK_REOPEN') ||
        upperEvent.contains('ADDITIONAL_') ||
        upperEvent.contains('INFO_REQUESTED');
    final isAppRejected = upperEvent.contains('APPLICATION_REJECT') ||
        upperEvent.contains('WORKER_REJECT');
    final isCheckRejected = !isAppRejected &&
        (upperEvent.contains('REJECT') ||
            upperEvent.contains('CORRECTION') ||
            upperEvent.contains('ACTION_REQUIRED'));
    final isSubmitted = upperEvent.contains('DOCUMENTS_SUBMITTED') ||
        upperEvent.contains('CHECK_SUBMITTED') ||
        upperEvent.contains('VERIFICATION_SUBMITTED') ||
        upperEvent.contains('REPLACEMENT_SUBMITTED');
    final isReviewStarted = upperEvent.contains('REVIEW_STARTED') ||
        upperEvent.contains('CHECK_IN_REVIEW') ||
        upperEvent.contains('UNDER_REVIEW');
    final isSignOff = upperEvent.contains('SIGN_OFF') ||
        upperEvent.contains('SIGNED_OFF') ||
        upperEvent == 'WORKER_VERIFIED' ||
        upperEvent.contains('VERIFICATION_COMPLETED') ||
        upperEvent.contains('ALL_CHECKS_APPROVED');
    final isActivated = upperEvent == 'WORKER_ACTIVATED' ||
        upperEvent.contains('APPLICATION_APPROVED');
    final isApproved = !isActivated &&
        (upperEvent == 'VERIFICATION_APPROVED' ||
            upperEvent.contains('CHECK_APPROVED') ||
            upperEvent.contains('DOCUMENT_APPROVED'));
    final isExpiryReminder =
        upperEvent.contains('EXPIR') || upperEvent.contains('REMIND');

    final matchedCat = KycCategoryConfig.findByCheckType(checkType);
    final subject = matchedCat != null ? matchedCat.title : 'document';

    String resolvedTitle = title?.trim() ?? '';
    if (resolvedTitle.isEmpty) {
      if (isReverify) {
        resolvedTitle = 'Document Re-verification Required';
      } else if (isAppRejected) {
        resolvedTitle = 'Application Not Approved';
      } else if (isCheckRejected) {
        resolvedTitle = 'Document Correction Required';
      } else if (isSubmitted) {
        resolvedTitle = 'Replacement Document Submitted';
      } else if (isReviewStarted) {
        resolvedTitle = 'Document Review Started';
      } else if (isActivated) {
        resolvedTitle = 'Account Activated!';
      } else if (isSignOff) {
        resolvedTitle = 'Verification Complete – Awaiting Activation';
      } else if (isApproved) {
        resolvedTitle = matchedCat != null
            ? '${matchedCat.title} Approved'
            : 'Document Approved';
      } else if (isExpiryReminder) {
        resolvedTitle = 'Document Renewal Reminder';
      } else if (upperEvent == 'BOOKING_REQUEST' ||
          upperEvent == 'JOB_MATCH') {
        resolvedTitle = 'New booking request';
      } else if (upperEvent == 'INTERVIEW_SCHEDULED') {
        resolvedTitle = 'Interview scheduled';
      } else if (upperEvent == 'TICKET_REPLY') {
        resolvedTitle = 'Support ticket reply';
      } else {
        resolvedTitle = 'Notification';
      }
    }

    String resolvedBody = body?.trim() ?? '';
    if (resolvedBody.isEmpty) {
      if (isReverify) {
        resolvedBody =
            'Your $subject requires re-verification. Please upload an updated document.';
      } else if (isAppRejected) {
        resolvedBody =
            'Your worker application was not approved. Please review the reason in Verification Status.';
      } else if (isCheckRejected) {
        resolvedBody =
            'Your $subject requires correction. Please review the reason and upload an updated document.';
      } else if (isSubmitted) {
        resolvedBody =
            'Your replacement $subject has been submitted for verification review.';
      } else if (isReviewStarted) {
        resolvedBody =
            'Our verification team has started reviewing your $subject.';
      } else if (isSignOff) {
        resolvedBody =
            'All mandatory checks are approved. Final Operations activation is underway.';
      } else if (isApproved) {
        resolvedBody =
            'Your $subject has been approved by verification operations.';
      } else if (isActivated) {
        resolvedBody =
            'Your SevaNest worker profile is approved and active. You can now receive work opportunities.';
      } else if (isExpiryReminder) {
        resolvedBody =
            'Your $subject is due for renewal or re-verification. Please upload an updated document.';
      }
    }

    final cleanRemarks = remarks?.trim() ?? '';
    if (cleanRemarks.isNotEmpty &&
        !resolvedBody.toLowerCase().contains(cleanRemarks.toLowerCase())) {
      resolvedBody = resolvedBody.isEmpty
          ? 'Remarks: $cleanRemarks'
          : '$resolvedBody\nRemarks: $cleanRemarks';
    }

    return (title: resolvedTitle, body: resolvedBody);
  }

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    // 1. Resolve Target Route, Entity ID, and optional verification check metadata
    String? resolvedRoute = json['deepLinkRoute']?.toString();
    String? resolvedTargetId = json['targetId']?.toString();
    Map<String, dynamic>? routeMap;

    if (json['route'] is Map) {
      routeMap = Map<String, dynamic>.from(json['route'] as Map);
      final rType = routeMap['type']?.toString().toLowerCase().trim();
      resolvedTargetId ??= routeMap['id']?.toString();

      if (rType == 'booking' || rType == 'job' || rType == 'job_offer') {
        resolvedRoute ??= resolvedTargetId != null
            ? RouteNames.jobDetail
            : RouteNames.jobs;
      } else if (rType == 'ticket' || rType == 'support') {
        resolvedRoute ??= resolvedTargetId != null
            ? RouteNames.supportTicketDetail
            : RouteNames.support;
      } else if (rType == 'interview') {
        resolvedRoute ??= resolvedTargetId != null
            ? RouteNames.interviewDetail
            : RouteNames.interviewSchedule;
      } else if (rType == 'work' || rType == 'confirmed_booking') {
        resolvedRoute ??= resolvedTargetId != null
            ? RouteNames.confirmedBooking
            : RouteNames.activeWork;
      } else if (rType == 'attendance') {
        resolvedRoute ??= RouteNames.attendance;
      } else if (rType == 'verification_check' ||
          rType == 'check' ||
          rType == 'recheck' ||
          rType == 'reverification' ||
          rType == 'document_reverification' ||
          rType == 'check_rejected' ||
          rType == 'expiry_reminder') {
        resolvedRoute ??= RouteNames.resubmitDocument;
      } else if (rType == 'document' || rType == 'documents') {
        resolvedRoute ??= RouteNames.documents;
      } else if (rType == 'verification' ||
          rType == 'verification_status' ||
          rType == 'worker_verified' ||
          rType == 'application' ||
          rType == 'application_rejection' ||
          rType == 'sign_off') {
        resolvedRoute ??= RouteNames.verificationStatus;
      } else if (rType == 'worker_activated' ||
          rType == 'application_approval') {
        resolvedRoute ??= RouteNames.jobs;
      } else if (rType == 'rating' || rType == 'ratings') {
        resolvedRoute ??= RouteNames.ratings;
      } else if (rType == 'wallet' ||
          rType == 'payment' ||
          rType == 'earnings') {
        resolvedRoute ??= RouteNames.wallet;
      }
    } else if (json['route'] != null) {
      resolvedRoute ??= json['route'].toString();
    }

    // 2. Parse Event / Category
    final eventType =
        (json['event'] ?? json['eventType'] ?? json['type'] ?? json['category'])
            ?.toString()
            .trim();
    final upperEvent = eventType?.toUpperCase() ?? 'SYSTEM';

    // Optional check metadata — used ONLY when provided by backend payload or recognized in targetId
    final rawCheckType = (json['checkType'] ??
            json['documentType'] ??
            routeMap?['checkType'] ??
            routeMap?['documentType'])
        ?.toString()
        .trim();
    final matchedFromExplicit = KycCategoryConfig.findByCheckType(rawCheckType);
    final matchedFromTarget =
        KycCategoryConfig.findByCheckType(resolvedTargetId);
    final resolvedCheckType =
        matchedFromExplicit?.checkType ??
        matchedFromTarget?.checkType ??
        (rawCheckType != null && rawCheckType.isNotEmpty
            ? rawCheckType.toUpperCase()
            : null);

    final rawCheckId = (json['checkId'] ?? routeMap?['checkId'])?.toString().trim();
    final resolvedCheckId = (rawCheckId != null && rawCheckId.isNotEmpty)
        ? rawCheckId
        : (matchedFromTarget == null &&
                resolvedTargetId != null &&
                resolvedTargetId.isNotEmpty &&
                (isReverificationEvent(upperEvent) ||
                    resolvedRoute == RouteNames.verificationStatus ||
                    resolvedRoute == RouteNames.documents ||
                    resolvedRoute == RouteNames.resubmitDocument)
            ? resolvedTargetId
            : null);

    final resolvedRemarks = (json['remarks'] ??
            json['reviewerRemarks'] ??
            json['reason'] ??
            routeMap?['remarks'] ??
            routeMap?['reviewerRemarks'] ??
            routeMap?['reason'])
        ?.toString()
        .trim();

    final resolvedRejectionCode = (json['rejectionCode'] ??
            json['reasonCode'] ??
            json['rejectionCategory'] ??
            routeMap?['rejectionCode'] ??
            routeMap?['reasonCode'] ??
            routeMap?['rejectionCategory'])
        ?.toString()
        .trim();

    if (resolvedRoute == null) {
      if (upperEvent == 'WORKER_ACTIVATED' ||
          upperEvent.contains('APPLICATION_APPROVED')) {
        resolvedRoute = RouteNames.jobs;
      } else if (upperEvent.contains('VERIF') ||
          upperEvent.contains('RECHECK') ||
          upperEvent.contains('RESUBMIT') ||
          upperEvent.contains('CORRECTION') ||
          upperEvent.contains('REOPEN') ||
          upperEvent.contains('ACTION_REQUIRED') ||
          upperEvent.contains('CHECK_') ||
          upperEvent.contains('CHECKS_') ||
          upperEvent.contains('DOCUMENTS_SUBMITTED') ||
          upperEvent.contains('APPLICATION_') ||
          upperEvent.contains('WORKER_REJECT') ||
          upperEvent.contains('SIGN_OFF') ||
          upperEvent.contains('SIGNED_OFF') ||
          upperEvent.contains('REVIEW_STARTED') ||
          upperEvent.contains('ADDITIONAL_') ||
          upperEvent.contains('INFO_REQUESTED') ||
          upperEvent.contains('EXPIR') ||
          upperEvent.contains('REMIND')) {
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

    // 3. Title & Body formatting (preserves backend text; enriches re-verification copy & remarks when available)
    final copy = formatReverificationCopy(
      upperEvent: upperEvent,
      title: json['title']?.toString(),
      body: (json['body'] ?? json['message'])?.toString(),
      checkType: resolvedCheckType,
      remarks: resolvedRemarks,
    );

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
      title: copy.title,
      message: copy.body,
      time: displayTime,
      category: upperEvent,
      isRead: isRead,
      deepLinkRoute: resolvedRoute,
      targetId: resolvedTargetId,
      checkType: resolvedCheckType,
      checkId: resolvedCheckId,
      remarks: (resolvedRemarks != null && resolvedRemarks.isNotEmpty)
          ? resolvedRemarks
          : null,
      rejectionCode:
          (resolvedRejectionCode != null && resolvedRejectionCode.isNotEmpty)
          ? resolvedRejectionCode
          : null,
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
      'checkType': checkType,
      'checkId': checkId,
      'remarks': remarks,
      'rejectionCode': rejectionCode,
      'createdAt': createdAt?.toIso8601String(),
      'route': rawRoute,
    };
  }
}
