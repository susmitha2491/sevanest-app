class WorkProfileModel {
  const WorkProfileModel({
    this.name = '',
    this.categoryIds = const [],
    this.categoryNames = const [],
    this.experienceYears = 0,
    this.languages = const [],
    this.areaIds = const [],
    this.areaNames = const [],
    this.expectedSalary = 0,
    this.timeWindows = const [],
    this.engagementPreference = 'FULL_TIME',
  });

  final String name;
  final List<String> categoryIds;
  final List<String> categoryNames;
  final int experienceYears;
  final List<String> languages;
  final List<String> areaIds;
  final List<String> areaNames;
  final int expectedSalary;
  final List<Map<String, dynamic>> timeWindows;
  final String engagementPreference;

  WorkProfileModel copyWith({
    String? name,
    List<String>? categoryIds,
    List<String>? categoryNames,
    int? experienceYears,
    List<String>? languages,
    List<String>? areaIds,
    List<String>? areaNames,
    int? expectedSalary,
    List<Map<String, dynamic>>? timeWindows,
    String? engagementPreference,
  }) {
    return WorkProfileModel(
      name: name ?? this.name,
      categoryIds: categoryIds ?? this.categoryIds,
      categoryNames: categoryNames ?? this.categoryNames,
      experienceYears: experienceYears ?? this.experienceYears,
      languages: languages ?? this.languages,
      areaIds: areaIds ?? this.areaIds,
      areaNames: areaNames ?? this.areaNames,
      expectedSalary: expectedSalary ?? this.expectedSalary,
      timeWindows: timeWindows ?? this.timeWindows,
      engagementPreference: engagementPreference ?? this.engagementPreference,
    );
  }

  factory WorkProfileModel.fromJson(Map<String, dynamic> json) {
    final exp =
        json['experienceYears'] ??
        ((json['experienceMonths'] is num)
            ? ((json['experienceMonths'] as num) / 12).round()
            : ((json['experience'] is num)
                  ? ((json['experience'] as num) / 12).round()
                  : 0));

    final rawCats = json['categories'] ?? json['categoryIds'] ?? [];
    final categoryIds = <String>[];
    final categoryNames = <String>[];
    if (rawCats is List) {
      for (final c in rawCats) {
        if (c is Map) {
          if (c['id'] != null) categoryIds.add(c['id'].toString());
          if (c['name'] != null) categoryNames.add(c['name'].toString());
        } else if (c != null) {
          categoryIds.add(c.toString());
        }
      }
    }

    final rawAreas = json['areas'] ?? json['areaIds'] ?? [];
    final areaIds = <String>[];
    final areaNames = <String>[];
    if (rawAreas is List) {
      for (final a in rawAreas) {
        if (a is Map) {
          if (a['id'] != null) areaIds.add(a['id'].toString());
          if (a['name'] != null) areaNames.add(a['name'].toString());
        } else if (a != null) {
          areaIds.add(a.toString());
        }
      }
    }

    final rawLangs = json['languages'];
    final languages = <String>[];
    if (rawLangs is List) {
      for (final l in rawLangs) {
        if (l != null) languages.add(l.toString());
      }
    }

    final rawWindows = json['timeWindows'];
    final timeWindows = <Map<String, dynamic>>[];
    if (rawWindows is List) {
      for (final w in rawWindows) {
        if (w is Map<String, dynamic>) {
          timeWindows.add(w);
        } else if (w is Map) {
          timeWindows.add(Map<String, dynamic>.from(w));
        }
      }
    }

    final salary = json['expectedSalary'] is num
        ? (json['expectedSalary'] as num).toInt()
        : (int.tryParse(json['expectedSalary']?.toString() ?? '') ?? 0);

    return WorkProfileModel(
      name: json['name']?.toString() ?? '',
      categoryIds: categoryIds,
      categoryNames: categoryNames,
      experienceYears: exp is num
          ? exp.toInt()
          : (int.tryParse(exp.toString()) ?? 0),
      languages: languages,
      areaIds: areaIds,
      areaNames: areaNames,
      expectedSalary: salary,
      timeWindows: timeWindows,
      engagementPreference:
          json['engagementPreference']?.toString() ?? 'FULL_TIME',
    );
  }
}
