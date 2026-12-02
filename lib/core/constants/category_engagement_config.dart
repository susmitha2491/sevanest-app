/// Category-Specific Engagement Configuration
/// Source of Truth: SevaNest Worker App Engagement Specification
class EngagementOption {
  final String value;
  final String label;

  const EngagementOption({required this.value, required this.label});
}

class CategoryEngagementConfig {
  final String categoryName;
  final String exampleRequirement;
  final List<EngagementOption> allowedEngagements;

  const CategoryEngagementConfig({
    required this.categoryName,
    required this.exampleRequirement,
    required this.allowedEngagements,
  });

  static const List<CategoryEngagementConfig> all = [
    CategoryEngagementConfig(
      categoryName: 'House Maid',
      exampleRequirement: 'Cleaning, utensils, basic household support',
      allowedEngagements: [
        EngagementOption(value: 'PART_TIME', label: 'Part-time'),
        EngagementOption(value: 'FULL_TIME', label: 'Full-time'),
        EngagementOption(value: 'LIVE_IN', label: 'Live-in'),
      ],
    ),
    CategoryEngagementConfig(
      categoryName: 'Driver',
      exampleRequirement: 'Personal/family driver, temporary driver',
      allowedEngagements: [
        EngagementOption(value: 'HOURLY', label: 'Hourly'),
        EngagementOption(value: 'DAILY', label: 'Daily'),
        EngagementOption(value: 'MONTHLY', label: 'Monthly'),
      ],
    ),
    CategoryEngagementConfig(
      categoryName: 'Cook',
      exampleRequirement: 'Breakfast/lunch/dinner preparation',
      allowedEngagements: [
        EngagementOption(value: 'PART_TIME', label: 'Part-time'),
        EngagementOption(value: 'MONTHLY', label: 'Monthly'),
      ],
    ),
    CategoryEngagementConfig(
      categoryName: 'Babysitter',
      exampleRequirement: 'Child supervision and basic care',
      allowedEngagements: [
        EngagementOption(value: 'HOURLY', label: 'Hourly'),
        EngagementOption(value: 'FULL_TIME', label: 'Full-time'),
      ],
    ),
    CategoryEngagementConfig(
      categoryName: 'Elderly Care Helper',
      exampleRequirement: 'Non-clinical assistance and companionship',
      allowedEngagements: [
        EngagementOption(value: 'SHIFT', label: 'Shift'),
        EngagementOption(value: 'FULL_TIME', label: 'Full-time'),
      ],
    ),
    CategoryEngagementConfig(
      categoryName: 'Cleaning Helper',
      exampleRequirement: 'Deep/basic cleaning assistance',
      allowedEngagements: [
        EngagementOption(value: 'ONE_TIME', label: 'One-time'),
        EngagementOption(value: 'HOURLY', label: 'Hourly'),
      ],
    ),
  ];

  static CategoryEngagementConfig resolve(String? nameOrId) {
    if (nameOrId == null || nameOrId.trim().isEmpty) {
      return all.first;
    }
    final q = nameOrId.trim().toLowerCase();

    // Match exact or common aliases
    if (q.contains('driver')) {
      return all.firstWhere((c) => c.categoryName == 'Driver');
    }
    if (q.contains('cook') || q.contains('chef')) {
      return all.firstWhere((c) => c.categoryName == 'Cook');
    }
    if (q.contains('baby') || q.contains('nanny') || q.contains('child')) {
      return all.firstWhere((c) => c.categoryName == 'Babysitter');
    }
    if (q.contains('elder')) {
      return all.firstWhere((c) => c.categoryName == 'Elderly Care Helper');
    }
    if (q.contains('cleaning helper') || q.contains('house cleaning') || q.contains('deep cleaning')) {
      return all.firstWhere((c) => c.categoryName == 'Cleaning Helper');
    }
    if (q.contains('maid') || q.contains('housekeeping') || q.contains('household')) {
      return all.firstWhere((c) => c.categoryName == 'House Maid');
    }

    for (final cfg in all) {
      if (cfg.categoryName.toLowerCase() == q ||
          cfg.categoryName.toLowerCase().contains(q) ||
          q.contains(cfg.categoryName.toLowerCase())) {
        return cfg;
      }
    }

    return all.first;
  }

  static String labelForEngagement(String value) {
    final normalized = value.trim().toUpperCase();
    for (final cfg in all) {
      for (final opt in cfg.allowedEngagements) {
        if (opt.value == normalized) return opt.label;
      }
    }
    switch (normalized) {
      case 'PART_TIME':
        return 'Part-time';
      case 'FULL_TIME':
        return 'Full-time';
      case 'LIVE_IN':
        return 'Live-in';
      case 'HOURLY':
        return 'Hourly';
      case 'DAILY':
        return 'Daily';
      case 'MONTHLY':
        return 'Monthly';
      case 'SHIFT':
        return 'Shift';
      case 'ONE_TIME':
        return 'One-time';
      default:
        return value;
    }
  }

  /// Resolves the allowed PRD engagement options across one or more categories,
  /// preferring backend-configured `allowedEngagements`/`engagements` when non-empty.
  static CategoryEngagementConfig resolveMany(
    List<String> namesOrIds, {
    List<Map<String, dynamic>>? backendCategories,
  }) {
    if (namesOrIds.isEmpty) {
      return all.first;
    }

    final resolvedConfigs = <CategoryEngagementConfig>[];
    final combinedOptions = <String, EngagementOption>{};

    for (final raw in namesOrIds) {
      final q = raw.trim().toLowerCase();
      if (q.isEmpty) continue;

      Map<String, dynamic>? backendMatch;
      String? resolvedName;
      if (backendCategories != null) {
        for (final cat in backendCategories) {
          final id = (cat['id'] ?? '').toString().trim().toLowerCase();
          final code = (cat['code'] ?? '').toString().trim().toLowerCase();
          final name = (cat['name'] ?? cat['label'] ?? '').toString().trim();
          if (id == q || code == q || name.toLowerCase() == q) {
            backendMatch = cat;
            if (name.isNotEmpty) resolvedName = name;
            break;
          }
        }
      }

      final cfg = resolve(resolvedName ?? raw);
      resolvedConfigs.add(cfg);

      final rawBackendEngagements =
          (backendMatch?['allowedEngagements'] as List?) ??
          (backendMatch?['engagements'] as List?);
      if (rawBackendEngagements != null && rawBackendEngagements.isNotEmpty) {
        for (final item in rawBackendEngagements) {
          final val = item.toString().trim().toUpperCase();
          if (val.isNotEmpty) {
            combinedOptions.putIfAbsent(
              val,
              () => EngagementOption(value: val, label: labelForEngagement(val)),
            );
          }
        }
      } else {
        for (final opt in cfg.allowedEngagements) {
          combinedOptions.putIfAbsent(opt.value, () => opt);
        }
      }
    }

    if (resolvedConfigs.isEmpty) {
      return all.first;
    }
    if (resolvedConfigs.length == 1 && combinedOptions.isNotEmpty) {
      return CategoryEngagementConfig(
        categoryName: resolvedConfigs.first.categoryName,
        exampleRequirement: resolvedConfigs.first.exampleRequirement,
        allowedEngagements: combinedOptions.values.toList(growable: false),
      );
    }

    final uniqueNames = <String>{};
    final uniqueReqs = <String>{};
    for (final c in resolvedConfigs) {
      uniqueNames.add(c.categoryName);
      uniqueReqs.add(c.exampleRequirement);
    }
    return CategoryEngagementConfig(
      categoryName: uniqueNames.join(', '),
      exampleRequirement: uniqueReqs.join(' • '),
      allowedEngagements: combinedOptions.values.toList(growable: false),
    );
  }

  static const List<AvailabilityTimeSlot> defaultTimeSlots = [
    AvailabilityTimeSlot(
      label: 'Morning',
      start: '06:00',
      end: '12:00',
      subtitle: 'Early morning & commute hours',
    ),
    AvailabilityTimeSlot(
      label: 'Afternoon',
      start: '12:00',
      end: '17:00',
      subtitle: 'Midday household coverage',
    ),
    AvailabilityTimeSlot(
      label: 'Evening',
      start: '17:00',
      end: '22:00',
      subtitle: 'Evening & return-home hours',
    ),
    AvailabilityTimeSlot(
      label: 'Flexible',
      start: '08:00',
      end: '20:00',
      subtitle: 'Broad daytime availability',
    ),
  ];

  static const Map<String, List<AvailabilityTimeSlot>> _roleTimeSlots = {
    'Cook': [
      AvailabilityTimeSlot(
        label: 'Morning (Breakfast)',
        start: '06:00',
        end: '10:00',
        subtitle: 'Breakfast & tiffin preparation',
      ),
      AvailabilityTimeSlot(
        label: 'Midday (Lunch)',
        start: '10:30',
        end: '14:30',
        subtitle: 'Lunch cooking & kitchen prep',
      ),
      AvailabilityTimeSlot(
        label: 'Evening (Dinner)',
        start: '17:00',
        end: '21:00',
        subtitle: 'Dinner & evening meal prep',
      ),
      AvailabilityTimeSlot(
        label: 'Full Day Kitchen',
        start: '07:00',
        end: '20:00',
        subtitle: 'Breakfast, lunch & dinner shifts',
      ),
    ],
    'House Maid': [
      AvailabilityTimeSlot(
        label: 'Morning',
        start: '06:00',
        end: '12:00',
        subtitle: 'Morning cleaning & daily chores',
      ),
      AvailabilityTimeSlot(
        label: 'Afternoon',
        start: '12:00',
        end: '17:00',
        subtitle: 'Midday household upkeep',
      ),
      AvailabilityTimeSlot(
        label: 'Evening',
        start: '17:00',
        end: '21:00',
        subtitle: 'Evening tidying & kitchen help',
      ),
      AvailabilityTimeSlot(
        label: 'Full Day',
        start: '08:00',
        end: '18:00',
        subtitle: 'Full-day domestic support',
      ),
    ],
    'Driver': [
      AvailabilityTimeSlot(
        label: 'Morning Commute',
        start: '07:00',
        end: '12:00',
        subtitle: 'Office, school & morning trips',
      ),
      AvailabilityTimeSlot(
        label: 'Daytime Duty',
        start: '09:00',
        end: '18:00',
        subtitle: 'Standard daytime driving',
      ),
      AvailabilityTimeSlot(
        label: 'Evening / Late',
        start: '17:00',
        end: '22:00',
        subtitle: 'Evening commutes & pickups',
      ),
      AvailabilityTimeSlot(
        label: 'Extended Duty',
        start: '07:00',
        end: '21:00',
        subtitle: 'Full-day chauffeur availability',
      ),
    ],
    'Babysitter': [
      AvailabilityTimeSlot(
        label: 'Morning Care',
        start: '08:00',
        end: '13:00',
        subtitle: 'Morning childcare & routines',
      ),
      AvailabilityTimeSlot(
        label: 'Afternoon Care',
        start: '13:00',
        end: '18:00',
        subtitle: 'After-school supervision',
      ),
      AvailabilityTimeSlot(
        label: 'Evening Care',
        start: '18:00',
        end: '22:00',
        subtitle: 'Evening & bedtime care',
      ),
      AvailabilityTimeSlot(
        label: 'Full Day Care',
        start: '08:00',
        end: '18:00',
        subtitle: 'Full-day childcare support',
      ),
    ],
    'Elderly Care Helper': [
      AvailabilityTimeSlot(
        label: 'Morning Care',
        start: '06:00',
        end: '14:00',
        subtitle: 'Morning hygiene, meals & meds',
      ),
      AvailabilityTimeSlot(
        label: 'Evening Care',
        start: '14:00',
        end: '22:00',
        subtitle: 'Afternoon & dinner assistance',
      ),
      AvailabilityTimeSlot(
        label: 'Late Night Care',
        start: '18:00',
        end: '24:00',
        subtitle: 'Evening-to-midnight supervision',
      ),
      AvailabilityTimeSlot(
        label: 'Full Day Care',
        start: '08:00',
        end: '20:00',
        subtitle: 'Daytime companion & mobility support',
      ),
    ],
    'Cleaning Helper': [
      AvailabilityTimeSlot(
        label: 'Morning',
        start: '07:00',
        end: '12:00',
        subtitle: 'Morning deep clean & rooms',
      ),
      AvailabilityTimeSlot(
        label: 'Afternoon',
        start: '12:00',
        end: '17:00',
        subtitle: 'Midday house & office cleaning',
      ),
      AvailabilityTimeSlot(
        label: 'Evening',
        start: '17:00',
        end: '21:00',
        subtitle: 'Post-work cleanups',
      ),
      AvailabilityTimeSlot(
        label: 'Flexible',
        start: '08:00',
        end: '20:00',
        subtitle: 'Multi-slot cleaning jobs',
      ),
    ],
  };

  static String? _canonicalRoleName(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    if (normalized.contains('cook') || normalized.contains('chef')) {
      return 'Cook';
    }
    if (normalized.contains('driver') || normalized.contains('chauffeur')) {
      return 'Driver';
    }
    if (normalized.contains('babysit') ||
        normalized.contains('nanny') ||
        normalized.contains('child')) {
      return 'Babysitter';
    }
    if (normalized.contains('elder') ||
        normalized.contains('senior') ||
        normalized.contains('patient')) {
      return 'Elderly Care Helper';
    }
    if (normalized.contains('clean')) {
      return 'Cleaning Helper';
    }
    if (normalized.contains('maid') ||
        normalized.contains('domestic') ||
        normalized.contains('house')) {
      return 'House Maid';
    }
    return null;
  }

  /// Resolves display role names from known category names and/or category IDs.
  static List<String> resolveRoleNames({
    List<String> categoryIds = const [],
    List<String> categoryNames = const [],
    List<Map<String, dynamic>> categories = const [],
  }) {
    final resolved = <String>[];
    final seen = <String>{};

    void addRole(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) {
        resolved.add(trimmed);
      }
    }

    for (final name in categoryNames) {
      addRole(name);
    }

    if (categoryIds.isNotEmpty && categories.isNotEmpty) {
      final byId = <String, String>{};
      for (final category in categories) {
        final id = category['id']?.toString().trim() ?? '';
        final name = category['name']?.toString().trim() ?? '';
        if (id.isNotEmpty && name.isNotEmpty) {
          byId[id] = name;
        }
      }
      for (final id in categoryIds) {
        final match = byId[id.trim()];
        if (match != null) {
          addRole(match);
        }
      }
    }

    return resolved;
  }

  /// Returns deduplicated availability slots tailored to selected working roles.
  static List<AvailabilityTimeSlot> recommendedTimeSlotsForRoles(
    List<String> roleNames, {
    List<String> roleCategoryIds = const [],
    List<Map<String, dynamic>> categories = const [],
  }) {
    final names = resolveRoleNames(
      categoryIds: roleCategoryIds,
      categoryNames: roleNames,
      categories: categories,
    );
    final canonicalRoles = <String>[];
    for (final name in names) {
      final canonical = _canonicalRoleName(name);
      if (canonical != null && !canonicalRoles.contains(canonical)) {
        canonicalRoles.add(canonical);
      }
    }
    if (canonicalRoles.isEmpty) {
      return defaultTimeSlots;
    }

    final merged = <String, AvailabilityTimeSlot>{};
    for (final role in canonicalRoles) {
      final slots = _roleTimeSlots[role] ?? const <AvailabilityTimeSlot>[];
      for (final slot in slots) {
        merged.putIfAbsent('${slot.start}-${slot.end}', () => slot);
      }
    }
    return merged.isEmpty
        ? defaultTimeSlots
        : merged.values.toList(growable: false);
  }

  /// Half-hour options matching OpenAPI `TimeWindowDto` (`HH:mm`, `24:00` max).
  static List<String> get timePickerOptions => List.generate(49, (index) {
        final totalMinutes = index * 30;
        final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
        final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
        return '$hours:$minutes';
      }, growable: false);

  static int? parseTimeMinutes(String value) {
    final trimmed = value.trim();
    final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(trimmed);
    if (match == null) return null;
    final hours = int.tryParse(match.group(1)!);
    final minutes = int.tryParse(match.group(2)!);
    if (hours == null || minutes == null) return null;
    if (hours == 24 && minutes == 0) return 24 * 60;
    if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59) return null;
    return hours * 60 + minutes;
  }

  /// Validates an availability time range (`start < end`, `00:00..24:00`).
  static String? validateTimeRange(String start, String end) {
    final startMin = parseTimeMinutes(start);
    final endMin = parseTimeMinutes(end);
    if (startMin == null || endMin == null) {
      return 'Select valid start and end times in HH:mm format.';
    }
    if (startMin >= 24 * 60) {
      return 'Start time must be before 24:00.';
    }
    if (endMin <= startMin) {
      return 'End time must be after start time.';
    }
    return null;
  }

  static String formatTimeWindow(Map<String, dynamic> window) {
    final start = window['start']?.toString().trim() ?? '';
    final end = window['end']?.toString().trim() ?? '';
    if (start.isEmpty || end.isEmpty) return '';
    return '$start - $end';
  }
}

class AvailabilityTimeSlot {
  final String label;
  final String start;
  final String end;
  final String subtitle;

  const AvailabilityTimeSlot({
    required this.label,
    required this.start,
    required this.end,
    required this.subtitle,
  });

  String get timeKey => '$start-$end';
}
