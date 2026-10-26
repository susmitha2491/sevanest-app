import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

class WorkProfileScreen extends ConsumerStatefulWidget {
  const WorkProfileScreen({super.key});

  @override
  ConsumerState<WorkProfileScreen> createState() => _WorkProfileScreenState();
}

class _WorkProfileScreenState extends ConsumerState<WorkProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(workProfileStateProvider.notifier).loadData();
    });
  }

  void _openEditRolesSheet(
    WorkProfileModel profile,
    List<Map<String, dynamic>> categories,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          _EditRolesBottomSheet(profile: profile, categories: categories),
    );
  }

  void _openEditPreferencesSheet(
    WorkProfileModel profile,
    List<Map<String, dynamic>> areas,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          _EditPreferencesBottomSheet(profile: profile, areas: areas),
    );
  }

  void _openEditDetailsSheet(WorkProfileModel profile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditDetailsBottomSheet(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workProfileStateProvider);
    final profile = state.profile;

    ref.listen(workProfileStateProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      if (next.successMessage != null &&
          next.successMessage != prev?.successMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.successMessage!),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textNavy,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Work Profile & Skills',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textHeadline,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () =>
                ref.read(workProfileStateProvider.notifier).loadData(),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overview Header Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(8),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primarySurface,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.badge_outlined,
                                      color: AppColors.primaryDark,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.name.isNotEmpty
                                            ? profile.name
                                            : 'Verified Partner',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textHeadline,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Service Category & Preferences',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySurface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'ACTIVE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Your profile is matched with customer requests based on these verified skills, languages, and cluster preferences.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textBody,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 1: Roles & Experience
                    _ProfileGroupCard(
                      title: 'Roles & Experience',
                      subtitle: 'Work you are qualified and available for',
                      icon: Icons.cleaning_services_rounded,
                      onEdit: () => _openEditRolesSheet(
                        profile,
                        state.availableCategories,
                      ),
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: profile.categoryNames.isNotEmpty
                              ? profile.categoryNames
                                    .map(
                                      (cat) => Chip(
                                        label: Text(
                                          cat,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                        backgroundColor: AppColors.primaryLight
                                            .withAlpha(90),
                                        side: BorderSide.none,
                                      ),
                                    )
                                    .toList()
                              : [
                                  const Text(
                                    'No roles selected yet',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Experience: ${profile.experienceYears} Years',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textHeadline,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Section 2: Spoken Languages & Expected Salary
                    _ProfileGroupCard(
                      title: 'Languages & Salary',
                      subtitle:
                          'Communication and monthly retainer expectation',
                      icon: Icons.translate_rounded,
                      onEdit: () => _openEditDetailsSheet(profile),
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Languages',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profile.languages.isNotEmpty
                                        ? profile.languages.join(', ')
                                        : 'English, Hindi',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Expected Monthly Salary',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profile.expectedSalary > 0
                                        ? '₹${profile.expectedSalary} / month'
                                        : '₹18,000 / month',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Section 3: Areas & Availability
                    _ProfileGroupCard(
                      title: 'Work Areas & Schedule',
                      subtitle:
                          'Operational clusters, shift hours and contract type',
                      icon: Icons.location_on_outlined,
                      onEdit: () => _openEditPreferencesSheet(
                        profile,
                        state.availableAreas,
                      ),
                      children: [
                        const Text(
                          'Preferred Service Areas:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: profile.areaNames.isNotEmpty
                              ? profile.areaNames
                                    .map(
                                      (area) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: AppColors.borderLight,
                                          ),
                                        ),
                                        child: Text(
                                          area,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textHeadline,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList()
                              : [
                                  const Text(
                                    'Kukatpally, Madhapur, Hyderabad',
                                    style: TextStyle(
                                      color: AppColors.textBody,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Engagement Preference',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profile.engagementPreference
                                        .toDisplayLabel(),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Shift Timings',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profile.timeWindows.isNotEmpty
                                        ? '${profile.timeWindows.first['start']} - ${profile.timeWindows.first['end']}'
                                        : '08:00 AM - 06:00 PM',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ProfileGroupCard extends StatelessWidget {
  const _ProfileGroupCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onEdit,
    required this.children,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onEdit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                ),
                child: const Text(
                  'Edit',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.borderLight, height: 1),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

// ----------------- EDIT ROLES BOTTOM SHEET -----------------
class _EditRolesBottomSheet extends ConsumerStatefulWidget {
  const _EditRolesBottomSheet({
    required this.profile,
    required this.categories,
  });

  final WorkProfileModel profile;
  final List<Map<String, dynamic>> categories;

  @override
  ConsumerState<_EditRolesBottomSheet> createState() =>
      _EditRolesBottomSheetState();
}

class _EditRolesBottomSheetState extends ConsumerState<_EditRolesBottomSheet> {
  late List<String> _selectedIds;
  late int _experienceYears;
  String? _rolesError;
  String? _experienceError;

  @override
  void initState() {
    super.initState();
    _selectedIds = List.from(widget.profile.categoryIds);
    _experienceYears = widget.profile.experienceYears > 0
        ? widget.profile.experienceYears
        : 3;
  }

  bool _validate() {
    bool isValid = true;
    setState(() {
      if (_selectedIds.isEmpty) {
        _rolesError = 'Select at least one option.';
        isValid = false;
      } else {
        _rolesError = null;
      }

      if (_experienceYears < 0) {
        _experienceError = 'Enter a valid number of years of experience.';
        isValid = false;
      } else {
        _experienceError = null;
      }
    });
    return isValid;
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;

    final success = await ref
        .read(workProfileStateProvider.notifier)
        .updateRoles(_selectedIds);
    if (success && mounted) {
      await ref
          .read(workProfileStateProvider.notifier)
          .updateProfileDetails(
            experienceYears: _experienceYears,
            languages: widget.profile.languages.isNotEmpty
                ? widget.profile.languages
                : ['en'],
            expectedSalary: widget.profile.expectedSalary > 0
                ? widget.profile.expectedSalary
                : 18000,
          );
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(workProfileStateProvider).isSaving;

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Edit Roles & Experience',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Select Roles',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.categories.map((cat) {
                final id = cat['id'].toString();
                final name = cat['name']?.toString() ?? 'Service';
                final isSelected = _selectedIds.contains(id);
                return FilterChip(
                  label: Text(name),
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  checkmarkColor: AppColors.primaryDark,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedIds.add(id);
                        _rolesError = null;
                      } else {
                        _selectedIds.remove(id);
                        if (_selectedIds.isEmpty) {
                          _rolesError = 'Select at least one option.';
                        }
                      }
                    });
                  },
                );
              }).toList(),
            ),
            if (_rolesError != null) ...[
              const SizedBox(height: 4),
              Text(
                _rolesError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Years of Experience',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    color: AppColors.primary,
                  ),
                  onPressed: _experienceYears > 0
                      ? () {
                          setState(() {
                            _experienceYears--;
                            _experienceError = null;
                          });
                        }
                      : null,
                ),
                Text(
                  '$_experienceYears Years',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                  ),
                  onPressed: () {
                    setState(() {
                      _experienceYears++;
                      _experienceError = null;
                    });
                  },
                ),
              ],
            ),
            if (_experienceError != null) ...[
              const SizedBox(height: 4),
              Text(
                _experienceError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      )
                    : const Text(
                        'Save Roles & Experience',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- EDIT PREFERENCES BOTTOM SHEET -----------------
class _EditPreferencesBottomSheet extends ConsumerStatefulWidget {
  const _EditPreferencesBottomSheet({
    required this.profile,
    required this.areas,
  });

  final WorkProfileModel profile;
  final List<Map<String, dynamic>> areas;

  @override
  ConsumerState<_EditPreferencesBottomSheet> createState() =>
      _EditPreferencesBottomSheetState();
}

class _EditPreferencesBottomSheetState
    extends ConsumerState<_EditPreferencesBottomSheet> {
  late List<String> _selectedAreaIds;
  late String _engagementPreference;
  String? _areaError;
  String? _preferenceError;

  @override
  void initState() {
    super.initState();
    _selectedAreaIds = List.from(widget.profile.areaIds);
    _engagementPreference = widget.profile.engagementPreference.isNotEmpty
        ? widget.profile.engagementPreference
        : 'FULL_TIME';
  }

  bool _validate() {
    bool isValid = true;
    setState(() {
      if (_selectedAreaIds.isEmpty) {
        _areaError = 'Select at least one option.';
        isValid = false;
      } else {
        _areaError = null;
      }

      if (_engagementPreference.isEmpty) {
        _preferenceError = 'Select at least one option.';
        isValid = false;
      } else {
        _preferenceError = null;
      }
    });
    return isValid;
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;

    final windows = widget.profile.timeWindows.isNotEmpty
        ? widget.profile.timeWindows
        : [
            {'start': '08:00', 'end': '18:00'},
          ];

    final success = await ref
        .read(workProfileStateProvider.notifier)
        .updateAvailability(
          engagementPreference: _engagementPreference,
          areaIds: _selectedAreaIds,
          timeWindows: windows,
        );
    if (success && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(workProfileStateProvider).isSaving;

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Edit Areas & Preference',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Select Service Areas',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.areas.map((area) {
                final id = area['id'].toString();
                final name = area['name']?.toString() ?? 'Area';
                final isSelected = _selectedAreaIds.contains(id);
                return FilterChip(
                  label: Text(name),
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  checkmarkColor: AppColors.primaryDark,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedAreaIds.add(id);
                        _areaError = null;
                      } else {
                        _selectedAreaIds.remove(id);
                        if (_selectedAreaIds.isEmpty) {
                          _areaError = 'Select at least one option.';
                        }
                      }
                    });
                  },
                );
              }).toList(),
            ),
            if (_areaError != null) ...[
              const SizedBox(height: 4),
              Text(
                _areaError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Engagement Type',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['FULL_TIME', 'PART_TIME', 'LIVE_IN'].map((pref) {
                final isSelected = _engagementPreference == pref;
                return ChoiceChip(
                  label: Text(pref.toDisplayLabel()),
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _engagementPreference = pref;
                        _preferenceError = null;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            if (_preferenceError != null) ...[
              const SizedBox(height: 4),
              Text(
                _preferenceError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      )
                    : const Text(
                        'Save Preferences',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- EDIT DETAILS (LANGUAGES & SALARY) BOTTOM SHEET -----------------
class _EditDetailsBottomSheet extends ConsumerStatefulWidget {
  const _EditDetailsBottomSheet({required this.profile});

  final WorkProfileModel profile;

  @override
  ConsumerState<_EditDetailsBottomSheet> createState() =>
      _EditDetailsBottomSheetState();
}

class _EditDetailsBottomSheetState
    extends ConsumerState<_EditDetailsBottomSheet> {
  late List<String> _selectedLanguages;
  late TextEditingController _salaryController;
  String? _languagesError;
  String? _salaryError;

  static const List<String> _commonLanguages = [
    'English',
    'Hindi',
    'Telugu',
    'Tamil',
    'Kannada',
  ];

  @override
  void initState() {
    super.initState();
    _selectedLanguages = List.from(
      widget.profile.languages.isNotEmpty ? widget.profile.languages : ['en'],
    );
    _salaryController = TextEditingController(
      text: widget.profile.expectedSalary > 0
          ? widget.profile.expectedSalary.toString()
          : '18000',
    );
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  bool _validate() {
    bool isValid = true;
    final salaryVal = int.tryParse(_salaryController.text.trim());
    setState(() {
      if (_selectedLanguages.isEmpty) {
        _languagesError = 'Select at least one option.';
        isValid = false;
      } else {
        _languagesError = null;
      }

      if (salaryVal == null || salaryVal <= 0) {
        _salaryError = 'Enter a valid expected salary.';
        isValid = false;
      } else {
        _salaryError = null;
      }
    });
    return isValid;
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;
    final salary = int.parse(_salaryController.text.trim());

    final success = await ref
        .read(workProfileStateProvider.notifier)
        .updateProfileDetails(
          experienceYears: widget.profile.experienceYears > 0
              ? widget.profile.experienceYears
              : 3,
          languages: _selectedLanguages,
          expectedSalary: salary,
        );
    if (success && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(workProfileStateProvider).isSaving;

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Edit Languages & Salary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Spoken Languages',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _commonLanguages.map((lang) {
                final isSelected =
                    _selectedLanguages.contains(lang) ||
                    _selectedLanguages.contains(
                      lang.toLowerCase().substring(0, 2),
                    );
                return FilterChip(
                  label: Text(lang),
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  checkmarkColor: AppColors.primaryDark,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedLanguages.add(lang);
                        _languagesError = null;
                      } else {
                        _selectedLanguages.remove(lang);
                        _selectedLanguages.remove(
                          lang.toLowerCase().substring(0, 2),
                        );
                        if (_selectedLanguages.isEmpty) {
                          _languagesError = 'Select at least one option.';
                        }
                      }
                    });
                  },
                );
              }).toList(),
            ),
            if (_languagesError != null) ...[
              const SizedBox(height: 4),
              Text(
                _languagesError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Expected Monthly Salary (₹)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _salaryController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 18000',
                prefixText: '₹ ',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                errorText: _salaryError,
              ),
              onChanged: (_) {
                if (_salaryError != null) {
                  setState(() => _salaryError = null);
                }
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      )
                    : const Text(
                        'Save Details',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
