class WorkerProfileModel {
  const WorkerProfileModel({
    required this.name,
    this.id,
    this.mobile,
    this.onboardingStatus,
    this.experienceMonths,
    this.expectedSalary,
    this.languages = const [],
    this.address,
    this.emergencyContact,
    this.previousEmployer,
    this.missingForSubmission = const [],
    this.categoryIds = const [],
    this.criminalDeclaration,
    this.applicationReference,
    this.status,
  });

  final String? id;
  final String name;
  final String? mobile;
  final String? onboardingStatus; // 'DRAFT', 'SUBMITTED'
  final int? experienceMonths;
  final dynamic expectedSalary;
  final List<String> languages;
  final WorkerAddressModel? address;
  final EmergencyContactModel? emergencyContact;
  final PreviousEmployerModel? previousEmployer;
  final List<String> missingForSubmission;
  final List<String> categoryIds;
  final CriminalDeclarationModel? criminalDeclaration;
  final String? applicationReference;
  final String? status;

  factory WorkerProfileModel.fromJson(Map<String, dynamic> json) {
    return WorkerProfileModel(
      id: json['id'] as String?,
      name: (json['name'] ?? '') as String,
      mobile: json['mobile'] as String?,
      onboardingStatus: json['onboardingStatus'] as String?,
      experienceMonths: json['experienceMonths'] as int?,
      expectedSalary: json['expectedSalary'],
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
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'name': name,
    if (mobile != null) 'mobile': mobile,
    if (onboardingStatus != null) 'onboardingStatus': onboardingStatus,
    if (experienceMonths != null) 'experienceMonths': experienceMonths,
    if (expectedSalary != null) 'expectedSalary': expectedSalary,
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
  };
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
