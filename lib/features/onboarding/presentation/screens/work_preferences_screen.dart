import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 8: work preferences and preferred areas.
/// Ported from `SevaNest-Worker-App/src/screens/WorkPreferencesScreen.tsx`.
class WorkPreferencesScreen extends ConsumerStatefulWidget {
  const WorkPreferencesScreen({super.key});

  @override
  ConsumerState<WorkPreferencesScreen> createState() =>
      _WorkPreferencesScreenState();
}

class _EngagementOption {
  const _EngagementOption(this.value, this.label, this.hint, this.icon);

  final String value;
  final String label;
  final String hint;
  final IconData icon;
}

class _WorkPreferencesScreenState extends ConsumerState<WorkPreferencesScreen> {
  static const _engagements = <_EngagementOption>[
    _EngagementOption(
      'FULL_TIME',
      'Full-time',
      'Regular monthly work',
      Icons.work_history_outlined,
    ),
    _EngagementOption(
      'PART_TIME',
      'Part-time',
      'Fixed hours per week',
      Icons.schedule_outlined,
    ),
    _EngagementOption(
      'HOURLY',
      'Hourly',
      'Flexible hourly work',
      Icons.more_time_outlined,
    ),
    _EngagementOption(
      'LIVE_IN',
      'Live-in',
      'Stay at the workplace',
      Icons.home_work_outlined,
    ),
    _EngagementOption(
      'DAILY',
      'Daily',
      'Day-to-day engagement',
      Icons.calendar_today_outlined,
    ),
    _EngagementOption(
      'MONTHLY',
      'Monthly',
      'Dedicated monthly contract',
      Icons.calendar_month_outlined,
    ),
    _EngagementOption(
      'SHIFT',
      'Shift',
      'Designated shift hours',
      Icons.timelapse_outlined,
    ),
    _EngagementOption(
      'ONE_TIME',
      'One-time',
      'Single task or visit',
      Icons.task_alt_outlined,
    ),
  ];

  static const _fallbackAreas = <Map<String, String>>[
    {'id': 'indiranagar', 'name': 'Indiranagar'},
    {'id': 'koramangala', 'name': 'Koramangala'},
    {'id': 'hsr-layout', 'name': 'HSR Layout'},
    {'id': 'whitefield', 'name': 'Whitefield'},
    {'id': 'jayanagar', 'name': 'Jayanagar'},
    {'id': 'malleshwaram', 'name': 'Malleshwaram'},
    {'id': 'marathahalli', 'name': 'Marathahalli'},
    {'id': 'electronic-city', 'name': 'Electronic City'},
  ];

  String _engagement = '';
  final Set<String> _selectedEngagements = {};
  List<Map<String, String>> _areas = _fallbackAreas;
  List<Map<String, dynamic>> _backendCategories = const [];
  final Set<String> _selectedAreaIds = {};
  final Map<String, String> _areaNames = {};
  final _engagementKey = GlobalKey();
  final _areasKey = GlobalKey();
  String? _engagementError;
  String? _areasError;
  bool _loadingAreas = true;
  bool _saving = false;
  bool _areasFallback = false;

  List<String> _selectedCategoryKeys(
    Map<String, dynamic> draft,
    List<String>? profileCategoryIds,
  ) {
    final roleNames = (draft['roles'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    if (roleNames.isNotEmpty) return roleNames;
    final roleIds = (draft['roleCategoryIds'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    if (roleIds.isNotEmpty) return roleIds;
    return profileCategoryIds ?? const <String>[];
  }

  @override
  void initState() {
    super.initState();
    final obState = ref.read(onboardingStateProvider);
    final draft = obState.draftData;
    final selectedRoles = _selectedCategoryKeys(
      draft,
      obState.profile?.categoryIds,
    );
    final config = CategoryEngagementConfig.resolveMany(
      selectedRoles,
      backendCategories: _backendCategories,
    );
    final allowedValues = config.allowedEngagements.map((e) => e.value).toSet();

    final draftEngagements = (draft['engagementPreferences'] as List?)
        ?.map((e) => e.toString())
        .where((e) => allowedValues.contains(e))
        .toList();
    if (draftEngagements != null && draftEngagements.isNotEmpty) {
      _selectedEngagements.addAll(draftEngagements);
    } else {
      final singlePref = (draft['engagementPreference'] ?? '').toString();
      if (allowedValues.contains(singlePref)) {
        _selectedEngagements.add(singlePref);
      } else {
        _selectedEngagements.add(config.allowedEngagements.first.value);
      }
    }
    _engagement = _selectedEngagements.first;
    final draftIds =
        (draft['areaIds'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final draftNames =
        (draft['areas'] as List?)?.map((e) => e.toString()).toList() ?? [];
    _selectedAreaIds.addAll(draftIds);
    for (var i = 0; i < draftIds.length; i++) {
      if (i < draftNames.length) _areaNames[draftIds[i]] = draftNames[i];
    }
    _loadAreas();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await ref
          .read(onboardingRepositoryProvider)
          .getServiceCategories();
      if (!mounted || cats.isEmpty) return;
      final obState = ref.read(onboardingStateProvider);
      final selectedRoles = _selectedCategoryKeys(
        obState.draftData,
        obState.profile?.categoryIds,
      );
      final config = CategoryEngagementConfig.resolveMany(
        selectedRoles,
        backendCategories: cats,
      );
      final allowed = config.allowedEngagements.map((e) => e.value).toSet();
      setState(() {
        _backendCategories = cats;
        _selectedEngagements.removeWhere((e) => !allowed.contains(e));
        if (_selectedEngagements.isEmpty && config.allowedEngagements.isNotEmpty) {
          _selectedEngagements.add(config.allowedEngagements.first.value);
        }
        _engagement = _selectedEngagements.isNotEmpty
            ? _selectedEngagements.first
            : '';
      });
    } catch (_) {}
  }

  Future<void> _loadAreas() async {
    if (mounted) {
      setState(() {
        _loadingAreas = true;
        _areasFallback = false;
      });
    }
    try {
      final areas = await ref
          .read(onboardingRepositoryProvider)
          .getServiceAreas();
      if (!mounted) return;
      if (areas.isNotEmpty) {
        final mapped = areas.map((item) {
          final id = (item['id'] ?? item['code'] ?? item['name'] ?? '')
              .toString();
          final name = (item['name'] ?? item['label'] ?? id).toString();
          return {'id': id, 'name': name};
        }).toList();
        setState(() {
          _areas = mapped;
          for (final area in mapped) {
            _areaNames.putIfAbsent(area['id']!, () => area['name']!);
          }
          _areasFallback = false;
          _loadingAreas = false;
        });
        return;
      }
    } catch (_) {
      // Curated areas remain available when the catalogue cannot be loaded.
    }
    if (mounted) {
      setState(() {
        _areasFallback = true;
        _loadingAreas = false;
      });
    }
  }

  bool _validateAll() {
    if (_selectedEngagements.isEmpty) {
      _engagementError = 'Please choose at least one engagement type';
    } else {
      _engagementError = null;
    }

    if (_selectedAreaIds.isEmpty) {
      _areasError = 'Please select at least one work area';
    } else {
      _areasError = null;
    }

    return _engagementError == null && _areasError == null;
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_engagementError != null) {
      target = _engagementKey;
    } else if (_areasError != null) {
      target = _areasKey;
    }

    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (target?.currentContext != null) {
          Scrollable.ensureVisible(
            target!.currentContext!,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignment: 0.1,
          );
        }
      });
    }
  }

  void _mapBackendFieldErrors(Map<String, String> fieldErrors) {
    for (final entry in fieldErrors.entries) {
      final key = entry.key.toLowerCase();
      final msg = entry.value;
      if (key.contains('engagement')) {
        _engagementError = msg;
      } else if (key.contains('area')) {
        _areasError = msg;
      }
    }
  }

  Future<void> _continue() async {
    if (!_validateAll()) {
      setState(() {});
      _scrollToFirstError();
      return;
    }
    setState(() => _saving = true);
    _engagement = _selectedEngagements.first;
    final ok = await ref
        .read(onboardingStateProvider.notifier)
        .saveWorkPreferences(
          engagementPreference: _engagement,
          areaIds: _selectedAreaIds.toList(growable: false),
          areaNames: _selectedAreaIds
              .map((id) => _areaNames[id] ?? id)
              .toList(growable: false),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'engagementPreference': _engagement,
        'engagementPreferences': _selectedEngagements.toList(),
      });
      if (!mounted) return;
      // Shift selection is required for all four engagement types (FULL_TIME, LIVE_IN, PART_TIME, HOURLY)
      Navigator.of(context).pushNamed(RouteNames.availability);
    } else {
      final obState = ref.read(onboardingStateProvider);
      if (obState.fieldErrors.isNotEmpty) {
        setState(() {
          _mapBackendFieldErrors(obState.fieldErrors);
        });
        _scrollToFirstError();
      }
      final error = obState.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ?? 'Could not save your preferences. Please retry.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'work-preferences',
      onBack: () => Navigator.of(context).pushReplacementNamed(
        RouteNames.workExperience,
      ),
      title: 'How do you like to work?',
      subtitle:
          'Tell us the kind of engagement and areas that suit you best.',
      footer: SnPrimaryButton(
        label: 'Continue',
        isLoading: _saving,
        enabled: !_saving,
        onPressed: _continue,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyedSubtree(
            key: _engagementKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) {
                    final obState = ref.watch(onboardingStateProvider);
                    final selectedRoles = _selectedCategoryKeys(
                      obState.draftData,
                      obState.profile?.categoryIds,
                    );
                    final config = CategoryEngagementConfig.resolveMany(
                      selectedRoles,
                      backendCategories: _backendCategories,
                    );
                    final allowedValues = config.allowedEngagements.map((e) => e.value).toSet();
                    final filteredOptions = _engagements.where((o) => allowedValues.contains(o.value)).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SnSectionLabel('Engagement type — ${config.categoryName}'),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBgTint,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primaryLight),
                          ),
                          child: Text(
                            'Example Requirement: ${config.exampleRequirement}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        ...filteredOptions.map(
                          (option) {
                            final isSelected =
                                _selectedEngagements.contains(option.value);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SnSelectionCard(
                                label: option.label,
                                subtitle: option.hint,
                                icon: option.icon,
                                selected: isSelected,
                                onTap: () {
                                  setState(() {
                                    if (_selectedEngagements.contains(option.value)) {
                                      if (_selectedEngagements.length > 1) {
                                        _selectedEngagements.remove(option.value);
                                      }
                                    } else {
                                      _selectedEngagements.add(option.value);
                                    }
                                    _engagement = _selectedEngagements.first;
                                    _engagementError = null;
                                  });
                                  ref
                                      .read(onboardingStateProvider.notifier)
                                      .clearFieldError('engagementPreference');
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
                if (_engagementError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _engagementError!,
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          KeyedSubtree(
            key: _areasKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnSectionLabel('Preferred work areas'),
                const SizedBox(height: 4),
                const Text(
                  'Select the neighbourhoods you can travel to.',
                  style: TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (_loadingAreas)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  if (_areasFallback) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.infoTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 16,
                            color: AppColors.navy,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Showing default service areas.',
                              style: TextStyle(
                                fontFamily: AppTheme.sans,
                                fontSize: 12,
                                color: AppColors.textBody,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _loadAreas,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _areas.map((area) {
                      final id = area['id'] ?? '';
                      final name = area['name'] ?? id;
                      final selected = _selectedAreaIds.contains(id);
                      return SnChip(
                        label: name,
                        selected: selected,
                        onTap: () {
                          setState(() {
                            if (selected) {
                              _selectedAreaIds.remove(id);
                            } else {
                              _selectedAreaIds.add(id);
                              _areaNames[id] = name;
                              _areasError = null;
                            }
                          });
                          ref.read(onboardingStateProvider.notifier).clearFieldError('areaIds');
                        },
                      );
                    }).toList(),
                  ),
                ],
                if (_areasError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _areasError!,
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
