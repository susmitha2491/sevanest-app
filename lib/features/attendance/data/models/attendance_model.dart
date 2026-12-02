class AttendanceRecordModel {
  final String id;
  final String bookingId;
  final String bookingReference;
  final DateTime date;
  final String status; // 'PRESENT', 'ABSENT', 'HALF_DAY', 'ON_LEAVE'
  final String? notes;
  final String? checkInTime;
  final String? checkOutTime;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String? recordedBy;
  final String idempotencyKey;

  const AttendanceRecordModel({
    required this.id,
    required this.bookingId,
    required this.bookingReference,
    required this.date,
    required this.status,
    this.notes,
    this.checkInTime,
    this.checkOutTime,
    this.checkInAt,
    this.checkOutAt,
    this.recordedBy,
    required this.idempotencyKey,
  });

  bool get isCheckedIn =>
      checkInAt != null || (checkInTime != null && checkInTime!.isNotEmpty);

  bool get isCheckedOut =>
      checkOutAt != null || (checkOutTime != null && checkOutTime!.isNotEmpty);

  String? get formattedCheckInTime {
    if (checkInAt != null) {
      final local = checkInAt!.toLocal();
      final hour = local.hour > 12
          ? local.hour - 12
          : (local.hour == 0 ? 12 : local.hour);
      final period = local.hour >= 12 ? 'PM' : 'AM';
      final minute = local.minute.toString().padLeft(2, '0');
      return '$hour:$minute $period';
    }
    return checkInTime;
  }

  String? get formattedCheckOutTime {
    if (checkOutAt != null) {
      final local = checkOutAt!.toLocal();
      final hour = local.hour > 12
          ? local.hour - 12
          : (local.hour == 0 ? 12 : local.hour);
      final period = local.hour >= 12 ? 'PM' : 'AM';
      final minute = local.minute.toString().padLeft(2, '0');
      return '$hour:$minute $period';
    }
    return checkOutTime;
  }

  factory AttendanceRecordModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedCheckInAt;
    if (json['checkInAt'] != null && json['checkInAt'] is String) {
      parsedCheckInAt = DateTime.tryParse(json['checkInAt'] as String);
    }
    DateTime? parsedCheckOutAt;
    if (json['checkOutAt'] != null && json['checkOutAt'] is String) {
      parsedCheckOutAt = DateTime.tryParse(json['checkOutAt'] as String);
    }

    String? inTime = json['checkInTime'] as String?;
    if (inTime == null && parsedCheckInAt != null) {
      final local = parsedCheckInAt.toLocal();
      final h = local.hour.toString().padLeft(2, '0');
      final m = local.minute.toString().padLeft(2, '0');
      inTime = '$h:$m';
    }

    String? outTime = json['checkOutTime'] as String?;
    if (outTime == null && parsedCheckOutAt != null) {
      final local = parsedCheckOutAt.toLocal();
      final h = local.hour.toString().padLeft(2, '0');
      final m = local.minute.toString().padLeft(2, '0');
      outTime = '$h:$m';
    }

    return AttendanceRecordModel(
      id: json['id'] as String? ?? '',
      bookingId: json['bookingId'] as String? ?? 'bk-7821',
      bookingReference: json['bookingReference'] as String? ?? '#BK-7821',
      date: json['date'] != null
          ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: json['status'] as String? ?? 'PRESENT',
      notes: json['notes'] as String? ?? json['note'] as String?,
      checkInTime: inTime,
      checkOutTime: outTime,
      checkInAt: parsedCheckInAt,
      checkOutAt: parsedCheckOutAt,
      recordedBy: json['recordedBy'] as String?,
      idempotencyKey: json['idempotencyKey'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookingId': bookingId,
      'bookingReference': bookingReference,
      'date': date.toIso8601String(),
      'status': status,
      if (notes != null) 'notes': notes,
      if (checkInTime != null) 'checkInTime': checkInTime,
      if (checkOutTime != null) 'checkOutTime': checkOutTime,
      if (checkInAt != null) 'checkInAt': checkInAt!.toIso8601String(),
      if (checkOutAt != null) 'checkOutAt': checkOutAt!.toIso8601String(),
      if (recordedBy != null) 'recordedBy': recordedBy,
      'idempotencyKey': idempotencyKey,
    };
  }

  AttendanceRecordModel copyWith({
    String? id,
    String? bookingId,
    String? bookingReference,
    DateTime? date,
    String? status,
    String? notes,
    String? checkInTime,
    String? checkOutTime,
    DateTime? checkInAt,
    DateTime? checkOutAt,
    String? recordedBy,
    String? idempotencyKey,
  }) {
    return AttendanceRecordModel(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      bookingReference: bookingReference ?? this.bookingReference,
      date: date ?? this.date,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      checkInAt: checkInAt ?? this.checkInAt,
      checkOutAt: checkOutAt ?? this.checkOutAt,
      recordedBy: recordedBy ?? this.recordedBy,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    );
  }
}
