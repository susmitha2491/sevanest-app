import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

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
      if (!mounted) return;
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
    List<Map<String, dynamic>> categories,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditPreferencesBottomSheet(
        profile: profile,
        areas: areas,
        categories: categories,
      ),
    );
  }

  bool _isDetailsSheetOpen = false;

  Future<void> _openEditDetailsSheet(
    WorkProfileModel profile,
    ChargeBasis? initialBasis,
  ) async {
    _isDetailsSheetOpen = true;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditDetailsBottomSheet(
        profile: profile,
        initialBasis: initialBasis,
      ),
    );
    _isDetailsSheetOpen = false;
    if (saved == true && mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppColors.success, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Saved Successfully',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: const Text(
            'Languages and fixing charge updated successfully.',
            style: TextStyle(fontSize: 13.5, color: AppColors.textBody),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workProfileStateProvider);
    final profile = state.profile;

    ref.listen(workProfileStateProvider, (prev, next) {
      if (!mounted) return;
      if (!_isDetailsSheetOpen &&
          next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(next.errorMessage!),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      if (!_isDetailsSheetOpen &&
          next.successMessage != null &&
          next.successMessage != prev?.successMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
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
          onPressed: () => Navigator.of(context).maybePop(),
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
            const Flexible(
              child: Text(
                'Work Profile & Skills',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeadline,
                ),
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
                padding: EdgeInsets.symmetric(
                  horizontal: ResponsiveLayout.horizontalPadding(context),
                  vertical: 12.0,
                ),
                child: ResponsiveContentContainer(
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Row(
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
                                      Expanded(
                                        child: Column(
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
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                                          backgroundColor: AppColors
                                              .primaryLight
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

                      // Section 2: Spoken Languages & Expected Charge
                      _ProfileGroupCard(
                        title: 'Languages & Fixing Charge',
                        subtitle:
                            'Communication and expected rate per chosen basis',
                        icon: Icons.translate_rounded,
                        onEdit: () => _openEditDetailsSheet(
                          profile,
                          state.resolvedChargeBasis,
                        ),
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
                                          ? profile.languages
                                              .map(DisplayFormatters.formatLanguage)
                                              .where((s) => s.isNotEmpty)
                                              .join(', ')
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
                                child: Builder(
                                  builder: (context) {
                                    final resolvedBasis =
                                        state.resolvedChargeBasis;
                                    final displayLabel =
                                        resolvedBasis?.expectedLabel ??
                                        'Expected Charge';
                                    final displayValue =
                                        profile.expectedSalary > 0
                                        ? ChargeBasis.formatAmount(
                                            amount: profile.expectedSalary,
                                            basis: resolvedBasis,
                                          )
                                        : 'Not specified';
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayLabel,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          displayValue,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: profile.expectedSalary > 0
                                                ? AppColors.primary
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                        if (profile.expectedSalary > 0 &&
                                            !state
                                                .isChargeBasisPersistedOnBackend) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            resolvedBasis != null
                                                ? '${resolvedBasis.label} basis is session-only; backend stores numeric amount.'
                                                : 'Period not returned by backend profile API.',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    );
                                  },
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
                          state.availableCategories,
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
                                          ? profile.timeWindows
                                                .map(
                                                  CategoryEngagementConfig
                                                      .formatTimeWindow,
                                                )
                                                .where((s) => s.isNotEmpty)
                                                .join(', ')
                                          : 'Not configured',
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
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textHeadline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: Key('edit_${title.replaceAll(' ', '_')}'),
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
  late final Set<String> _initialSelectedIds;
  late final int _initialExperienceYears;
  String? _rolesError;
  String? _experienceError;

  @override
  void initState() {
    super.initState();
    _selectedIds = List.from(widget.profile.categoryIds);
    _experienceYears = widget.profile.experienceYears > 0
        ? widget.profile.experienceYears
        : 3;
    _initialSelectedIds = Set.from(_selectedIds);
    _initialExperienceYears = _experienceYears;
  }

  bool get _hasChanges {
    final currentIds = _selectedIds.toSet();
    final idsChanged = currentIds.length != _initialSelectedIds.length ||
        !currentIds.containsAll(_initialSelectedIds);
    final expChanged = _experienceYears != _initialExperienceYears;
    return (idsChanged || expChanged) && _selectedIds.isNotEmpty;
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
      if (widget.profile.expectedSalary > 0) {
        await ref
            .read(workProfileStateProvider.notifier)
            .updateProfileDetails(
              experienceYears: _experienceYears,
              languages: widget.profile.languages.isNotEmpty
                  ? widget.profile.languages
                  : ['en'],
              expectedSalary: widget.profile.expectedSalary,
              salaryPeriod: widget.profile.salaryPeriod,
            );
      }
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(workProfileStateProvider).isSaving;

    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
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
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Roles & Experience',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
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
                    label: Text(
                      name,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primaryDark
                            : AppColors.textHeadline,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textHeadline,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13,
                    ),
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
              ResponsiveButtonBox(
                minHeight: 48,
                child: ElevatedButton(
                  key: const Key('saveRolesAndExperienceButton'),
                  onPressed: (isSaving || !_hasChanges) ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Roles & Experience',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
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
    this.categories = const [],
  });

  final WorkProfileModel profile;
  final List<Map<String, dynamic>> areas;
  final List<Map<String, dynamic>> categories;

  @override
  ConsumerState<_EditPreferencesBottomSheet> createState() =>
      _EditPreferencesBottomSheetState();
}

class _EditPreferencesBottomSheetState
    extends ConsumerState<_EditPreferencesBottomSheet> {
  late List<String> _selectedAreaIds;
  late String _engagementPreference;
  late List<Map<String, String>> _selectedTimeWindows;
  late final Set<String> _initialAreaIds;
  late final String _initialEngagementPreference;
  late final Set<String> _initialTimeWindowKeys;
  String? _areaError;
  String? _preferenceError;
  String? _timeWindowError;
  bool _showCustomSlotPicker = false;
  String _customStart = '08:00';
  String _customEnd = '12:00';
  String? _customTimeError;

  static List<Map<String, String>> _normalizeTimeWindows(
    List<Map<String, dynamic>> raw,
  ) {
    final normalized = <Map<String, String>>[];
    final seen = <String>{};
    for (final entry in raw) {
      final start = entry['start']?.toString().trim() ?? '';
      final end = entry['end']?.toString().trim() ?? '';
      if (start.isEmpty || end.isEmpty) continue;
      final key = '$start-$end';
      if (seen.add(key)) {
        normalized.add({'start': start, 'end': end});
      }
    }
    return normalized;
  }

  static Set<String> _timeWindowKeySet(List<Map<String, String>> windows) =>
      windows.map((w) => '${w['start']}-${w['end']}').toSet();

  @override
  void initState() {
    super.initState();
    final initialIds = Set<String>.from(widget.profile.areaIds);
    final areaNamesLower = widget.profile.areaNames.map((n) => n.trim().toLowerCase()).toSet();
    for (final area in widget.areas) {
      final id = (area['id'] ?? area['code'] ?? '').toString();
      final name = (area['name'] ?? area['label'] ?? '').toString().trim().toLowerCase();
      if (initialIds.contains(id) || areaNamesLower.contains(name)) {
        initialIds.add(id);
      }
    }
    _selectedAreaIds = initialIds.toList();
    _engagementPreference = widget.profile.engagementPreference.isNotEmpty
        ? widget.profile.engagementPreference
        : 'FULL_TIME';
    final normalizedWindows = _normalizeTimeWindows(widget.profile.timeWindows);
    _selectedTimeWindows = normalizedWindows.isNotEmpty
        ? normalizedWindows
        : [
            {'start': '08:00', 'end': '18:00'},
          ];
    _initialAreaIds = Set<String>.from(_selectedAreaIds);
    _initialEngagementPreference = _engagementPreference;
    _initialTimeWindowKeys = _timeWindowKeySet(_selectedTimeWindows);
  }

  bool get _hasChanges {
    final currentAreas = _selectedAreaIds.toSet();
    final areasChanged = currentAreas.length != _initialAreaIds.length ||
        !currentAreas.containsAll(_initialAreaIds);
    final prefChanged = _engagementPreference != _initialEngagementPreference;
    final currentTimeKeys = _timeWindowKeySet(_selectedTimeWindows);
    final timeWindowsChanged =
        currentTimeKeys.length != _initialTimeWindowKeys.length ||
        !currentTimeKeys.containsAll(_initialTimeWindowKeys);
    return (areasChanged || prefChanged || timeWindowsChanged) &&
        _selectedAreaIds.isNotEmpty &&
        _engagementPreference.isNotEmpty &&
        _selectedTimeWindows.isNotEmpty;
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

      if (_selectedTimeWindows.isEmpty) {
        _timeWindowError = 'Select or add at least one availability time window.';
        isValid = false;
      } else {
        _timeWindowError = null;
      }
    });
    return isValid;
  }

  void _toggleTimeWindow(String start, String end) {
    final key = '$start-$end';
    setState(() {
      final exists = _selectedTimeWindows.any(
        (w) => '${w['start']}-${w['end']}' == key,
      );
      if (exists) {
        _selectedTimeWindows.removeWhere(
          (w) => '${w['start']}-${w['end']}' == key,
        );
      } else {
        _selectedTimeWindows.add({'start': start, 'end': end});
      }
      _timeWindowError = _selectedTimeWindows.isEmpty
          ? 'Select or add at least one availability time window.'
          : null;
    });
  }

  void _addCustomTimeWindow() {
    final validationError = CategoryEngagementConfig.validateTimeRange(
      _customStart,
      _customEnd,
    );
    if (validationError != null) {
      setState(() => _customTimeError = validationError);
      return;
    }
    final key = '$_customStart-$_customEnd';
    setState(() {
      final exists = _selectedTimeWindows.any(
        (w) => '${w['start']}-${w['end']}' == key,
      );
      if (!exists) {
        _selectedTimeWindows.add({'start': _customStart, 'end': _customEnd});
      }
      _customTimeError = null;
      _timeWindowError = null;
      _showCustomSlotPicker = false;
    });
  }

  Future<void> _handleSave() async {
    if (!_hasChanges || !_validate()) return;

    final windows = _selectedTimeWindows
        .map<Map<String, dynamic>>(
          (w) => {'start': w['start']!, 'end': w['end']!},
        )
        .toList(growable: false);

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

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Areas & Preference',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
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
                    label: Text(
                      name,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primaryDark
                            : AppColors.textHeadline,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textHeadline,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13,
                    ),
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
              Builder(
                builder: (context) {
                  final roleKeys = widget.profile.categoryNames.isNotEmpty
                      ? widget.profile.categoryNames
                      : widget.profile.categoryIds;
                  final config = CategoryEngagementConfig.resolveMany(
                    roleKeys,
                    backendCategories: widget.categories,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Engagement Type',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textHeadline,
                            ),
                          ),
                          if (roleKeys.isNotEmpty)
                            Flexible(
                              child: Text(
                                config.categoryName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBgTint,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.primaryLight),
                        ),
                        child: Text(
                          'Example Requirement: ${config.exampleRequirement}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: config.allowedEngagements.map((opt) {
                          final pref = opt.value;
                          final isSelected = _engagementPreference == pref;
                          return ChoiceChip(
                            label: Text(
                              opt.label,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : AppColors.textHeadline,
                                fontWeight:
                                    isSelected ? FontWeight.bold : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textHeadline,
                              fontWeight:
                                  isSelected ? FontWeight.bold : FontWeight.w500,
                              fontSize: 13,
                            ),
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
                    ],
                  );
                },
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
              const SizedBox(height: 16),
              Builder(
                builder: (context) {
                  final resolvedRoles =
                      CategoryEngagementConfig.resolveRoleNames(
                        categoryIds: widget.profile.categoryIds,
                        categoryNames: widget.profile.categoryNames,
                        categories: widget.categories,
                      );
                  final recommendedSlots =
                      CategoryEngagementConfig.recommendedTimeSlotsForRoles(
                        widget.profile.categoryNames,
                        roleCategoryIds: widget.profile.categoryIds,
                        categories: widget.categories,
                      );
                  final recommendedKeys =
                      recommendedSlots.map((s) => s.timeKey).toSet();
                  final customWindows = _selectedTimeWindows
                      .where(
                        (w) => !recommendedKeys.contains(
                          '${w['start']}-${w['end']}',
                        ),
                      )
                      .toList(growable: false);
                  final timeOptions =
                      CategoryEngagementConfig.timePickerOptions;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Availability Timings',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textHeadline,
                            ),
                          ),
                          if (resolvedRoles.isNotEmpty)
                            Flexible(
                              child: Text(
                                'For: ${resolvedRoles.join(', ')}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        resolvedRoles.isNotEmpty
                            ? 'Select shift windows tailored to your working roles or add custom hours.'
                            : 'Select available shift windows or add custom hours.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...recommendedSlots.map((slot) {
                            final isSelected = _selectedTimeWindows.any(
                              (w) => '${w['start']}-${w['end']}' == slot.timeKey,
                            );
                            return FilterChip(
                              key: Key(
                                'roleTimeSlotChip_${slot.start}_${slot.end}',
                              ),
                              label: Text(
                                '${slot.label} (${slot.start} - ${slot.end})',
                                style: TextStyle(
                                  color: isSelected
                                      ? AppColors.primaryDark
                                      : AppColors.textHeadline,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.primaryLight,
                              checkmarkColor: AppColors.primaryDark,
                              onSelected: (_) =>
                                  _toggleTimeWindow(slot.start, slot.end),
                            );
                          }),
                          ...customWindows.map((w) {
                            final start = w['start']!;
                            final end = w['end']!;
                            return InputChip(
                              key: Key('customTimeSlotChip_${start}_$end'),
                              label: Text(
                                'Custom ($start - $end)',
                                style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              selected: true,
                              selectedColor: AppColors.primaryLight,
                              showCheckmark: false,
                              onDeleted: () => _toggleTimeWindow(start, end),
                              onPressed: () => _toggleTimeWindow(start, end),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const Key('addCustomTimeWindowButton'),
                          onPressed: () {
                            setState(() {
                              _showCustomSlotPicker = !_showCustomSlotPicker;
                              _customTimeError = null;
                            });
                          },
                          icon: Icon(
                            _showCustomSlotPicker
                                ? Icons.close_rounded
                                : Icons.add_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _showCustomSlotPicker
                                ? 'Hide Custom Time Picker'
                                : 'Add Custom Time Window',
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                      if (_showCustomSlotPicker) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      key: const Key('customStartDropdown'),
                                      initialValue: _customStart,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Start',
                                        isDense: true,
                                      ),
                                      items: timeOptions
                                          .where((t) => t != '24:00')
                                          .map(
                                            (t) => DropdownMenuItem(
                                              value: t,
                                              child: Text(t),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) {
                                        if (val == null) return;
                                        setState(() {
                                          _customStart = val;
                                          _customTimeError = null;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      key: const Key('customEndDropdown'),
                                      initialValue: _customEnd,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'End',
                                        isDense: true,
                                      ),
                                      items: timeOptions
                                          .where((t) => t != '00:00')
                                          .map(
                                            (t) => DropdownMenuItem(
                                              value: t,
                                              child: Text(t),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) {
                                        if (val == null) return;
                                        setState(() {
                                          _customEnd = val;
                                          _customTimeError = null;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              if (_customTimeError != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _customTimeError!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              OutlinedButton(
                                key: const Key('confirmCustomTimeWindowButton'),
                                onPressed: _addCustomTimeWindow,
                                child: const Text('Add Slot'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_timeWindowError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _timeWindowError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      ResponsiveButtonBox(
        minHeight: 48,
        child: ElevatedButton(
          key: const Key('savePreferencesButton'),
          onPressed: (isSaving || !_hasChanges) ? null : _handleSave,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 48),
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Save Preferences',
                  textAlign: TextAlign.center,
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
  const _EditDetailsBottomSheet({
    required this.profile,
    this.initialBasis,
  });

  final WorkProfileModel profile;
  final ChargeBasis? initialBasis;

  @override
  ConsumerState<_EditDetailsBottomSheet> createState() =>
      _EditDetailsBottomSheetState();
}

class _EditDetailsBottomSheetState
    extends ConsumerState<_EditDetailsBottomSheet> {
  late List<String> _selectedLanguages;
  late TextEditingController _salaryController;
  ChargeBasis? _selectedBasis;
  final Map<ChargeBasis, String> _amountsByBasis = <ChargeBasis, String>{};
  late final Set<String> _initialLanguages;
  late final ChargeBasis? _initialBasis;
  late final String _initialSalaryText;
  String? _languagesError;
  String? _basisError;
  String? _salaryError;
  String? _saveError;

  static const List<String> _commonLanguages = [
    'Hindi',
    'English',
    'Telugu',
    'Tamil',
    'Kannada',
    'Marathi',
    'Bengali',
    'Malayalam',
    'Gujarati',
    'Odia',
    'Punjabi',
    'Assamese',
    'Urdu',
    'Bhojpuri',
    'Maithili',
    'Marwari',
    'Konkani',
    'Nepali',
    'Sindhi',
    'Chhattisgarhi',
  ];

  @override
  void initState() {
    super.initState();
    final rawLangs = widget.profile.languages.isNotEmpty ? widget.profile.languages : ['en'];
    _selectedLanguages = rawLangs
        .map(DisplayFormatters.formatLanguage)
        .where((l) => l.isNotEmpty)
        .toSet()
        .toList();
    if (_selectedLanguages.isEmpty) _selectedLanguages = ['English'];
    _selectedBasis = widget.initialBasis ?? widget.profile.chargeBasis;
    final initialAmount = widget.profile.expectedSalary > 0
        ? widget.profile.expectedSalary.toString()
        : '';
    _salaryController = TextEditingController(text: initialAmount);
    if (_selectedBasis != null && initialAmount.isNotEmpty) {
      _amountsByBasis[_selectedBasis!] = initialAmount;
    }
    _initialLanguages = Set.from(_selectedLanguages);
    _initialBasis = _selectedBasis;
    _initialSalaryText = initialAmount;
    _salaryController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  bool get _hasChanges {
    final currentLanguages = _selectedLanguages.toSet();
    final languagesChanged =
        currentLanguages.length != _initialLanguages.length ||
            !currentLanguages.containsAll(_initialLanguages);
    final basisChanged = _selectedBasis != _initialBasis;
    final salaryChanged = _salaryController.text.trim() != _initialSalaryText;
    return languagesChanged || basisChanged || salaryChanged;
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  void _selectBasis(ChargeBasis newBasis) {
    final previousBasis = _selectedBasis;
    if (previousBasis == newBasis) {
      if (_basisError != null) {
        setState(() => _basisError = null);
      }
      return;
    }
    setState(() {
      if (previousBasis != null) {
        _amountsByBasis[previousBasis] = _salaryController.text.trim();
        _salaryController.text = _amountsByBasis[newBasis] ?? '';
        _salaryController.selection = TextSelection.collapsed(
          offset: _salaryController.text.length,
        );
      }
      _selectedBasis = newBasis;
      _basisError = null;
      _salaryError = null;
    });
  }

  bool _validate() {
    bool isValid = true;
    final amountError = ChargeBasis.validateAmount(
      basis: _selectedBasis,
      rawAmount: _salaryController.text,
    );
    setState(() {
      if (_selectedLanguages.isEmpty) {
        _languagesError = 'Select at least one option.';
        isValid = false;
      } else {
        _languagesError = null;
      }

      _basisError = null;

      if (amountError != null) {
        _salaryError = amountError;
        isValid = false;
      } else {
        _salaryError = null;
      }
    });
    return isValid;
  }

  Future<void> _handleSave() async {
    if (!_hasChanges || !_validate()) return;
    final salary = ChargeBasis.parsePositiveRupeeAmount(_salaryController.text)!;
    setState(() => _saveError = null);

    final success = await ref
        .read(workProfileStateProvider.notifier)
        .updateProfileDetails(
          experienceYears: widget.profile.experienceYears > 0
              ? widget.profile.experienceYears
              : 1,
          languages: _selectedLanguages,
          expectedSalary: salary,
          salaryPeriod: _selectedBasis?.apiValue,
        );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saveError = ref.read(workProfileStateProvider).errorMessage ??
            'Failed to save languages and salary. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(workProfileStateProvider).isSaving;

    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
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
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Languages & Salary',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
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
                  final isSelected = _selectedLanguages.any(
                    (selected) =>
                        DisplayFormatters.formatLanguage(selected) == lang,
                  );
                  return FilterChip(
                    label: Text(
                      lang,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primaryDark
                            : AppColors.textHeadline,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textHeadline,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13,
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primaryLight,
                    checkmarkColor: AppColors.primaryDark,
                    onSelected: (selected) {
                      setState(() {
                        _saveError = null;
                        if (selected) {
                          if (!isSelected) _selectedLanguages.add(lang);
                          _languagesError = null;
                        } else {
                          _selectedLanguages.removeWhere(
                            (item) =>
                                DisplayFormatters.formatLanguage(item) == lang,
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
                'Charge Basis',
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
                children: ChargeBasis.workerSelectable.map((basis) {
                  final isSelected = _selectedBasis == basis;
                  return ChoiceChip(
                    label: Text(
                      basis.label,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primaryDark
                            : AppColors.textHeadline,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textHeadline,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13,
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) => _selectBasis(basis),
                  );
                }).toList(),
              ),
              if (_basisError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _basisError!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                _selectedBasis != null
                    ? '${_selectedBasis!.expectedLabel} (₹)'
                    : 'Expected Charge Amount (₹)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textHeadline,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _salaryController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: _selectedBasis?.exampleHint ?? 'Enter amount in ₹',
                  prefixText: '₹ ',
                  suffixText: _selectedBasis?.shortUnit,
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  errorText: _salaryError,
                ),
                onChanged: (value) {
                  final activeBasis = _selectedBasis;
                  if (activeBasis != null) {
                    _amountsByBasis[activeBasis] = value.trim();
                  }
                  if (_salaryError != null) {
                    setState(() => _salaryError = null);
                  }
                },
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.error.withAlpha(80)),
                  ),
                  child: Text(
                    _saveError!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ResponsiveButtonBox(
                minHeight: 48,
                child: ElevatedButton(
                  key: const Key('saveDetailsButton'),
                  onPressed: (isSaving || !_hasChanges) ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Details',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
