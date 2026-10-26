class JobOpportunityModel {
  const JobOpportunityModel({
    required this.id,
    required this.bookingNumber,
    required this.serviceTitle,
    required this.serviceCategory,
    required this.customerName,
    required this.areaName,
    required this.city,
    required this.monthlyRate,
    required this.engagementType,
    required this.timings,
    required this.status,
    this.responseDeadlineHours = 4,
    this.requirementNote = '',
    this.interviewDate,
    this.interviewTime,
    this.interviewLocation,
    this.startDate,
  });

  final String id;
  final String bookingNumber;
  final String serviceTitle;
  final String serviceCategory;
  final String customerName;
  final String areaName;
  final String city;
  final int monthlyRate;
  final String engagementType;
  final String timings;
  final String
  status; // 'NEW', 'PENDING_REVIEW', 'INTERVIEW_SET', 'CONFIRMED', 'ACTIVE', 'DECLINED'
  final int responseDeadlineHours;
  final String requirementNote;
  final String? interviewDate;
  final String? interviewTime;
  final String? interviewLocation;
  final String? startDate;

  JobOpportunityModel copyWith({
    String? id,
    String? bookingNumber,
    String? serviceTitle,
    String? serviceCategory,
    String? customerName,
    String? areaName,
    String? city,
    int? monthlyRate,
    String? engagementType,
    String? timings,
    String? status,
    int? responseDeadlineHours,
    String? requirementNote,
    String? interviewDate,
    String? interviewTime,
    String? interviewLocation,
    String? startDate,
  }) {
    return JobOpportunityModel(
      id: id ?? this.id,
      bookingNumber: bookingNumber ?? this.bookingNumber,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      serviceCategory: serviceCategory ?? this.serviceCategory,
      customerName: customerName ?? this.customerName,
      areaName: areaName ?? this.areaName,
      city: city ?? this.city,
      monthlyRate: monthlyRate ?? this.monthlyRate,
      engagementType: engagementType ?? this.engagementType,
      timings: timings ?? this.timings,
      status: status ?? this.status,
      responseDeadlineHours:
          responseDeadlineHours ?? this.responseDeadlineHours,
      requirementNote: requirementNote ?? this.requirementNote,
      interviewDate: interviewDate ?? this.interviewDate,
      interviewTime: interviewTime ?? this.interviewTime,
      interviewLocation: interviewLocation ?? this.interviewLocation,
      startDate: startDate ?? this.startDate,
    );
  }

  factory JobOpportunityModel.fromJson(Map<String, dynamic> json) {
    // Resolve category name (can be String or {id, name})
    String categoryName = 'House Work';
    if (json['serviceCategory'] != null) {
      categoryName = json['serviceCategory'].toString();
    } else if (json['category'] is Map) {
      categoryName =
          (json['category'] as Map)['name']?.toString() ?? 'House Work';
    } else if (json['category'] != null) {
      categoryName = json['category'].toString();
    }

    // Resolve area name (can be String or {id, name})
    String resolvedArea = 'Hyderabad';
    if (json['areaName'] != null) {
      resolvedArea = json['areaName'].toString();
    } else if (json['area'] is Map) {
      resolvedArea = (json['area'] as Map)['name']?.toString() ?? 'Hyderabad';
    } else if (json['area'] != null) {
      resolvedArea = json['area'].toString();
    }

    // Resolve rate (from monthlyRate or budgetMinMinor / budgetMaxMinor)
    int resolvedRate = 9500;
    if (json['monthlyRate'] is num) {
      resolvedRate = (json['monthlyRate'] as num).toInt();
    } else if (json['budgetMinMinor'] is num) {
      resolvedRate = ((json['budgetMinMinor'] as num) / 100).round();
    } else if (json['budgetMaxMinor'] is num) {
      resolvedRate = ((json['budgetMaxMinor'] as num) / 100).round();
    } else if (json['monthlyRate'] != null) {
      resolvedRate = int.tryParse(json['monthlyRate'].toString()) ?? 9500;
    }

    // Resolve timings
    String resolvedTimings = '07:00 AM - 12:00 PM';
    if (json['timings'] != null) {
      resolvedTimings = json['timings'].toString();
    } else if (json['availableFrom'] != null && json['availableTo'] != null) {
      resolvedTimings = '${json['availableFrom']} - ${json['availableTo']}';
    }

    // Resolve engagement type
    final engagement =
        json['engagement']?.toString() ??
        json['engagementType']?.toString() ??
        'Daily Service';

    // Parse scheduledAt date/time if available
    String? resolvedInterviewDate = json['interviewDate']?.toString();
    String? resolvedInterviewTime = json['interviewTime']?.toString();
    if (json['scheduledAt'] != null) {
      final scheduledDateTime = DateTime.tryParse(
        json['scheduledAt'].toString(),
      );
      if (scheduledDateTime != null) {
        resolvedInterviewDate ??=
            '${scheduledDateTime.day}/${scheduledDateTime.month}/${scheduledDateTime.year}';
        resolvedInterviewTime ??=
            '${scheduledDateTime.hour.toString().padLeft(2, '0')}:${scheduledDateTime.minute.toString().padLeft(2, '0')}';
      }
    }

    return JobOpportunityModel(
      id: json['id']?.toString() ?? '',
      bookingNumber:
          json['bookingNumber']?.toString() ??
          json['id']?.toString() ??
          'BK-7821',
      serviceTitle:
          json['serviceTitle']?.toString() ??
          json['title']?.toString() ??
          categoryName,
      serviceCategory: categoryName,
      customerName: json['customerName']?.toString() ?? 'Household Client',
      areaName: resolvedArea,
      city: json['city']?.toString() ?? 'Hyderabad',
      monthlyRate: resolvedRate,
      engagementType: engagement,
      timings: resolvedTimings,
      status: json['status']?.toString() ?? 'NEW',
      responseDeadlineHours: (json['responseDeadlineHours'] is num)
          ? (json['responseDeadlineHours'] as num).toInt()
          : 4,
      requirementNote:
          json['requirementNote']?.toString() ??
          'Customer specifically requested verified domestic helper with proven background clearance.',
      interviewDate: resolvedInterviewDate,
      interviewTime: resolvedInterviewTime,
      interviewLocation: json['interviewLocation']?.toString(),
      startDate:
          json['startDate']?.toString() ??
          json['scheduledAt']?.toString().split('T').first,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookingNumber': bookingNumber,
      'serviceTitle': serviceTitle,
      'serviceCategory': serviceCategory,
      'customerName': customerName,
      'areaName': areaName,
      'city': city,
      'monthlyRate': monthlyRate,
      'engagementType': engagementType,
      'timings': timings,
      'status': status,
      'responseDeadlineHours': responseDeadlineHours,
      'requirementNote': requirementNote,
      'interviewDate': interviewDate,
      'interviewTime': interviewTime,
      'interviewLocation': interviewLocation,
      'startDate': startDate,
    };
  }
}
