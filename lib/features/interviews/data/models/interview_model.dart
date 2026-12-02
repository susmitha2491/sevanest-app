import 'package:flutter/foundation.dart';

@immutable
class InterviewTimelineEntry {
  final String label;
  final String time;
  final String? state;

  const InterviewTimelineEntry({
    required this.label,
    required this.time,
    this.state,
  });

  factory InterviewTimelineEntry.fromJson(Map<String, dynamic> json) {
    return InterviewTimelineEntry(
      label: (json['title'] ?? json['label'] ?? '').toString(),
      time: (json['at'] ?? json['time'] ?? '').toString(),
      state: json['state']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'time': time,
    if (state != null) 'state': state,
  };
}

@immutable
class InterviewModel {
  final String id;
  final String bookingId;
  final String type; // INTERVIEW, TRIAL
  final String
  status; // REQUESTED, CONFIRMED, RESCHEDULE_PROPOSED, DECLINED, CANCELLED, COMPLETED
  final String statusLabel;
  final String requestedBy;
  final String preferredAt;
  final String? scheduledAt;
  final String? endAt;
  final int durationMinutes;
  final String? proposedAt;
  final String? proposedBy;
  final String? note;
  final String? declineReason;
  final String? cancelReason;
  final String? outcomeNote;
  final String? completedAt;
  final String? cancelledAt;
  final String createdAt;
  final String updatedAt;
  final List<String> allowedActions;
  final List<InterviewTimelineEntry> timeline;

  bool get isPending =>
      status == 'REQUESTED' || status == 'RESCHEDULE_PROPOSED';

  bool get isConfirmedSchedule => status == 'CONFIRMED';

  bool get canAccept =>
      status == 'REQUESTED' && allowedActions.contains('accept');

  bool get canDecline => allowedActions.contains('decline');

  bool get canPropose => allowedActions.contains('propose');

  bool get canCancel => allowedActions.contains('cancel');

  String get displayTime => scheduledAt ?? proposedAt ?? preferredAt;

  DateTime? get effectiveStartTime {
    final String raw;
    if (status == 'CONFIRMED') {
      raw = (scheduledAt != null && scheduledAt!.trim().isNotEmpty)
          ? scheduledAt!
          : preferredAt;
    } else if (status == 'RESCHEDULE_PROPOSED') {
      raw = (proposedAt != null && proposedAt!.trim().isNotEmpty)
          ? proposedAt!
          : ((scheduledAt != null && scheduledAt!.trim().isNotEmpty)
                ? scheduledAt!
                : preferredAt);
    } else {
      raw = (scheduledAt != null && scheduledAt!.trim().isNotEmpty)
          ? scheduledAt!
          : ((preferredAt.trim().isNotEmpty)
                ? preferredAt
                : (proposedAt ?? ''));
    }
    return DateTime.tryParse(raw.trim())?.toUtc();
  }

  DateTime? get effectiveEndTime {
    final start = effectiveStartTime;
    if (start == null) return null;
    if (endAt != null && endAt!.trim().isNotEmpty) {
      final parsedEnd = DateTime.tryParse(endAt!.trim())?.toUtc();
      if (parsedEnd != null && parsedEnd.isAfter(start)) {
        return parsedEnd;
      }
    }
    return start.add(Duration(minutes: durationMinutes));
  }

  static bool rangesOverlap(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
  }

  static InterviewModel? findOverlapForWindow({
    required DateTime start,
    DateTime? end,
    required Iterable<InterviewModel> existing,
    String? excludeInterviewId,
    int defaultDurationMinutes = 60,
  }) {
    final startUtc = start.toUtc();
    final endUtc = (end != null && end.toUtc().isAfter(startUtc))
        ? end.toUtc()
        : startUtc.add(Duration(minutes: defaultDurationMinutes));

    for (final other in existing) {
      if (excludeInterviewId != null && other.id == excludeInterviewId) {
        continue;
      }
      if (!other.isConfirmedSchedule) continue;
      final otherStart = other.effectiveStartTime;
      final otherEnd = other.effectiveEndTime;
      if (otherStart == null || otherEnd == null) continue;
      if (rangesOverlap(startUtc, endUtc, otherStart, otherEnd)) {
        return other;
      }
    }
    return null;
  }

  InterviewModel? findOverlapWith(Iterable<InterviewModel> existing) {
    final start = effectiveStartTime;
    final end = effectiveEndTime;
    if (start == null || end == null) return null;
    return findOverlapForWindow(
      start: start,
      end: end,
      existing: existing,
      excludeInterviewId: id,
      defaultDurationMinutes: durationMinutes,
    );
  }

  const InterviewModel({
    required this.id,
    required this.bookingId,
    required this.type,
    required this.status,
    required this.statusLabel,
    required this.requestedBy,
    required this.preferredAt,
    this.scheduledAt,
    this.endAt,
    this.durationMinutes = 60,
    this.proposedAt,
    this.proposedBy,
    this.note,
    this.declineReason,
    this.cancelReason,
    this.outcomeNote,
    this.completedAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    this.allowedActions = const [],
    this.timeline = const [],
  });

  factory InterviewModel.fromJson(Map<String, dynamic> json) {
    return InterviewModel(
      id: json['id'] as String? ?? '',
      bookingId: json['bookingId'] as String? ?? '',
      type: json['type'] as String? ?? 'INTERVIEW',
      status: json['status'] as String? ?? 'REQUESTED',
      statusLabel:
          json['statusLabel'] as String? ??
          (json['status'] as String? ?? 'Pending'),
      requestedBy: json['requestedBy'] as String? ?? '',
      preferredAt: json['preferredAt'] as String? ?? '',
      scheduledAt: json['scheduledAt'] as String?,
      endAt:
          (json['endAt'] ?? json['endsAt'] ?? json['scheduledEndAt'])
              ?.toString(),
      durationMinutes:
          (json['durationMinutes'] is num &&
              (json['durationMinutes'] as num).toInt() > 0)
          ? (json['durationMinutes'] as num).toInt()
          : 60,
      proposedAt: json['proposedAt'] as String?,
      proposedBy: json['proposedBy'] as String?,
      note: json['note'] as String?,
      declineReason: json['declineReason'] as String?,
      cancelReason: json['cancelReason'] as String?,
      outcomeNote: json['outcomeNote'] as String?,
      completedAt: json['completedAt'] as String?,
      cancelledAt: json['cancelledAt'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
      updatedAt: json['updatedAt'] as String? ?? '',
      allowedActions:
          (json['allowedActions'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      timeline:
          (json['timeline'] as List?)
              ?.map(
                (e) =>
                    InterviewTimelineEntry.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookingId': bookingId,
    'type': type,
    'status': status,
    'statusLabel': statusLabel,
    'requestedBy': requestedBy,
    'preferredAt': preferredAt,
    'scheduledAt': scheduledAt,
    if (endAt != null) 'endAt': endAt,
    'durationMinutes': durationMinutes,
    'proposedAt': proposedAt,
    'proposedBy': proposedBy,
    'note': note,
    'declineReason': declineReason,
    'cancelReason': cancelReason,
    'outcomeNote': outcomeNote,
    'completedAt': completedAt,
    'cancelledAt': cancelledAt,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'allowedActions': allowedActions,
    'timeline': timeline.map((e) => e.toJson()).toList(),
  };
}
