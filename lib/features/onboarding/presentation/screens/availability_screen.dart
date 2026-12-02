import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 9: availability and expected pay.
/// Ported from `SevaNest-Worker-App/src/screens/AvailabilityEarningsScreen.tsx`.
class AvailabilityScreen extends ConsumerStatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  ConsumerState<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends ConsumerState<AvailabilityScreen> {
  static const _days = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  final Set<String> _selectedShifts = {};
  final Set<String> _selectedDays = {};
  final List<Map<String, String>> _customTimeWindows = [];
  List<String> _roleNames = const [];
  List<String> _roleCategoryIds = const [];
  List<Map<String, dynamic>> _backendCategories = const [];
  ChargeBasis? _selectedBasis;
  final Map<ChargeBasis, String> _amountsByBasis = <ChargeBasis, String>{};
  final _salaryController = TextEditingController();
  final _shiftsKey = GlobalKey();
  final _daysKey = GlobalKey();
  final _salaryKey = GlobalKey();
  String? _shiftsError;
  String? _daysError;
  String? _cadenceError;
  String? _salaryError;
  bool _saving = false;
  bool _isLiveIn = false;
  bool _isHourlyOnly = false;
  bool _showCustomSlotPicker = false;
  String _customStart = '08:00';
  String _customEnd = '12:00';
  String? _customTimeError;

  List<String> _roleNamesFromState(OnboardingWizardState obState) {
    final draft = obState.draftData;
    final fromDraft =
        (draft['roles'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false) ??
        const [];
    return fromDraft.isNotEmpty ? fromDraft : _roleNames;
  }

  List<String> _roleCategoryIdsFromState(OnboardingWizardState obState) {
    final draft = obState.draftData;
    final draftIds =
        (draft['roleCategoryIds'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false) ??
        const [];
    if (draftIds.isNotEmpty) return draftIds;
    final profileIds = obState.profile?.categoryIds ?? const [];
    return profileIds.isNotEmpty ? profileIds : _roleCategoryIds;
  }

  List<String> _resolvedRoleNamesFor(OnboardingWizardState obState) =>
      CategoryEngagementConfig.resolveRoleNames(
        categoryIds: _roleCategoryIdsFromState(obState),
        categoryNames: _roleNamesFromState(obState),
        categories: _backendCategories,
      );

  List<AvailabilityTimeSlot> _activeShiftsFor(OnboardingWizardState obState) =>
      CategoryEngagementConfig.recommendedTimeSlotsForRoles(
        _roleNamesFromState(obState),
        roleCategoryIds: _roleCategoryIdsFromState(obState),
        categories: _backendCategories,
      );

  List<AvailabilityTimeSlot> get _activeShifts =>
      _activeShiftsFor(ref.read(onboardingStateProvider));

  static IconData _iconForSlot(AvailabilityTimeSlot slot) {
    final lower = slot.label.toLowerCase();
    if (lower.contains('evening') ||
        lower.contains('night') ||
        lower.contains('dinner') ||
        lower.contains('late')) {
      return Icons.nights_stay_outlined;
    }
    if (lower.contains('afternoon') || lower.contains('midday')) {
      return Icons.wb_sunny_outlined;
    }
    if (lower.contains('flexible') ||
        lower.contains('full') ||
        lower.contains('extended')) {
      return Icons.autorenew_rounded;
    }
    return Icons.wb_twilight_rounded;
  }

  @override
  void initState() {
    super.initState();
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;

    _roleNames =
        (draft['roles'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false) ??
        const [];
    final draftRoleIds =
        (draft['roleCategoryIds'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false) ??
        const [];
    _roleCategoryIds = draftRoleIds.isNotEmpty
        ? draftRoleIds
        : (state.profile?.categoryIds ?? const []);

    final engagements = (draft['engagementPreferences'] as List?)
            ?.map((e) => e.toString().toUpperCase())
            .toSet() ??
        {(draft['engagementPreference'] ?? '').toString().toUpperCase()};
    _isLiveIn = engagements.contains('LIVE_IN');
    _isHourlyOnly = engagements.length == 1 && engagements.contains('HOURLY');

    final shifts =
        (draft['shifts'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final days =
        (draft['days'] as List?)?.map((e) => e.toString()).toList() ?? [];
    _selectedShifts.addAll(shifts);
    _hydrateCustomWindowsFromDraft(draft['timeWindows']);
    if (_isLiveIn && _selectedShifts.isEmpty) {
      _selectedShifts.add('Full-day / On-premise');
    }
    _selectedDays.addAll(days);
    if (_selectedDays.isEmpty) _selectedDays.addAll(_days);
    _selectedBasis = ChargeBasis.tryParse(
      draft['salaryPeriod'] ??
          draft['salaryCadence'] ??
          state.profile?.salaryPeriod,
    );
    if (_isLiveIn) {
      _selectedBasis ??= ChargeBasis.monthly;
    } else if (_isHourlyOnly) {
      _selectedBasis ??= ChargeBasis.hourly;
    }

    final salary =
        draft['expectedSalary'] ?? state.profile?.expectedSalary;
    if (salary != null && salary.toString().trim().isNotEmpty) {
      final salaryStr = salary.toString().trim();
      _salaryController.text = salaryStr;
      if (_selectedBasis != null) {
        _amountsByBasis[_selectedBasis!] = salaryStr;
      }
    }

    if (_roleNames.isEmpty && _roleCategoryIds.isNotEmpty) {
      _loadCategoryNames();
    }
  }

  void _hydrateCustomWindowsFromDraft(dynamic rawWindows) {
    if (rawWindows is! List) return;
    final activeKeys = _activeShifts.map((s) => s.timeKey).toSet();
    for (final entry in rawWindows) {
      if (entry is! Map) continue;
      final start = entry['start']?.toString().trim() ?? '';
      final end = entry['end']?.toString().trim() ?? '';
      if (CategoryEngagementConfig.validateTimeRange(start, end) != null) {
        continue;
      }
      final key = '$start-$end';
      if (!activeKeys.contains(key)) {
        final alreadyAdded = _customTimeWindows.any(
          (w) => '${w['start']}-${w['end']}' == key,
        );
        if (!alreadyAdded) {
          _customTimeWindows.add({'start': start, 'end': end});
        }
      } else {
        final matching = _activeShifts.where((s) => s.timeKey == key).first;
        _selectedShifts.add(matching.label);
      }
    }
  }

  Future<void> _loadCategoryNames() async {
    try {
      final cats =
          await ref.read(onboardingRepositoryProvider).getServiceCategories();
      if (!mounted || cats.isEmpty) return;
      setState(() {
        _backendCategories = cats;
      });
    } catch (_) {
      // Leave role resolution graceful if category lookup is unavailable.
    }
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  int? get _salaryValue =>
      ChargeBasis.parsePositiveRupeeAmount(_salaryController.text);

  void _selectBasis(ChargeBasis newBasis) {
    final previousBasis = _selectedBasis;
    if (previousBasis == newBasis) {
      if (_cadenceError != null) {
        setState(() => _cadenceError = null);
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
      _cadenceError = null;
      _salaryError = null;
    });
    ref.read(onboardingStateProvider.notifier).clearFieldError('salaryPeriod');
    ref.read(onboardingStateProvider.notifier).clearFieldError('expectedSalary');
  }

  bool _validateAll() {
    if (!_isLiveIn && _selectedShifts.isEmpty && _customTimeWindows.isEmpty) {
      _shiftsError = 'Please select at least one shift or add custom hours';
    } else {
      _shiftsError = null;
    }

    if (_selectedDays.isEmpty) {
      _daysError = 'Please select at least one working day';
    } else {
      _daysError = null;
    }

    if (_selectedBasis == null) {
      _cadenceError = 'Please select Daily, Hourly, or Monthly basis';
    } else {
      _cadenceError = null;
    }

    _salaryError = ChargeBasis.validateAmount(
      basis: _selectedBasis,
      rawAmount: _salaryController.text,
    );

    return _shiftsError == null &&
        _daysError == null &&
        _cadenceError == null &&
        _salaryError == null;
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_shiftsError != null) {
      target = _shiftsKey;
    } else if (_daysError != null) {
      target = _daysKey;
    } else if (_cadenceError != null || _salaryError != null) {
      target = _salaryKey;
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
      if (key.contains('shift') || key.contains('window')) {
        _shiftsError = msg;
      } else if (key.contains('day')) {
        _daysError = msg;
      } else if (key.contains('period') ||
          key.contains('basis') ||
          key.contains('cadence')) {
        _cadenceError = msg;
      } else if (key.contains('salary') || key.contains('payout')) {
        _salaryError = msg;
      }
    }
  }

  void _addCustomTimeWindow() {
    final err = CategoryEngagementConfig.validateTimeRange(
      _customStart,
      _customEnd,
    );
    if (err != null) {
      setState(() => _customTimeError = err);
      return;
    }
    final key = '$_customStart-$_customEnd';
    setState(() {
      final exists = _customTimeWindows.any(
        (w) => '${w['start']}-${w['end']}' == key,
      );
      if (!exists) {
        _customTimeWindows.add({'start': _customStart, 'end': _customEnd});
      }
      _customTimeError = null;
      _shiftsError = null;
      _showCustomSlotPicker = false;
    });
    ref.read(onboardingStateProvider.notifier).clearFieldError('shifts');
  }

  List<Map<String, dynamic>> _buildTimeWindows() {
    final activeShifts = _activeShifts;
    final daysList = _selectedDays.toList(growable: false);
    final windows = <Map<String, dynamic>>[];
    final seen = <String>{};

    if (_isLiveIn && _selectedShifts.contains('Full-day / On-premise')) {
      seen.add('06:00-22:00');
      windows.add({'start': '06:00', 'end': '22:00', 'days': daysList});
    }

    for (final label in _selectedShifts) {
      final matches = activeShifts.where((s) => s.label == label);
      if (matches.isEmpty) continue;
      final shift = matches.first;
      if (seen.add(shift.timeKey)) {
        windows.add({
          'start': shift.start,
          'end': shift.end,
          'days': daysList,
        });
      }
    }

    for (final custom in _customTimeWindows) {
      final start = custom['start']!;
      final end = custom['end']!;
      final key = '$start-$end';
      if (seen.add(key)) {
        windows.add({'start': start, 'end': end, 'days': daysList});
      }
    }
    return windows;
  }

  Future<void> _continue() async {
    if (!_validateAll()) {
      setState(() {});
      _scrollToFirstError();
      return;
    }
    final selectedBasis = _selectedBasis!;
    final validatedAmount = _salaryValue!;
    setState(() => _saving = true);
    final savedShiftLabels = <String>[
      ..._selectedShifts,
      ..._customTimeWindows.map((w) => '${w['start']} - ${w['end']}'),
    ];
    final ok = await ref
        .read(onboardingStateProvider.notifier)
        .saveAvailability(
          shifts: savedShiftLabels,
          days: _selectedDays.toList(growable: false),
          salaryCadence: selectedBasis.apiValue,
          expectedSalary: validatedAmount,
          timeWindows: _buildTimeWindows(),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pushNamed(RouteNames.kycUpload);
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
            error ?? 'Could not save your availability. Please retry.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final resolvedRoleNames = _resolvedRoleNamesFor(obState);
    final activeShifts = _activeShiftsFor(obState);
    final dayNames = _selectedDays.isEmpty ? 'No days selected' : _selectedDays.join(', ');
    return OnboardingShell(
      stepId: 'availability',
      onBack: () =>
          Navigator.of(context).pushReplacementNamed(RouteNames.workPreferences),
      title: 'Availability & expected pay',
      subtitle:
          'Set realistic hours and a fair payout so the right jobs reach you.',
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
            key: _shiftsKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: SnSectionLabel('Preferred shifts')),
                    if (resolvedRoleNames.isNotEmpty)
                      Flexible(
                        child: Text(
                          'For: ${resolvedRoleNames.join(', ')}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_isLiveIn) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBgTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryLight),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.home_work_outlined,
                          color: AppColors.primaryDark,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Live-in Arrangement (On-premise Stay)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Full-time residential stay arrangement with designated daily rest periods and weekly offs.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textBody,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final useSingleColumn = constraints.maxWidth < 280;
                      Widget cardFor(int index) {
                        final shift = activeShifts[index];
                        final selected = _selectedShifts.contains(shift.label);
                        return SnSelectionCard(
                          label: shift.label,
                          subtitle: '${shift.start} - ${shift.end}',
                          icon: _iconForSlot(shift),
                          selected: selected,
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedShifts.remove(shift.label);
                              } else {
                                _selectedShifts.add(shift.label);
                              }
                              if (_selectedShifts.isNotEmpty ||
                                  _customTimeWindows.isNotEmpty) {
                                _shiftsError = null;
                              }
                            });
                            ref
                                .read(onboardingStateProvider.notifier)
                                .clearFieldError('shifts');
                          },
                        );
                      }

                      if (useSingleColumn) {
                        return Column(
                          children: [
                            for (var i = 0; i < activeShifts.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              cardFor(i),
                            ],
                          ],
                        );
                      }

                      return Column(
                        children: [
                          for (var i = 0; i < activeShifts.length; i += 2) ...[
                            if (i > 0) const SizedBox(height: 10),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: cardFor(i)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: i + 1 < activeShifts.length
                                        ? cardFor(i + 1)
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  if (_customTimeWindows.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _customTimeWindows.map((w) {
                        final start = w['start']!;
                        final end = w['end']!;
                        return InputChip(
                          key: Key('onboardingCustomSlot_${start}_$end'),
                          label: Text('Custom ($start - $end)'),
                          selected: true,
                          selectedColor: AppColors.primaryLight,
                          showCheckmark: false,
                          onDeleted: () {
                            setState(() {
                              _customTimeWindows.removeWhere(
                                (item) =>
                                    item['start'] == start && item['end'] == end,
                              );
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('onboardingAddCustomTimeButton'),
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
                            : 'Add Custom Hours',
                      ),
                    ),
                  ),
                  if (_showCustomSlotPicker)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  key: const Key('onboardingCustomStart'),
                                  initialValue: _customStart,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Start',
                                    isDense: true,
                                  ),
                                  items: CategoryEngagementConfig
                                      .timePickerOptions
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
                                  key: const Key('onboardingCustomEnd'),
                                  initialValue: _customEnd,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'End',
                                    isDense: true,
                                  ),
                                  items: CategoryEngagementConfig
                                      .timePickerOptions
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
                                color: AppColors.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          OutlinedButton(
                            key: const Key('onboardingConfirmCustomTimeButton'),
                            onPressed: _addCustomTimeWindow,
                            child: const Text('Add Slot'),
                          ),
                        ],
                      ),
                    ),
                ],
                if (_shiftsError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _shiftsError!,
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
          const SizedBox(height: 20),
          KeyedSubtree(
            key: _daysKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnSectionLabel('Working days'),
                const SizedBox(height: 4),
                Text(
                  dayNames,
                  style: const TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: _days.map((day) {
                    final selected = _selectedDays.contains(day);
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: day == _days.last ? 0 : 6),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedDays.remove(day);
                              } else {
                                _selectedDays.add(day);
                              }
                              if (_selectedDays.isNotEmpty) {
                                _daysError = null;
                              }
                            });
                            ref.read(onboardingStateProvider.notifier).clearFieldError('days');
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 8,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? AppColors.navy : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppColors.navy
                                    : AppColors.borderLight,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                day,
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontFamily: AppTheme.sans,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? Colors.white : AppColors.navy,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (_daysError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _daysError!,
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
          const SizedBox(height: 20),
          KeyedSubtree(
            key: _salaryKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnSectionLabel('Fixing charge basis & amount'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ChargeBasis.workerSelectable
                      .map(
                        (basis) => SnChip(
                          label: basis.label,
                          selected: _selectedBasis == basis,
                          onTap: () => _selectBasis(basis),
                        ),
                      )
                      .toList(),
                ),
                if (_cadenceError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _cadenceError!,
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _salaryController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (value) {
                    final activeBasis = _selectedBasis;
                    if (activeBasis != null) {
                      _amountsByBasis[activeBasis] = value.trim();
                    }
                    if (_salaryError != null) {
                      setState(() => _salaryError = null);
                      ref.read(onboardingStateProvider.notifier).clearFieldError('expectedSalary');
                    } else {
                      setState(() {});
                    }
                  },
                  decoration: InputDecoration(
                    hintText: _selectedBasis?.exampleHint ?? 'Select basis & enter ₹',
                    prefixText: '₹ ',
                    suffixText: _selectedBasis?.shortUnit,
                    errorText: _salaryError,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selected charge basis applies to your local draft and preview. The live worker profile API currently persists numeric expectedSalary without a separate period field.',
                  style: TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.infoTint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.tips_and_updates_outlined, size: 20, color: AppColors.navy),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'You can update your availability and payout any time from your profile.',
                    style: TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12.5,
                      color: AppColors.textBody,
                      height: 1.4,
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
