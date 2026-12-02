import 'package:sevanest_worker_app/core/utils/charge_basis.dart';

class WorkerProfileModel {
  const WorkerProfileModel({
    required this.name,
    this.id,
    this.mobile,
    this.dateOfBirth,
    this.gender,
    this.onboardingStatus,
    this.experienceMonths,
    this.expectedSalary,
    this.salaryPeriod,
    this.languages = const [],
    this.address,
    this.emergencyContact,
    this.previousEmployer,
    this.missingForSubmission = const [],
    this.categoryIds = const [],
    this.criminalDeclaration,
    this.applicationReference,
    this.status,
    this.createdAt,
    this.hasProfilePhoto = false,
  });

  final String? id;
  final String name;
  final String? mobile;
  final String? dateOfBirth; // Format: YYYY-MM-DD
  final String? gender; // 'MALE', 'FEMALE', 'OTHER', 'PREFER_NOT_TO_SAY'
  final String? onboardingStatus; // 'DRAFT', 'SUBMITTED'
  final int? experienceMonths;
  final dynamic expectedSalary;
  final String? salaryPeriod;
  final List<String> languages;
  final WorkerAddressModel? address;
  final EmergencyContactModel? emergencyContact;
  final PreviousEmployerModel? previousEmployer;
  final List<String> missingForSubmission;
  final List<String> categoryIds;
  final CriminalDeclarationModel? criminalDeclaration;
  final String? applicationReference;
  final String? status;
  final String? createdAt;
  final bool hasProfilePhoto;

  ChargeBasis? get chargeBasis => ChargeBasis.tryParse(salaryPeriod);

  factory WorkerProfileModel.fromJson(Map<String, dynamic> rawJson) {
    final json = (rawJson['data'] is Map<String, dynamic>)
        ? rawJson['data'] as Map<String, dynamic>
        : rawJson;
    return WorkerProfileModel(
      id: json['id'] as String?,
      name: (json['name'] ?? json['fullName'] ?? json['workerName'] ?? '')
          as String,
      mobile: json['mobile'] as String?,
      dateOfBirth: (json['dateOfBirth'] ?? json['dob']) as String?,
      gender: json['gender'] as String?,
      onboardingStatus: json['onboardingStatus'] as String?,
      experienceMonths: json['experienceMonths'] as int?,
      expectedSalary: json['expectedSalary'],
      salaryPeriod: ChargeBasis.fromJson(json)?.apiValue,
      languages:
          (json['languages'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      address: json['address'] != null
          ? WorkerAddressModel.fromJson(json['address'] as Map<String, dynamic>)
          : null,
      emergencyContact: json['emergencyContact'] != null
          ? EmergencyContactModel.fromJson(
              json['emergencyContact'] as Map<String, dynamic>,
            )
          : null,
      previousEmployer: json['previousEmployer'] != null
          ? PreviousEmployerModel.fromJson(
              json['previousEmployer'] as Map<String, dynamic>,
            )
          : null,
      missingForSubmission:
          (json['missingForSubmission'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      categoryIds:
          (json['categoryIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          (json['categories'] as List<dynamic>?)
              ?.map(
                (e) => e is Map ? (e['id']?.toString() ?? '') : e.toString(),
              )
              .where((e) => e.isNotEmpty)
              .toList() ??
          [],
      criminalDeclaration: json['criminalDeclaration'] != null
          ? CriminalDeclarationModel.fromJson(
              json['criminalDeclaration'] as Map<String, dynamic>,
            )
          : null,
      applicationReference: json['applicationReference'] as String?,
      status: json['status'] as String?,
      createdAt: (json['createdAt'] ?? json['created_at']) as String?,
      hasProfilePhoto: (json['hasProfilePhoto'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'name': name,
    if (mobile != null) 'mobile': mobile,
    if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
    if (gender != null) 'gender': gender,
    if (onboardingStatus != null) 'onboardingStatus': onboardingStatus,
    if (experienceMonths != null) 'experienceMonths': experienceMonths,
    if (expectedSalary != null) 'expectedSalary': expectedSalary,
    if (salaryPeriod != null) 'salaryPeriod': salaryPeriod,
    'languages': languages,
    if (address != null) 'address': address!.toJson(),
    if (emergencyContact != null)
      'emergencyContact': emergencyContact!.toJson(),
    if (previousEmployer != null)
      'previousEmployer': previousEmployer!.toJson(),
    if (criminalDeclaration != null)
      'criminalDeclaration': criminalDeclaration!.toJson(),
    if (missingForSubmission.isNotEmpty)
      'missingForSubmission': missingForSubmission,
    if (categoryIds.isNotEmpty) 'categoryIds': categoryIds,
    if (applicationReference != null)
      'applicationReference': applicationReference,
    if (status != null) 'status': status,
    if (createdAt != null) 'createdAt': createdAt,
  };

  WorkerProfileModel copyWith({
    String? id,
    String? name,
    String? mobile,
    String? dateOfBirth,
    String? gender,
    String? onboardingStatus,
    int? experienceMonths,
    dynamic expectedSalary,
    String? salaryPeriod,
    List<String>? languages,
    WorkerAddressModel? address,
    EmergencyContactModel? emergencyContact,
    PreviousEmployerModel? previousEmployer,
    List<String>? missingForSubmission,
    List<String>? categoryIds,
    CriminalDeclarationModel? criminalDeclaration,
    String? applicationReference,
    String? status,
    String? createdAt,
  }) {
    return WorkerProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      onboardingStatus: onboardingStatus ?? this.onboardingStatus,
      experienceMonths: experienceMonths ?? this.experienceMonths,
      expectedSalary: expectedSalary ?? this.expectedSalary,
      salaryPeriod: salaryPeriod ?? this.salaryPeriod,
      languages: languages ?? this.languages,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      previousEmployer: previousEmployer ?? this.previousEmployer,
      missingForSubmission: missingForSubmission ?? this.missingForSubmission,
      categoryIds: categoryIds ?? this.categoryIds,
      criminalDeclaration: criminalDeclaration ?? this.criminalDeclaration,
      applicationReference: applicationReference ?? this.applicationReference,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class WorkerAddressModel {
  const WorkerAddressModel({
    required this.line,
    required this.area,
    required this.city,
    required this.pincode,
  });

  final String line;
  final String area;
  final String city;
  final String pincode;

  factory WorkerAddressModel.fromJson(Map<String, dynamic> json) {
    return WorkerAddressModel(
      line: (json['line'] ?? '') as String,
      area: (json['area'] ?? '') as String,
      city: (json['city'] ?? '') as String,
      pincode: (json['pincode'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'line': line,
    'area': area,
    'city': city,
    'pincode': pincode,
  };
}

class EmergencyContactModel {
  const EmergencyContactModel({required this.name, required this.mobile});

  final String name;
  final String mobile;

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      name: (json['name'] ?? '') as String,
      mobile: (json['mobile'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'mobile': mobile};
}

class PreviousEmployerModel {
  const PreviousEmployerModel({required this.name, required this.mobile});

  final String name;
  final String mobile;

  factory PreviousEmployerModel.fromJson(Map<String, dynamic> json) {
    return PreviousEmployerModel(
      name: (json['name'] ?? '') as String,
      mobile: (json['mobile'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'mobile': mobile};
}

class CriminalDeclarationModel {
  const CriminalDeclarationModel({
    required this.hasCriminalRecord,
    this.details,
    required this.acceptedAt,
  });

  final bool hasCriminalRecord;
  final String? details;
  final String acceptedAt;

  factory CriminalDeclarationModel.fromJson(Map<String, dynamic> json) {
    return CriminalDeclarationModel(
      hasCriminalRecord: (json['hasCriminalRecord'] as bool?) ?? false,
      details: json['details'] as String?,
      acceptedAt: (json['acceptedAt'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'hasCriminalRecord': hasCriminalRecord,
    if (details != null) 'details': details,
    'acceptedAt': acceptedAt,
  };
}
