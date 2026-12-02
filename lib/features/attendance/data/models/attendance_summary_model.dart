import 'package:flutter/foundation.dart';

@immutable
class AttendanceSummaryModel {
  final String bookingId;
  final String month;
  final String from;
  final String to;
  final int daysInMonth;
  final int present;
  final int absent;
  final int exception;
  final int lateDays;
  final int leave;
  final int recorded;

  const AttendanceSummaryModel({
    required this.bookingId,
    required this.month,
    required this.from,
    required this.to,
    required this.daysInMonth,
    required this.present,
    required this.absent,
    required this.exception,
    required this.lateDays,
    required this.leave,
    required this.recorded,
  });

  factory AttendanceSummaryModel.fromJson(Map<String, dynamic> json) {
    return AttendanceSummaryModel(
      bookingId: json['bookingId'] as String? ?? '',
      month: json['month'] as String? ?? '',
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      daysInMonth: (json['daysInMonth'] as num?)?.toInt() ?? 0,
      present: (json['present'] as num?)?.toInt() ?? 0,
      absent: (json['absent'] as num?)?.toInt() ?? 0,
      exception: (json['exception'] as num?)?.toInt() ?? 0,
      lateDays: (json['late'] as num?)?.toInt() ?? 0,
      leave: (json['leave'] as num?)?.toInt() ?? 0,
      recorded: (json['recorded'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'bookingId': bookingId,
    'month': month,
    'from': from,
    'to': to,
    'daysInMonth': daysInMonth,
    'present': present,
    'absent': absent,
    'exception': exception,
    'late': lateDays,
    'leave': leave,
    'recorded': recorded,
  };
}
