import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 7: experience and languages.
/// Ported from `SevaNest-Worker-App/src/screens/ExperienceLanguagesScreen.tsx`.
class WorkExperienceScreen extends ConsumerStatefulWidget {
  const WorkExperienceScreen({super.key});

  @override
  ConsumerState<WorkExperienceScreen> createState() =>
      _WorkExperienceScreenState();
}

class _ExperienceBand {
  const _ExperienceBand(this.label, this.years, this.hint);

  final String label;
  final int years;
  final String hint;
}

class _LanguageOption {
  const _LanguageOption(this.code, this.name);

  final String code;
  final String name;
}

class _WorkExperienceScreenState extends ConsumerState<WorkExperienceScreen> {
  static const _bands = <_ExperienceBand>[
    _ExperienceBand('Fresher', 0, 'Just starting out'),
    _ExperienceBand('1-2 years', 2, 'Some paid experience'),
    _ExperienceBand('3-5 years', 4, 'Experienced'),
    _ExperienceBand('5+ years', 6, 'Veteran'),
  ];

  static const _languages = <_LanguageOption>[
    _LanguageOption('hi', 'Hindi'),
    _LanguageOption('en', 'English'),
    _LanguageOption('kn', 'Kannada'),
    _LanguageOption('ta', 'Tamil'),
    _LanguageOption('te', 'Telugu'),
    _LanguageOption('mr', 'Marathi'),
    _LanguageOption('bn', 'Bengali'),
    _LanguageOption('ml', 'Malayalam'),
    _LanguageOption('gu', 'Gujarati'),
    _LanguageOption('pa', 'Punjabi'),
  ];

  int _bandIndex = -1;
  final Set<String> _selectedLanguages = {};
  String _preferred = '';
  bool _saving = false;

  final _experienceKey = GlobalKey();
  final _languagesKey = GlobalKey();
  final _preferredKey = GlobalKey();

  String? _experienceError;
  String? _languagesError;
  String? _preferredError;

  @override
  void initState() {
    super.initState();
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;
    final years = (draft['experienceYears'] as num?)?.toInt();
    final months = state.profile?.experienceMonths;
    final resolvedYears = years ?? (months != null ? (months / 12).floor() : null);
    if (resolvedYears != null) {
      _bandIndex = _bandForYears(resolvedYears);
    }
    final draftLanguages = (draft['languages'] as List?)
        ?.map((e) => e.toString())
        .toList();
    final languageCodes =
        draftLanguages != null && draftLanguages.isNotEmpty
            ? draftLanguages
            : (state.profile?.languages ?? const <String>[]);
    _selectedLanguages.addAll(languageCodes);
    final profileLanguages = state.profile?.languages ?? const <String>[];
    final preferred = (draft['preferredLanguage'] ??
            (profileLanguages.isNotEmpty ? profileLanguages.first : '') ??
            '')
        .toString();
    _preferred = preferred.isNotEmpty ? preferred : '';
  }

  static int _bandForYears(int years) {
    if (years <= 0) return 0;
    if (years <= 2) return 1;
    if (years <= 5) return 2;
    return 3;
  }

  bool _validateAll() {
    if (_bandIndex < 0) {
      _experienceError = 'Please select your experience level';
    } else {
      _experienceError = null;
    }

    if (_selectedLanguages.isEmpty) {
      _languagesError = 'Please select at least one language';
    } else {
      _languagesError = null;
    }

    if (_selectedLanguages.isNotEmpty && _preferred.isEmpty) {
      _preferredError = 'Please choose your preferred language';
    } else {
      _preferredError = null;
    }

    return _experienceError == null &&
        _languagesError == null &&
        _preferredError == null;
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_experienceError != null) {
      target = _experienceKey;
    } else if (_languagesError != null) {
      target = _languagesKey;
    } else if (_preferredError != null) {
      target = _preferredKey;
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
      if (key.contains('experience') || key.contains('year')) {
        _experienceError = msg;
      } else if (key.contains('preferred')) {
        _preferredError = msg;
      } else if (key.contains('lang')) {
        _languagesError = msg;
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
    final ok = await ref
        .read(onboardingStateProvider.notifier)
        .saveExperienceAndLanguages(
          languageCodes: _selectedLanguages.toList(growable: false),
          experienceYears: _bands[_bandIndex].years,
          preferredLanguageCode: _preferred,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pushNamed(RouteNames.workPreferences);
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
            error ?? 'Could not save your experience. Please retry.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'work-experience',
      onBack: () =>
          Navigator.of(context).pushReplacementNamed(RouteNames.workProfile),
      title: 'Experience & languages',
      subtitle:
          'Households are more confident hiring workers with proven experience.',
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
            key: _experienceKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnSectionLabel('How much experience do you have?'),
                const SizedBox(height: 10),
                ...List<Widget>.generate(_bands.length, (index) {
                  final band = _bands[index];
                  final selected = _bandIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SnSelectionCard(
                      label: band.label,
                      subtitle: band.hint,
                      icon: index == 0
                          ? Icons.flag_outlined
                          : Icons.timeline_rounded,
                      selected: selected,
                      onTap: () {
                        setState(() {
                          _bandIndex = index;
                          _experienceError = null;
                        });
                        ref.read(onboardingStateProvider.notifier).clearFieldError('experienceYears');
                      },
                    ),
                  );
                }),
                if (_experienceError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _experienceError!,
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
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _languagesKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnSectionLabel('Languages you speak'),
                const SizedBox(height: 4),
                const Text(
                  'Select all languages you can comfortably work in.',
                  style: TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _languages.map((language) {
                    final selected = _selectedLanguages.contains(language.code);
                    return SnChip(
                      label: language.name,
                      selected: selected,
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _selectedLanguages.remove(language.code);
                            if (_preferred == language.code) _preferred = '';
                          } else {
                            _selectedLanguages.add(language.code);
                            if (_preferred.isEmpty) _preferred = language.code;
                            _languagesError = null;
                          }
                        });
                        ref.read(onboardingStateProvider.notifier).clearFieldError('languages');
                      },
                    );
                  }).toList(),
                ),
                if (_languagesError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _languagesError!,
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
          if (_selectedLanguages.isNotEmpty) ...[
            const SizedBox(height: 20),
            KeyedSubtree(
              key: _preferredKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SnSectionLabel('Preferred language'),
                  const SizedBox(height: 4),
                  const Text(
                    'We will use this for job updates and support calls.',
                    style: TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _languages
                        .where((l) => _selectedLanguages.contains(l.code))
                        .map(
                          (language) => SnChip(
                            label: language.name,
                            selected: _preferred == language.code,
                            onTap: () {
                              setState(() {
                                _preferred = language.code;
                                _preferredError = null;
                              });
                              ref.read(onboardingStateProvider.notifier).clearFieldError('preferredLanguage');
                            },
                          ),
                        )
                        .toList(),
                  ),
                  if (_preferredError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _preferredError!,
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
        ],
      ),
    );
  }
}
