import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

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
  String _engagement = 'FULL_TIME'; // Dynamic per selected category
  String? _activeCategory;
  ChargeBasis? _selectedBasis;
  final Map<ChargeBasis, String> _amountsByBasis = <ChargeBasis, String>{};
  final TextEditingController _salaryController = TextEditingController();
  final TextEditingController _areaSearchController = TextEditingController();
  String _areaSearchQuery = '';
  bool _isSubmitting = false;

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
  String? _basisError;
  String? _salaryError;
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
    final obState = ref.read(onboardingStateProvider);
    final draft = obState.draftData;
    if (draft['engagementPreference'] != null) {
      _engagement = draft['engagementPreference'] as String;
    }
    final selectedRoles = (draft['roles'] as List?)?.cast<String>() ??
        obState.profile?.categoryIds ??
        [];
    if (selectedRoles.isNotEmpty) {
      _activeCategory = selectedRoles.first;
    }
    final initialConfig = CategoryEngagementConfig.resolve(_activeCategory);
    if (!initialConfig.allowedEngagements.any((e) => e.value == _engagement)) {
      _engagement = initialConfig.allowedEngagements.first.value;
    }
    _selectedBasis = ChargeBasis.tryParse(
      draft['salaryPeriod'] ??
          draft['salaryCadence'] ??
          obState.profile?.salaryPeriod,
    );
    final rawSalary = draft['expectedSalary'] ?? obState.profile?.expectedSalary;
    if (rawSalary != null && rawSalary.toString().trim().isNotEmpty) {
      final salaryStr = rawSalary.toString().trim();
      _salaryController.text = salaryStr;
      if (_selectedBasis != null) {
        _amountsByBasis[_selectedBasis!] = salaryStr;
      }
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
    // BUG-015: Ensure initial timings maintain mutual exclusivity
    const fullDay = 'Full Day (08:00 - 18:00)';
    if (_selectedTimings.contains(fullDay) && _selectedTimings.length > 1) {
      _selectedTimings.remove(fullDay);
    }

    _fetchAreas();
    _fetchPricingGuidance();
  }

  @override
  void dispose() {
    _salaryController.dispose();
    _areaSearchController.dispose();
    super.dispose();
  }

  List<int> _getSalaryPresetsForBasis(ChargeBasis? basis) {
    switch (basis) {
      case ChargeBasis.daily:
        return const [500, 800, 1200, 1500, 2000, 3000];
      case ChargeBasis.hourly:
        return const [100, 150, 200, 300, 500];
      case ChargeBasis.monthly:
      default:
        // Supports bands > ₹50,000 (BUG-012)
        return const [15000, 25000, 35000, 50000, 65000, 80000, 100000];
    }
  }

  String _formatThousands(int number) {
    if (number >= 100000) {
      final lakhs = number / 100000;
      return '${lakhs == lakhs.roundToDouble() ? lakhs.toInt() : lakhs}L';
    }
    if (number >= 1000) {
      final k = number / 1000;
      return '${k == k.roundToDouble() ? k.toInt() : k}k';
    }
    return number.toString();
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
        final minRupees = ((guidance['minMinor'] as num? ?? 0) / 100).toInt();
        final maxRupees = ((guidance['maxMinor'] as num? ?? 0) / 100).toInt();
        final periodBasis = ChargeBasis.tryParse(guidance['period']);
        final unitSuffix = periodBasis?.shortUnit ?? '';
        final basis = guidance['basis']?.toString() ?? 'Market benchmark';
        setState(() {
          if (minRupees > 0 && maxRupees > 0) {
            _pricingGuidanceText =
                'Live market guide: ₹$minRupees – ₹$maxRupees${unitSuffix.isNotEmpty ? ' $unitSuffix' : ''} ($basis)';
            _isPricingGuidanceLive = true;
          } else {
            _pricingGuidanceText =
                'Live benchmark ($basis) available after selecting service area.';
            _isPricingGuidanceLive = true;
          }
        });
      } else if (mounted) {
        setState(() {
          _pricingGuidanceText =
              'Live rate guide unavailable offline. Choose Daily, Hourly, or Monthly basis and enter your ₹ charge.';
          _isPricingGuidanceLive = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pricingGuidanceText =
              'Live rate guide unavailable offline. Choose Daily, Hourly, or Monthly basis and enter your ₹ charge.';
          _isPricingGuidanceLive = false;
        });
      }
    }
  }

  Future<void> _handleAutoLocate() async {
    setState(() => _isLoadingAreas = true);
    try {
      final locService = ref.read(locationServiceProvider);
      final coords = await locService.getCurrentPosition();

      final resolved = await ref
          .read(onboardingRepositoryProvider)
          .resolveServiceArea(
            latitude: coords.latitude,
            longitude: coords.longitude,
          );
      if (!mounted) return;
      if (resolved != null) {
        final name = (resolved['name'] ?? resolved['areaName'] ?? '')
            .toString()
            .trim();
        if (name.isNotEmpty) {
          setState(() {
            _selectedAreas.add(name);
            if (!_preferredAreas.contains(name)) {
              _preferredAreas.add(name);
            }
            _areasError = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Auto-detected service zone: $name'),
              backgroundColor: AppColors.primary,
            ),
          );
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No service zone found for your current location. Please select your preferred areas manually.',
          ),
          backgroundColor: AppColors.warning,
        ),
      );
    } on LocationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location auto-detect unavailable. Please select your preferred areas below.',
            ),
            backgroundColor: AppColors.error,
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
    if (_isSubmitting) return;
    debugPrint('[ONBOARDING] Review and Submit tapped');
    bool hasError = false;
    if (_selectedBasis == null) {
      _basisError = 'Please select Daily, Hourly, or Monthly basis.';
      hasError = true;
    } else {
      _basisError = null;
    }
    final amountErr = ChargeBasis.validateAmount(
      basis: _selectedBasis,
      rawAmount: _salaryController.text,
    );
    if (amountErr != null) {
      _salaryError = amountErr;
      hasError = true;
    } else {
      _salaryError = null;
    }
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
      // BUG-015: Validate mutual exclusivity
      const fullDay = 'Full Day (08:00 - 18:00)';
      if (_selectedTimings.contains(fullDay) && _selectedTimings.length > 1) {
        _timingsError =
            'Full Day cannot be combined with individual time slots.';
        hasError = true;
      } else {
        _timingsError = null;
      }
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
        content: const SingleChildScrollView(
          child: Text(
            'Your profile and KYC documents will be sent to the SevaNest operations team for verification. You cannot edit submitted details while in review.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textBody,
              height: 1.4,
            ),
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
            onPressed: _isSubmitting
                ? null
                : () {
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
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final salaryValue =
          ChargeBasis.parsePositiveRupeeAmount(_salaryController.text) ?? 0;
      final basis = _selectedBasis;
      debugPrint(
        '[ONBOARDING] Local validation started: areas=${_selectedAreas.length}, timings=${_selectedTimings.length}, salary=$salaryValue, basis=${basis?.apiValue}, engagement=$_engagement',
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

      // Map selected areas to backend area IDs (only legitimate backend IDs)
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

      // Do not invent synthetic area slugs (BUG-014). Backend expects valid foreign keys.
      // Human-readable area names are passed into draft storage via areaNames.

      // Map selected timings to TimeWindowDto format
      final windows = <Map<String, dynamic>>[];
      for (final timingLabel in _selectedTimings) {
        final match = _availableTimings.firstWhere(
          (t) => t['label'] == timingLabel,
          orElse: () => <String, String>{},
        );
        if (match.isNotEmpty &&
            match['start'] != null &&
            match['end'] != null) {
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
            expectedSalary: salaryValue,
            areaIds: areaIds,
            areaNames: _selectedAreas.toList(),
            timeWindows: windows,
            salaryPeriod: basis?.apiValue,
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
        // BUG-016: Show clear dedicated success confirmation
        await _showSuccessConfirmationDialog();
      } else {
        final rawError = ref.read(onboardingStateProvider).errorMessage;
        final cleanError = PhoneNumberUtils.sanitizeErrorMessage(
          rawError,
          defaultMessage:
              'Submission failed. Your draft has been preserved. Tap Submit to try again.',
        );
        debugPrint('[ONBOARDING] Submission failed: error=$cleanError');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cleanError),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showSuccessConfirmationDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 40,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Application Submitted!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your profile and KYC documents have been submitted to the SevaNest operations team for verification. You can track your approval status anytime.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textBody,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('viewVerificationStatusButton'),
              onPressed: () {
                Navigator.pop(ctx);
                widget.onSubmit();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'View Verification Status',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingStateProvider).isLoading;
    final horizontalPad = ResponsiveLayout.horizontalPadding(context);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 12.0),
      child: ResponsiveContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Step Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 12,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'STEP 6 OF 6 • PREFERENCES',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    '100% Complete',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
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

            // Engagement Type Selection (Category-Specific)
            Builder(
              builder: (context) {
                final obDraft = ref.watch(onboardingStateProvider).draftData;
                final selectedRoles = (obDraft['roles'] as List?)?.cast<String>() ??
                    ref.watch(onboardingStateProvider).profile?.categoryIds ??
                    [];
                final effectiveCategory = _activeCategory ?? (selectedRoles.isNotEmpty ? selectedRoles.first : null);
                final config = CategoryEngagementConfig.resolve(effectiveCategory);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Engagement Type',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textHeadline,
                          ),
                        ),
                        if (effectiveCategory != null)
                          Text(
                            config.categoryName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                      ],
                    ),
                    if (selectedRoles.length > 1) ...[
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: selectedRoles.map((role) {
                            final isCurrent = effectiveCategory == role;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(role),
                                selected: isCurrent,
                                onSelected: (val) {
                                  if (val) {
                                    setState(() {
                                      _activeCategory = role;
                                      final newCfg = CategoryEngagementConfig.resolve(role);
                                      if (!newCfg.allowedEngagements.any((e) => e.value == _engagement)) {
                                        _engagement = newCfg.allowedEngagements.first.value;
                                      }
                                    });
                                  }
                                },
                                selectedColor: AppColors.primaryLight,
                                labelStyle: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                                  color: isCurrent ? AppColors.primaryDark : AppColors.textSecondary,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      key: const Key('exampleRequirementContainer'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBgTint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primaryLight),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.info_outline_rounded,
                              size: 15,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Example Requirement: ${config.exampleRequirement}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryDark,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: config.allowedEngagements.map((opt) {
                        return _buildChoiceChip(opt.label, opt.value);
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Fixing Charge Basis & Amount
            const Text(
              'Fixing Charge Basis & Amount',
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
              children: ChargeBasis.workerSelectable.map((basis) {
                final isSelected = _selectedBasis == basis;
                return ChoiceChip(
                  label: Text(basis.label),
                  selected: isSelected,
                  onSelected: (_) => _selectBasis(basis),
                  selectedColor: AppColors.primaryLight,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.primaryDark
                        : AppColors.textHeadline,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            if (_basisError != null) ...[
              const SizedBox(height: 6),
              Text(
                _basisError!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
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
                }
              },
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
            ),
            const SizedBox(height: 8),
            // Quick salary preset chips supporting bands > ₹50,000 (BUG-012)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final amount in _getSalaryPresetsForBasis(_selectedBasis))
                    Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: ActionChip(
                        label: Text('₹${_formatThousands(amount)}'),
                        backgroundColor:
                            _salaryController.text.trim() == amount.toString()
                                ? AppColors.primaryLight
                                : AppColors.background,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              _salaryController.text.trim() == amount.toString()
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                          color:
                              _salaryController.text.trim() == amount.toString()
                                  ? AppColors.primaryDark
                                  : AppColors.textHeadline,
                        ),
                        onPressed: () {
                          setState(() {
                            final str = amount.toString();
                            _salaryController.text = str;
                            _salaryController.selection =
                                TextSelection.collapsed(offset: str.length);
                            final activeBasis = _selectedBasis;
                            if (activeBasis != null) {
                              _amountsByBasis[activeBasis] = str;
                            }
                            _salaryError = null;
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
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
                const Expanded(
                  child: Text(
                    'Preferred Locations',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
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
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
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
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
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
            // Search / Add Location (BUG-014)
            TextField(
              controller: _areaSearchController,
              onChanged: (val) {
                setState(() => _areaSearchQuery = val.trim());
              },
              decoration: InputDecoration(
                hintText: 'Search or add location...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: _areaSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 16),
                        onPressed: () {
                          _areaSearchController.clear();
                          setState(() => _areaSearchQuery = '');
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final query = _areaSearchQuery.toLowerCase();
                final filtered = query.isEmpty
                    ? _preferredAreas
                    : _preferredAreas
                        .where((a) => a.toLowerCase().contains(query))
                        .toList();
                final exactMatch = _preferredAreas.any(
                  (a) => a.toLowerCase() == query,
                );
                final canAddCustom = query.isNotEmpty && !exactMatch;

                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...filtered.map((area) {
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
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      );
                    }),
                    if (canAddCustom)
                      ActionChip(
                        key: const Key('addCustomLocationChip'),
                        avatar: const Icon(
                          Icons.add_location_alt_outlined,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        label: Text('Add "$_areaSearchQuery"'),
                        backgroundColor: AppColors.primaryLight,
                        labelStyle: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onPressed: () {
                          final newArea = _areaSearchQuery.trim();
                          if (newArea.isNotEmpty) {
                            setState(() {
                              if (!_preferredAreas.contains(newArea)) {
                                _preferredAreas.add(newArea);
                              }
                              _selectedAreas.add(newArea);
                              _areasError = null;
                              _areaSearchController.clear();
                              _areaSearchQuery = '';
                            });
                          }
                        },
                      ),
                  ],
                );
              },
            ),
            if (_areaSearchQuery.isNotEmpty &&
                _selectedAreas.any((a) =>
                    !a.toLowerCase().contains(_areaSearchQuery.toLowerCase()))) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Also selected: ',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  for (final area in _selectedAreas.where((a) =>
                      !a.toLowerCase().contains(_areaSearchQuery.toLowerCase())))
                    Chip(
                      label: Text(area, style: const TextStyle(fontSize: 11)),
                      backgroundColor: AppColors.primaryLight,
                      deleteIcon: const Icon(Icons.close_rounded, size: 12),
                      onDeleted: () {
                        setState(() {
                          _selectedAreas.remove(area);
                        });
                      },
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                ],
              ),
            ],
            if (_areasError != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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
                      // BUG-015: Enforce mutual exclusivity
                      const fullDay = 'Full Day (08:00 - 18:00)';
                      if (label == fullDay) {
                        if (val) {
                          _selectedTimings.clear();
                          _selectedTimings.add(fullDay);
                        } else {
                          _selectedTimings.remove(fullDay);
                        }
                      } else {
                        if (val) {
                          _selectedTimings.remove(fullDay);
                          _selectedTimings.add(label);
                        } else {
                          _selectedTimings.remove(label);
                        }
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
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            if (_timingsError != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 50),
                      child: OutlinedButton(
                        onPressed: isLoading ? null : widget.onBack,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textNavy,
                          minimumSize: const Size(64, 50),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          side: const BorderSide(color: AppColors.borderLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.arrow_back_rounded, size: 16),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Back',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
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
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 50),
                    child: ElevatedButton(
                      onPressed: (_isSubmitting || isLoading)
                          ? null
                          : _showSubmitConfirmationDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(64, 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: (_isSubmitting || isLoading)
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
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Review and Submit',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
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
