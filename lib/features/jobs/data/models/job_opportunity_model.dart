import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';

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
    this.budgetPeriod,
    this.responseDeadlineHours = 4,
    this.requirementNote = '',
    this.interviewDate,
    this.interviewTime,
    this.interviewLocation,
    this.startDate,
    this.workerRespondedAt,
    this.respondBy,
  });

  final String id;
  final String bookingNumber;
  final String serviceTitle;
  final String serviceCategory;
  final String customerName;
  final String areaName;
  final String city;
  final int monthlyRate;

  /// Backend `budgetPeriod` (`DAY`, `HOUR`, `MONTH`, `ONE_TIME`) when provided.
  final String? budgetPeriod;
  final String engagementType;
  final String timings;
  final String
  status; // 'NEW', 'PENDING_REVIEW', 'MATCHED', 'INTERVIEW_SET', 'CONFIRMED', 'ACTIVE', 'DECLINED'
  final int responseDeadlineHours;
  final String requirementNote;
  final String? interviewDate;
  final String? interviewTime;
  final String? interviewLocation;
  final String? startDate;
  final String? workerRespondedAt;
  final String? respondBy;

  ChargeBasis? get chargeBasis => ChargeBasis.tryParse(budgetPeriod);

  String get rateShortUnit => chargeBasis?.shortUnit ?? '';

  String get rateLongUnit => chargeBasis?.longUnit ?? 'per booking';

  String get rateTitle => chargeBasis?.rateTitle ?? 'Agreed Rate';

  String get formattedRate => ChargeBasis.formatAmount(
        amount: monthlyRate,
        basis: chargeBasis,
      );

  /// Returns true if the worker has already accepted or declined this opportunity.
  bool get hasWorkerResponded =>
      workerRespondedAt != null && workerRespondedAt!.trim().isNotEmpty;

  /// A worker may only accept a booking while it is MATCHED to them and the
  /// backend has not recorded a worker response yet.
  bool get canWorkerAccept =>
      status.toUpperCase() == 'MATCHED' && !hasWorkerResponded;

  /// A pending opportunity is a MATCHED booking with no worker response yet.
  bool get isPendingMatch => canWorkerAccept;

  String get displayStatusLabel => DisplayFormatters.formatBookingStatus(
        status,
        hasWorkerResponded: hasWorkerResponded,
      );

  JobOpportunityModel copyWith({
    String? id,
    String? bookingNumber,
    String? serviceTitle,
    String? serviceCategory,
    String? customerName,
    String? areaName,
    String? city,
    int? monthlyRate,
    String? budgetPeriod,
    String? engagementType,
    String? timings,
    String? status,
    int? responseDeadlineHours,
    String? requirementNote,
    String? interviewDate,
    String? interviewTime,
    String? interviewLocation,
    String? startDate,
    String? workerRespondedAt,
    String? respondBy,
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
      budgetPeriod: budgetPeriod ?? this.budgetPeriod,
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
      workerRespondedAt: workerRespondedAt ?? this.workerRespondedAt,
      respondBy: respondBy ?? this.respondBy,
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

    // Resolve rate (from monthlyRate/monthlyPay or budgetMinMinor / budgetMaxMinor)
    int resolvedRate = 0;
    if (json['monthlyRate'] is num) {
      resolvedRate = (json['monthlyRate'] as num).toInt();
    } else if (json['monthlyPay'] is num) {
      resolvedRate = (json['monthlyPay'] as num).toInt();
    } else if (json['agreedRate'] is num) {
      resolvedRate = (json['agreedRate'] as num).toInt();
    } else if (json['budgetMinMinor'] is num) {
      resolvedRate = ((json['budgetMinMinor'] as num) / 100).round();
    } else if (json['budgetMaxMinor'] is num) {
      resolvedRate = ((json['budgetMaxMinor'] as num) / 100).round();
    } else if (json['monthlyRate'] != null) {
      resolvedRate = int.tryParse(json['monthlyRate'].toString()) ?? 0;
    }

    final resolvedBudgetPeriod =
        ChargeBasis.tryParse(
          json['budgetPeriod'] ??
              json['ratePeriod'] ??
              json['chargeBasis'] ??
              json['salaryPeriod'],
        )?.apiValue ??
        ((json['monthlyRate'] != null || json['monthlyPay'] != null)
            ? ChargeBasis.monthly.apiValue
            : null);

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
      bookingNumber: DisplayFormatters.formatBookingReference(
        json['id']?.toString(),
        backendRef: json['bookingNumber']?.toString(),
      ),
      serviceTitle:
          json['serviceTitle']?.toString() ??
          json['title']?.toString() ??
          categoryName,
      serviceCategory: categoryName,
      customerName: json['customerName']?.toString() ?? 'Household Client',
      areaName: resolvedArea,
      city: json['city']?.toString() ?? 'Hyderabad',
      monthlyRate: resolvedRate,
      budgetPeriod: resolvedBudgetPeriod,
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
          json['requestedStartDate']?.toString() ??
          json['startDate']?.toString() ??
          json['scheduledAt']?.toString().split('T').first,
      workerRespondedAt:
          json['workerRespondedAt']?.toString() ??
          json['worker_responded_at']?.toString() ??
          json['respondedAt']?.toString(),
      respondBy:
          json['respondBy']?.toString() ?? json['respond_by']?.toString(),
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
      if (budgetPeriod != null) 'budgetPeriod': budgetPeriod,
      'engagementType': engagementType,
      'timings': timings,
      'status': status,
      'responseDeadlineHours': responseDeadlineHours,
      'requirementNote': requirementNote,
      'interviewDate': interviewDate,
      'interviewTime': interviewTime,
      'interviewLocation': interviewLocation,
      'startDate': startDate,
      'workerRespondedAt': workerRespondedAt,
      'respondBy': respondBy,
    };
  }
}
