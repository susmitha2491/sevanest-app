import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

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
    'Gujarati': 'gu',
    'Malayalam': 'ml',
    'Odia': 'or',
    'Punjabi': 'pa',
    'Assamese': 'as',
    'Urdu': 'ur',
    'Bhojpuri': 'bho',
    'Maithili': 'mai',
    'Marwari': 'mwr',
    'Konkani': 'kok',
    'Nepali': 'ne',
    'Sindhi': 'sd',
    'Chhattisgarhi': 'hne',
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
    'Gujarati',
    'Malayalam',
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

  final _rolesKey = GlobalKey();
  final _languagesKey = GlobalKey();

  final Set<String> _selectedRoles = {'House Cleaning'};
  final Set<String> _selectedLanguages = {'Hindi', 'English'};
  int _experienceYears = 3;
  List<Map<String, dynamic>> _backendCategories = [];
  bool _isLoadingCategories = true;
  String? _categoriesError;
  String? _rolesError;
  String? _languagesError;
  String? _otherServiceName;
  bool _isOtherServiceSelected = false;
  String? _otherLanguageName;
  bool _isOtherLanguageSelected = false;

  final _otherServiceController = TextEditingController();
  final _otherLanguageController = TextEditingController();

  @override
  void dispose() {
    _otherServiceController.dispose();
    _otherLanguageController.dispose();
    super.dispose();
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_rolesError != null) {
      target = _rolesKey;
    } else if (_languagesError != null) {
      target = _languagesKey;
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
      if (key.contains('role') || key.contains('category')) {
        _rolesError = msg;
      } else if (key.contains('lang')) {
        _languagesError = msg;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final draft = ref.read(onboardingStateProvider).draftData;
    if (draft['roles'] != null) {
      _selectedRoles.clear();
      _selectedRoles.addAll(List<String>.from(draft['roles'] as List));
    }
    if (draft['otherServiceName'] != null) {
      _otherServiceName = draft['otherServiceName'] as String?;
      _otherServiceController.text = _otherServiceName ?? '';
    }
    if (draft['isOtherServiceSelected'] != null) {
      _isOtherServiceSelected = draft['isOtherServiceSelected'] as bool;
    } else {
      _isOtherServiceSelected = _selectedRoles.contains('Other');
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
    if (draft['otherLanguageName'] != null) {
      _otherLanguageName = draft['otherLanguageName'] as String?;
      _otherLanguageController.text = _otherLanguageName ?? '';
    }
    if (draft['isOtherLanguageSelected'] != null) {
      _isOtherLanguageSelected = draft['isOtherLanguageSelected'] as bool;
    } else {
      _isOtherLanguageSelected = _selectedLanguages.contains('Other');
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

  void _showCustomExperienceDialog() {
    final controller = TextEditingController(text: _experienceYears.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Enter Years of Experience'),
        content: TextField(
          key: const Key('customExperienceTextField'),
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Experience (in years)',
            hintText: 'e.g. 25',
            suffixText: 'Years',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim());
              if (val != null && val >= 0) {
                setState(() => _experienceYears = val);
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Set'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSaveAndNext() async {
    bool hasError = false;

    // Validate roles / services
    if (_selectedRoles.isEmpty) {
      _rolesError = 'Please select at least one role/service.';
      hasError = true;
    } else if (_isOtherServiceSelected &&
        (_otherServiceName == null || _otherServiceName!.trim().isEmpty)) {
      _rolesError = 'Please specify your other service.';
      hasError = true;
    } else {
      _rolesError = null;
    }

    // Validate languages
    if (_selectedLanguages.isEmpty) {
      _languagesError = 'Please select at least one language you speak.';
      hasError = true;
    } else if (_isOtherLanguageSelected &&
        (_otherLanguageName == null || _otherLanguageName!.trim().isEmpty)) {
      _languagesError = 'Please specify your other language.';
      hasError = true;
    } else {
      _languagesError = null;
    }

    if (hasError) {
      setState(() {});
      _scrollToFirstError();
      return;
    }

    // Convert selected display languages to backend ISO codes, preserving all selected
    final languageCodes = <String>[];
    for (final lang in _selectedLanguages) {
      if (lang != 'Other') {
        final code = _languageCodeMap[lang] ??
            (lang.length >= 2 ? lang.toLowerCase().substring(0, 2) : lang.toLowerCase());
        if (!languageCodes.contains(code)) {
          languageCodes.add(code);
        }
      }
    }
    if (_isOtherLanguageSelected &&
        _otherLanguageName != null &&
        _otherLanguageName!.trim().isNotEmpty) {
      final customLang = _otherLanguageName!.trim();
      final code = _languageCodeMap[customLang] ??
          (customLang.length >= 2
              ? customLang.toLowerCase().substring(0, 2)
              : customLang.toLowerCase());
      if (!languageCodes.contains(code)) {
        languageCodes.add(code);
      }
    }

    if (_backendCategories.isEmpty) {
      try {
        _backendCategories = await ref
            .read(onboardingRepositoryProvider)
            .getServiceCategories();
      } catch (e) {
        debugPrint('[ONBOARDING] Failed to load service categories: $e');
      }
    }

    // Map selected role names to backend service category IDs, preserving all selections
    final categoryIds = <String>[];
    final selectedRoleNames = <String>[];
    for (final role in _selectedRoles) {
      if (role != 'Other') {
        selectedRoleNames.add(role);
      }
    }
    if (_isOtherServiceSelected &&
        _otherServiceName != null &&
        _otherServiceName!.trim().isNotEmpty) {
      selectedRoleNames.add(_otherServiceName!.trim());
    }

    for (final role in selectedRoleNames) {
      final match = _backendCategories.firstWhere((c) {
        final name = (c['name'] ?? '').toString().toLowerCase();
        final code = (c['code'] ?? '').toString().toLowerCase();
        final r = role.toLowerCase();
        return name.contains(r) || r.contains(name) || code.contains(r);
      }, orElse: () => <String, dynamic>{});
      if (match.isNotEmpty && match['id'] != null) {
        categoryIds.add(match['id'].toString());
      }
      // Note: If no backend category matches (such as custom service 'Other' / 'Pet Care'),
      // we do NOT generate fake slug like 'cat-pet-care' (BUG-017) because backend strictly
      // expects valid UUIDs. Custom services are preserved in draft and profile notes.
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
      'otherServiceName': _otherServiceName,
      'isOtherServiceSelected': _isOtherServiceSelected,
      'languages': _selectedLanguages.toList(),
      'languageCodes': languageCodes,
      'otherLanguageName': _otherLanguageName,
      'isOtherLanguageSelected': _isOtherLanguageSelected,
      'preferredLanguage': languageCodes.isNotEmpty
          ? languageCodes.first
          : 'hi',
      'experienceYears': _experienceYears,
    }, nextStep: 6);

    if (mounted) {
      if (success) {
        widget.onNext();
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
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.horizontalPadding(context),
        vertical: 12.0,
      ),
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
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.work_outline_rounded,
                          size: 12,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'STEP 5 OF 6 • WORK PROFILE',
                            overflow: TextOverflow.ellipsis,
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
          KeyedSubtree(
            key: _rolesKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                  children: [
                    ..._availableRoles.map((role) {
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
                    }),
                    FilterChip(
                      key: const Key('otherServiceChip'),
                      label: const Text('Other'),
                      selected: _isOtherServiceSelected,
                      onSelected: (val) {
                        setState(() {
                          _isOtherServiceSelected = val;
                          if (val) {
                            _selectedRoles.add('Other');
                          } else {
                            _selectedRoles.remove('Other');
                            _otherServiceName = null;
                            _otherServiceController.clear();
                          }
                          if (_selectedRoles.isNotEmpty) {
                            _rolesError = null;
                          }
                        });
                      },
                      selectedColor: AppColors.primaryLight,
                      checkmarkColor: AppColors.primaryDark,
                      labelStyle: TextStyle(
                        color: _isOtherServiceSelected
                            ? AppColors.primaryDark
                            : AppColors.textHeadline,
                        fontWeight: _isOtherServiceSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                if (_isOtherServiceSelected) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const Key('otherServiceInputField'),
                    controller: _otherServiceController,
                    onChanged: (val) {
                      _otherServiceName = val;
                      if (_rolesError != null && val.trim().isNotEmpty) {
                        setState(() => _rolesError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Specify Service',
                      hintText: 'e.g. Pet Care, Electrician, Plumber',
                      hintStyle: const TextStyle(
                        color: AppColors.textPlaceholder,
                        fontSize: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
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
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section 2: Experience Slider & Presets (Supporting > 20 Years)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Years of Experience',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$_experienceYears ${_experienceYears == 1 ? 'Year' : 'Years'}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: _experienceYears.clamp(0, 40).toDouble(),
            min: 0,
            max: 40,
            divisions: 40,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySurface,
            onChanged: (val) {
              setState(() {
                _experienceYears = val.toInt();
              });
            },
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final exp in [1, 3, 5, 10, 15, 20, 25, 30])
                  Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ActionChip(
                      label: Text('$exp Yrs'),
                      backgroundColor: _experienceYears == exp
                          ? AppColors.primaryLight
                          : AppColors.background,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: _experienceYears == exp
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _experienceYears == exp
                            ? AppColors.primaryDark
                            : AppColors.textBody,
                      ),
                      onPressed: () {
                        setState(() {
                          _experienceYears = exp;
                        });
                      },
                    ),
                  ),
                ActionChip(
                  label: const Text('Custom...'),
                  backgroundColor: AppColors.background,
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  onPressed: _showCustomExperienceDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section 3: Languages Spoken
          KeyedSubtree(
            key: _languagesKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                  children: [
                    ..._availableLanguages.map((lang) {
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
                    }),
                    FilterChip(
                      key: const Key('otherLanguageChip'),
                      label: const Text('Other'),
                      selected: _isOtherLanguageSelected,
                      onSelected: (val) {
                        setState(() {
                          _isOtherLanguageSelected = val;
                          if (val) {
                            _selectedLanguages.add('Other');
                          } else {
                            _selectedLanguages.remove('Other');
                            _otherLanguageName = null;
                            _otherLanguageController.clear();
                          }
                          if (_selectedLanguages.isNotEmpty) {
                            _languagesError = null;
                          }
                        });
                      },
                      selectedColor: AppColors.primaryLight,
                      checkmarkColor: AppColors.primaryDark,
                      labelStyle: TextStyle(
                        color: _isOtherLanguageSelected
                            ? AppColors.primaryDark
                            : AppColors.textHeadline,
                        fontWeight: _isOtherLanguageSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                if (_isOtherLanguageSelected) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const Key('otherLanguageInputField'),
                    controller: _otherLanguageController,
                    onChanged: (val) {
                      _otherLanguageName = val;
                      if (_languagesError != null && val.trim().isNotEmpty) {
                        setState(() => _languagesError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Specify Language',
                      hintText: 'e.g. Konkani, Maithili, Bhojpuri',
                      hintStyle: const TextStyle(
                        color: AppColors.textPlaceholder,
                        fontSize: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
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
              ],
            ),
          ),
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
                          Flexible(
                            child: Text(
                              'Back',
                              overflow: TextOverflow.ellipsis,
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
                        Flexible(
                          child: Text(
                            'Next',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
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
      ),
    );
  }
}
