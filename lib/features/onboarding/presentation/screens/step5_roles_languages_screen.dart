import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class OnboardingStep5RolesLanguagesScreen extends ConsumerStatefulWidget {
  const OnboardingStep5RolesLanguagesScreen({
    super.key,
    required this.onNext,
    this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  ConsumerState<OnboardingStep5RolesLanguagesScreen> createState() =>
      _OnboardingStep5RolesLanguagesScreenState();
}

class _OnboardingStep5RolesLanguagesScreenState
    extends ConsumerState<OnboardingStep5RolesLanguagesScreen> {
  static const Map<String, String> _languageCodeMap = {
    'Hindi': 'hi',
    'English': 'en',
    'Telugu': 'te',
    'Tamil': 'ta',
    'Kannada': 'kn',
    'Marathi': 'mr',
    'Bengali': 'bn',
  };

  final List<String> _availableRoles = [
    'House Cleaning',
    'Cooking & Chef',
    'Elderly Care',
    'Baby Care / Nanny',
    'Driver',
    'Gardener',
  ];

  final List<String> _availableLanguages = [
    'Hindi',
    'English',
    'Telugu',
    'Tamil',
    'Kannada',
    'Marathi',
    'Bengali',
  ];

  final Set<String> _selectedRoles = {'House Cleaning'};
  final Set<String> _selectedLanguages = {'Hindi', 'English'};
  int _experienceYears = 3;
  List<Map<String, dynamic>> _backendCategories = [];
  bool _isLoadingCategories = true;
  String? _categoriesError;
  String? _rolesError;
  String? _languagesError;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(onboardingStateProvider).draftData;
    if (draft['roles'] != null) {
      _selectedRoles.clear();
      _selectedRoles.addAll(List<String>.from(draft['roles'] as List));
    }
    if (draft['languages'] != null) {
      _selectedLanguages.clear();
      // Handle either names or codes in draft
      final draftLangs = List<String>.from(draft['languages'] as List);
      for (final item in draftLangs) {
        final matchingName = _languageCodeMap.entries
            .firstWhere(
              (e) => e.value == item || e.key == item,
              orElse: () => MapEntry(item, item),
            )
            .key;
        _selectedLanguages.add(matchingName);
      }
    }
    if (draft['experienceYears'] != null) {
      _experienceYears = draft['experienceYears'] as int;
    }

    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    setState(() {
      _isLoadingCategories = true;
      _categoriesError = null;
    });
    try {
      final categories = await ref
          .read(onboardingRepositoryProvider)
          .getServiceCategories();
      if (mounted) {
        setState(() {
          _backendCategories = categories;
          _isLoadingCategories = false;
          for (final cat in categories) {
            final name = (cat['name'] ?? '').toString().trim();
            if (name.isNotEmpty && !_availableRoles.contains(name)) {
              _availableRoles.add(name);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
          _categoriesError =
              'Could not load live categories. Using offline options.';
        });
      }
    }
  }

  Future<void> _handleSaveAndNext() async {
    bool hasError = false;
    if (_selectedRoles.isEmpty) {
      _rolesError = 'Please select at least one role/service.';
      hasError = true;
    } else {
      _rolesError = null;
    }
    if (_selectedLanguages.isEmpty) {
      _languagesError = 'Please select at least one language you speak.';
      hasError = true;
    } else {
      _languagesError = null;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    // Convert selected display languages to backend ISO codes (defaulting to lower-case 2 letters)
    final languageCodes = _selectedLanguages.map((lang) {
      return _languageCodeMap[lang] ?? lang.toLowerCase().substring(0, 2);
    }).toList();

    if (_backendCategories.isEmpty) {
      try {
        _backendCategories = await ref
            .read(onboardingRepositoryProvider)
            .getServiceCategories();
      } catch (e) {
        debugPrint('[ONBOARDING] Failed to load service categories: $e');
      }
    }

    // Map selected role names to backend service category IDs
    final categoryIds = <String>[];
    for (final role in _selectedRoles) {
      final match = _backendCategories.firstWhere((c) {
        final name = (c['name'] ?? '').toString().toLowerCase();
        final code = (c['code'] ?? '').toString().toLowerCase();
        final r = role.toLowerCase();
        return name.contains(r) || r.contains(name) || code.contains(r);
      }, orElse: () => <String, dynamic>{});
      if (match.isNotEmpty && match['id'] != null) {
        categoryIds.add(match['id'].toString());
      }
    }

    // If categories could not be fetched from backend (e.g. offline or unauthenticated mock), fallback cleanly
    if (categoryIds.isEmpty) {
      for (final role in _selectedRoles) {
        categoryIds.add(
          'cat-${role.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-')}',
        );
      }
    }

    final success = await ref
        .read(onboardingStateProvider.notifier)
        .saveRolesAndLanguages(
          roleCategoryIds: categoryIds,
          languageCodes: languageCodes,
          experienceYears: _experienceYears,
          preferredLanguageCode: languageCodes.isNotEmpty
              ? languageCodes.first
              : 'hi',
        );

    // Also persist human readable draft for UI
    await ref.read(onboardingStateProvider.notifier).saveStepDraft({
      'roles': _selectedRoles.toList(),
      'roleCategoryIds': categoryIds,
      'languages': languageCodes,
      'preferredLanguage': languageCodes.isNotEmpty
          ? languageCodes.first
          : 'hi',
      'experienceYears': _experienceYears,
    }, nextStep: 6);

    if (mounted) {
      if (success) {
        widget.onNext();
      } else {
        final error = ref.read(onboardingStateProvider).errorMessage;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error ?? 'Failed to save roles. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.work_outline_rounded,
                      size: 12,
                      color: AppColors.primaryDark,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'STEP 5 OF 6 • WORK PROFILE',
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
                '83% Done',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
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
              value: 5 / 6,
              minHeight: 6,
              backgroundColor: AppColors.primarySurface,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 24),

          // Title & Description
          const Text(
            'What work do you do?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select your services, experience, and languages spoken.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textBody,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),

          // Section 1: Services / Roles
          const Text(
            'Your Services',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
            ),
          ),
          if (_isLoadingCategories) ...[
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
                    'Fetching latest verified service categories...',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ] else if (_categoriesError != null) ...[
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
                    'Offline catalogue active. Tap to refresh.',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ),
                GestureDetector(
                  onTap: _fetchCategories,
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
            children: _availableRoles.map((role) {
              final isSelected = _selectedRoles.contains(role);
              return FilterChip(
                label: Text(role),
                selected: isSelected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedRoles.add(role);
                    } else {
                      _selectedRoles.remove(role);
                    }
                    if (_selectedRoles.isNotEmpty) {
                      _rolesError = null;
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
                  fontSize: 13,
                ),
              );
            }).toList(),
          ),
          if (_rolesError != null) ...[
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
                      _rolesError!,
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

          // Section 2: Experience Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Years of Experience',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeadline,
                ),
              ),
              Text(
                '$_experienceYears Years',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _experienceYears.toDouble(),
            min: 0,
            max: 20,
            divisions: 20,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySurface,
            onChanged: (val) {
              setState(() {
                _experienceYears = val.toInt();
              });
            },
          ),
          const SizedBox(height: 20),

          // Section 3: Languages Spoken
          const Text(
            'Languages Spoken',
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
            children: _availableLanguages.map((lang) {
              final isSelected = _selectedLanguages.contains(lang);
              return FilterChip(
                label: Text(lang),
                selected: isSelected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedLanguages.add(lang);
                    } else {
                      _selectedLanguages.remove(lang);
                    }
                    if (_selectedLanguages.isNotEmpty) {
                      _languagesError = null;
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
                  fontSize: 13,
                ),
              );
            }).toList(),
          ),
          if (_languagesError != null) ...[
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
                      _languagesError!,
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

          // Navigation Buttons (Back & Next)
          Row(
            children: [
              if (widget.onBack != null) ...[
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: widget.onBack,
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
                    onPressed: _handleSaveAndNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Next',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 16),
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
}
