import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class OnboardingStep6PreferencesScreen extends ConsumerStatefulWidget {
  const OnboardingStep6PreferencesScreen({
    super.key,
    required this.onSubmit,
    this.onBack,
  });

  final VoidCallback onSubmit;
  final VoidCallback? onBack;

  @override
  ConsumerState<OnboardingStep6PreferencesScreen> createState() =>
      _OnboardingStep6PreferencesScreenState();
}

class _OnboardingStep6PreferencesScreenState
    extends ConsumerState<OnboardingStep6PreferencesScreen> {
  String _engagement = 'FULL_TIME'; // 'FULL_TIME', 'PART_TIME', 'LIVE_IN'
  double _expectedSalary = 18000;

  final List<String> _preferredAreas = [
    'Kukatpally',
    'Hitec City',
    'Madhapur',
    'Gachibowli',
  ];
  final Set<String> _selectedAreas = {'Kukatpally', 'Madhapur'};
  List<Map<String, dynamic>> _backendAreas = [];
  bool _isLoadingAreas = true;
  String? _areasLoadError;
  String? _areasError;
  String? _timingsError;
  String? _pricingGuidanceText;
  bool _isPricingGuidanceLive = false;

  final List<Map<String, String>> _availableTimings = [
    {'label': 'Morning (08:00 - 12:00)', 'start': '08:00', 'end': '12:00'},
    {'label': 'Afternoon (12:00 - 16:00)', 'start': '12:00', 'end': '16:00'},
    {'label': 'Evening (16:00 - 20:00)', 'start': '16:00', 'end': '20:00'},
    {'label': 'Full Day (08:00 - 18:00)', 'start': '08:00', 'end': '18:00'},
  ];
  final Set<String> _selectedTimings = {
    'Morning (08:00 - 12:00)',
    'Evening (16:00 - 20:00)',
  };

  @override
  void initState() {
    super.initState();
    final draft = ref.read(onboardingStateProvider).draftData;
    if (draft['engagementPreference'] != null) {
      _engagement = draft['engagementPreference'] as String;
    }
    if (draft['expectedSalary'] != null) {
      final val = draft['expectedSalary'];
      _expectedSalary = (val is num)
          ? val.toDouble()
          : double.tryParse(val.toString()) ?? 18000;
    }
    if (draft['areas'] != null && (draft['areas'] as List).isNotEmpty) {
      _selectedAreas.clear();
      _selectedAreas.addAll(List<String>.from(draft['areas'] as List));
    }
    if (draft['timeWindows'] != null &&
        (draft['timeWindows'] as List).isNotEmpty) {
      final savedWindows = (draft['timeWindows'] as List)
          .cast<Map<String, dynamic>>();
      _selectedTimings.clear();
      for (final w in savedWindows) {
        final match = _availableTimings.firstWhere(
          (t) => t['start'] == w['start'] && t['end'] == w['end'],
          orElse: () => {'label': '${w['start']} - ${w['end']}'},
        );
        _selectedTimings.add(match['label']!);
      }
      if (_selectedTimings.isEmpty) {
        _selectedTimings.add('Full Day (08:00 - 18:00)');
      }
    }

    _fetchAreas();
    _fetchPricingGuidance();
  }

  Future<void> _fetchPricingGuidance() async {
    try {
      final draft = ref.read(onboardingStateProvider).draftData;
      final category =
          (draft['selectedRoles'] as List?)?.firstOrNull?.toString() ??
          draft['primaryRole']?.toString() ??
          'COOKING';
      final guidance = await ref
          .read(onboardingRepositoryProvider)
          .getPricingGuidance(category: category);
      if (guidance != null && mounted) {
        final minRupees = ((guidance['minMinor'] as num? ?? 1200000) / 100)
            .toInt();
        final maxRupees = ((guidance['maxMinor'] as num? ?? 2500000) / 100)
            .toInt();
        final basis = guidance['basis']?.toString() ?? 'Market benchmark';
        setState(() {
          _pricingGuidanceText =
              'Live market guide: ₹$minRupees – ₹$maxRupees/month ($basis)';
          _isPricingGuidanceLive = true;
        });
      } else if (mounted) {
        setState(() {
          _pricingGuidanceText =
              'Standard market benchmark: ₹12,000 – ₹25,000/month (Offline estimate)';
          _isPricingGuidanceLive = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pricingGuidanceText =
              'Standard market benchmark: ₹12,000 – ₹25,000/month (Offline estimate)';
          _isPricingGuidanceLive = false;
        });
      }
    }
  }

  Future<void> _handleAutoLocate() async {
    setState(() => _isLoadingAreas = true);
    try {
      final resolved = await ref
          .read(onboardingRepositoryProvider)
          .resolveServiceArea(latitude: 17.4399, longitude: 78.3908);
      if (resolved != null && mounted) {
        final name = (resolved['name'] ?? '').toString().trim();
        if (name.isNotEmpty) {
          setState(() {
            _selectedAreas.add(name);
            if (!_preferredAreas.contains(name)) {
              _preferredAreas.add(name);
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Auto-detected service zone: $name')),
          );
          return;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location auto-detect is offline. Please select your preferred areas below.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Location auto-detect unavailable. Please select your preferred areas below.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingAreas = false);
    }
  }

  Future<void> _fetchAreas() async {
    setState(() {
      _isLoadingAreas = true;
      _areasLoadError = null;
    });
    try {
      final areas = await ref
          .read(onboardingRepositoryProvider)
          .getServiceAreas();
      if (mounted) {
        setState(() {
          _backendAreas = areas;
          _isLoadingAreas = false;
          for (final a in areas) {
            final name = (a['name'] ?? '').toString().trim();
            if (name.isNotEmpty && !_preferredAreas.contains(name)) {
              _preferredAreas.add(name);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingAreas = false;
          _areasLoadError =
              'Could not load live service areas. Using offline options.';
        });
      }
    }
  }

  void _showSubmitConfirmationDialog() {
    debugPrint('[ONBOARDING] Review and Submit tapped');
    bool hasError = false;
    if (_selectedAreas.isEmpty) {
      _areasError = 'Please select at least one preferred location.';
      hasError = true;
    } else {
      _areasError = null;
    }
    if (_selectedTimings.isEmpty) {
      _timingsError = 'Please select at least one available timing.';
      hasError = true;
    } else {
      _timingsError = null;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Submit for Verification?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textHeadline,
          ),
        ),
        content: const Text(
          'Your profile and KYC documents will be sent to the SevaNest operations team for verification. You cannot edit submitted details while in review.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textBody,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint('[ONBOARDING] Review Again tapped, dismiss dialog');
              Navigator.pop(ctx);
            },
            child: const Text(
              'Review Again',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              debugPrint('[ONBOARDING] Confirm & Submit confirmed in dialog');
              Navigator.pop(ctx);
              _submitApplication();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Confirm & Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitApplication() async {
    debugPrint(
      '[ONBOARDING] Local validation started: areas=${_selectedAreas.length}, timings=${_selectedTimings.length}, salary=$_expectedSalary, engagement=$_engagement',
    );
    if (_backendAreas.isEmpty) {
      debugPrint('[ONBOARDING] Fetching backend service areas for mapping...');
      try {
        _backendAreas = await ref
            .read(onboardingRepositoryProvider)
            .getServiceAreas();
        debugPrint(
          '[ONBOARDING] Fetched ${_backendAreas.length} backend areas',
        );
      } catch (e) {
        debugPrint('[ONBOARDING] Failed to fetch backend areas: $e');
      }
    }

    // Map selected areas to backend area IDs
    final areaIds = <String>[];
    for (final areaName in _selectedAreas) {
      final match = _backendAreas.firstWhere((a) {
        final name = (a['name'] ?? '').toString().toLowerCase();
        final target = areaName.toLowerCase();
        return name.contains(target) || target.contains(name);
      }, orElse: () => <String, dynamic>{});
      if (match.isNotEmpty && match['id'] != null) {
        areaIds.add(match['id'].toString());
      }
    }

    // If areas could not be resolved from backend (offline / unauthenticated mock), fallback cleanly
    if (areaIds.isEmpty) {
      for (final area in _selectedAreas) {
        areaIds.add(
          'area-${area.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-')}',
        );
      }
    }

    // Map selected timings to TimeWindowDto format
    final windows = <Map<String, dynamic>>[];
    for (final timingLabel in _selectedTimings) {
      final match = _availableTimings.firstWhere(
        (t) => t['label'] == timingLabel,
        orElse: () => <String, String>{},
      );
      if (match.isNotEmpty && match['start'] != null && match['end'] != null) {
        windows.add({'start': match['start']!, 'end': match['end']!});
      }
    }
    if (windows.isEmpty) {
      windows.add({'start': '08:00', 'end': '18:00'});
    }

    debugPrint(
      '[ONBOARDING] Local validation completed: mapped areaIds=${areaIds.length}, windows=${windows.length}',
    );

    // Save preferences including salary, areaIds and timeWindows
    final prefSaved = await ref
        .read(onboardingStateProvider.notifier)
        .savePreferences(
          engagementPreference: _engagement,
          expectedSalary: _expectedSalary.toInt(),
          areaIds: areaIds,
          timeWindows: windows,
        );

    if (!prefSaved) {
      final error = ref.read(onboardingStateProvider).errorMessage;
      debugPrint('[ONBOARDING] savePreferences failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error ?? 'Failed to save preferences. Please try again.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    final success = await ref
        .read(onboardingStateProvider.notifier)
        .submitVerification();

    debugPrint('[ONBOARDING] Submission result: success=$success');

    if (!mounted) return;

    if (success) {
      widget.onSubmit();
    } else {
      final error = ref.read(onboardingStateProvider).errorMessage;
      debugPrint('[ONBOARDING] Submission failed: error=$error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ??
                'Submission failed. Your draft has been preserved. Tap Submit to try again.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingStateProvider).isLoading;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 12,
                      color: AppColors.primaryDark,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'STEP 6 OF 6 • PREFERENCES',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                '100% Complete',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: const LinearProgressIndicator(
              value: 1.0,
              minHeight: 6,
              backgroundColor: AppColors.primarySurface,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 24),

          // Title & Description
          const Text(
            'Work Preferences',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select your work schedule, preferred locations, and expected pay.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textBody,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),

          // Engagement Type Selection
          const Text(
            'Engagement Type',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildChoiceChip('Full-Time', 'FULL_TIME'),
              _buildChoiceChip('Part-Time', 'PART_TIME'),
              _buildChoiceChip('Live-In', 'LIVE_IN'),
            ],
          ),
          const SizedBox(height: 24),

          // Expected Salary
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Expected Monthly Salary',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '₹${_expectedSalary.toInt().toString()}/month',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _expectedSalary,
            min: 8000,
            max: 50000,
            divisions: 42,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySurface,
            onChanged: (val) {
              setState(() {
                _expectedSalary = val;
              });
            },
          ),
          if (_pricingGuidanceText != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Row(
                children: [
                  Icon(
                    _isPricingGuidanceLive
                        ? Icons.verified_outlined
                        : Icons.info_outline,
                    size: 14,
                    color: _isPricingGuidanceLive
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _pricingGuidanceText!,
                      style: TextStyle(
                        fontSize: 12,
                        color: _isPricingGuidanceLive
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),

          // Preferred Work Areas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Preferred Locations',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeadline,
                ),
              ),
              TextButton.icon(
                onPressed: _isLoadingAreas ? null : _handleAutoLocate,
                icon: const Icon(
                  Icons.my_location,
                  size: 14,
                  color: AppColors.primary,
                ),
                label: const Text(
                  'Auto-Detect',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (_isLoadingAreas) ...[
            const SizedBox(height: 6),
            const Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Loading verified service zones...',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ] else if (_areasLoadError != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Offline locations active. Tap to refresh.',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ),
                GestureDetector(
                  onTap: _fetchAreas,
                  child: const Text(
                    'Retry',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _preferredAreas.map((area) {
              final isSelected = _selectedAreas.contains(area);
              return FilterChip(
                label: Text(area),
                selected: isSelected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedAreas.add(area);
                    } else {
                      _selectedAreas.remove(area);
                    }
                    if (_selectedAreas.isNotEmpty) {
                      _areasError = null;
                    }
                  });
                },
                selectedColor: AppColors.primaryLight,
                checkmarkColor: AppColors.primaryDark,
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppColors.primaryDark
                      : AppColors.textHeadline,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }).toList(),
          ),
          if (_areasError != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.error.withAlpha(80)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 15,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _areasError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Available Timings
          const Text(
            'Available Timings',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _availableTimings.map((t) {
              final label = t['label']!;
              final isSelected = _selectedTimings.contains(label);
              return FilterChip(
                label: Text(label),
                selected: isSelected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedTimings.add(label);
                    } else {
                      _selectedTimings.remove(label);
                    }
                    if (_selectedTimings.isNotEmpty) {
                      _timingsError = null;
                    }
                  });
                },
                selectedColor: AppColors.primaryLight,
                checkmarkColor: AppColors.primaryDark,
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppColors.primaryDark
                      : AppColors.textHeadline,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }).toList(),
          ),
          if (_timingsError != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.error.withAlpha(80)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 15,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _timingsError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 40),

          // Navigation Buttons (Back & Submit)
          Row(
            children: [
              if (widget.onBack != null) ...[
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: isLoading ? null : widget.onBack,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textNavy,
                        side: const BorderSide(color: AppColors.borderLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_back_rounded, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Back',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _showSubmitConfirmationDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Review and Submit',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceChip(String label, String value) {
    final isSelected = _engagement == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _engagement = value);
      },
      selectedColor: AppColors.primaryLight,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primaryDark : AppColors.textHeadline,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
