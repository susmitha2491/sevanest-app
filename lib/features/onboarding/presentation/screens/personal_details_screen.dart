import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/age_validation_utils.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 4: "Tell us about yourself".
/// Ported from `SevaNest-Worker-App/src/screens/PersonalDetailsScreen.tsx`.
class PersonalDetailsScreen extends ConsumerStatefulWidget {
  const PersonalDetailsScreen({super.key});

  @override
  ConsumerState<PersonalDetailsScreen> createState() =>
      _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends ConsumerState<PersonalDetailsScreen> {
  static const _genders = <String>[
    'Female',
    'Male',
    'Other',
    'Prefer not to say',
  ];

  final _nameController = TextEditingController();
  DateTime? _dateOfBirth;
  String _gender = '';
  bool _saving = false;

  final _nameKey = GlobalKey();
  final _dobKey = GlobalKey();
  final _genderKey = GlobalKey();

  String? _nameError;
  String? _dobError;
  String? _genderError;

  @override
  void initState() {
    super.initState();
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;
    final draftName = (draft['name'] ?? '').toString().trim();
    final profileName = (state.profile?.name ?? '').trim();
    if (draftName.isNotEmpty && draftName.toLowerCase() != 'worker') {
      _nameController.text = draftName;
    } else if (profileName.isNotEmpty &&
        profileName.toLowerCase() != 'worker') {
      _nameController.text = profileName;
    }

    // Restore Date of Birth from server profile or local draft
    final profileDob = (state.profile?.dateOfBirth ?? '').trim();
    final draftDob = (draft['dateOfBirth'] ?? '').toString().trim();
    final effectiveDob = profileDob.isNotEmpty ? profileDob : draftDob;
    if (effectiveDob.isNotEmpty) {
      _dateOfBirth = DateTime.tryParse(effectiveDob);
    }

    // Restore Gender from server profile or local draft
    final profileGender = (state.profile?.gender ?? '').trim();
    final draftGender = (draft['gender'] ?? '').toString().trim();
    final effectiveGender = profileGender.isNotEmpty
        ? profileGender
        : draftGender;
    _gender = OnboardingNotifier.mapGenderFromBackend(effectiveGender);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? get _mobile {
    final auth = ref.read(authStateProvider);
    final mobile = auth.session?.mobile ??
        auth.pendingMobile ??
        ref.read(onboardingStateProvider).draftData['phone']?.toString() ??
        ref.read(onboardingStateProvider).profile?.mobile;
    final digits = (mobile ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      final last10 = digits.substring(digits.length - 10);
      return '+91 ${last10.substring(0, 5)} ${last10.substring(5)}';
    }
    return mobile;
  }

  bool _validateAll() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _nameError = 'Please enter your full name';
    } else if (RegExp(r'\d').hasMatch(name)) {
      _nameError = 'Full name cannot contain numbers';
    } else if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(name)) {
      _nameError = 'Name can only contain letters, spaces, and punctuation';
    } else if (name.length < 2) {
      _nameError = 'Name must be at least 2 characters';
    } else {
      _nameError = null;
    }

    _dobError = AgeValidationUtils.validateDateOfBirth(_dateOfBirth);

    if (_gender.isEmpty) {
      _genderError = 'Please select your gender';
    } else {
      _genderError = null;
    }

    return _nameError == null && _dobError == null && _genderError == null;
  }

  void _scrollToFirstError() {
    GlobalKey? target;
    if (_nameError != null) {
      target = _nameKey;
    } else if (_dobError != null) {
      target = _dobKey;
    } else if (_genderError != null) {
      target = _genderKey;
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
      if (key.contains('name')) {
        _nameError = msg;
      } else if (key.contains('dob') ||
          key.contains('birth') ||
          key.contains('dateofbirth')) {
        _dobError = msg;
      } else if (key.contains('gender')) {
        _genderError = msg;
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final maxDob = AgeValidationUtils.getMaximumSelectableDob(now);
    final minDob = AgeValidationUtils.getMinimumSelectableDob(now, 80);

    // Ensure initial date is synchronized within [minDob, maxDob]
    DateTime initial;
    if (_dateOfBirth != null) {
      if (_dateOfBirth!.isAfter(maxDob)) {
        initial = maxDob;
      } else if (_dateOfBirth!.isBefore(minDob)) {
        initial = minDob;
      } else {
        initial = _dateOfBirth!;
      }
    } else {
      final defaultAgeDate = DateTime(now.year - 22, now.month, now.day);
      if (defaultAgeDate.isAfter(maxDob)) {
        initial = maxDob;
      } else if (defaultAgeDate.isBefore(minDob)) {
        initial = minDob;
      } else {
        initial = defaultAgeDate;
      }
    }

    DateTime temp = initial;
    String? sheetError;

    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final sheetHeight = (MediaQuery.sizeOf(ctx).height * 0.65).clamp(
          260.0,
          380.0,
        );
        return SafeArea(
          top: false,
          child: StatefulBuilder(
            builder: (sheetContext, setSheetState) {
              return SizedBox(
                height: sheetHeight,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Select your date of birth',
                              style: TextStyle(
                                fontFamily: AppTheme.sans,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const Key('dobPickerDoneButton'),
                            onPressed: () {
                              final validationError =
                                  AgeValidationUtils.validateDateOfBirth(
                                temp,
                                referenceDate: now,
                              );
                              if (validationError != null) {
                                setSheetState(() {
                                  sheetError = validationError;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(validationError),
                                    backgroundColor: AppColors.danger,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                                return;
                              }
                              Navigator.pop(ctx, temp);
                            },
                            child: const Text(
                              'Done',
                              style: TextStyle(
                                fontFamily: AppTheme.sans,
                                fontWeight: FontWeight.w700,
                                color: AppColors.tealInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sheetError != null)
                      Container(
                        key: const Key('dobPickerSheetError'),
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sheetError!,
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
                    Expanded(
                      child: CupertinoDatePicker(
                        key: const Key('dobCupertinoDatePicker'),
                        mode: CupertinoDatePickerMode.date,
                        initialDateTime: initial,
                        minimumDate: minDob,
                        maximumDate: maxDob,
                        minimumYear: minDob.year,
                        maximumYear: maxDob.year,
                        onDateTimeChanged: (value) {
                          temp = value;
                          final err = AgeValidationUtils.validateDateOfBirth(
                            value,
                            referenceDate: now,
                          );
                          if (sheetError != err) {
                            setSheetState(() {
                              sheetError = err;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
    if (picked != null) {
      final dobErr = AgeValidationUtils.validateDateOfBirth(picked, referenceDate: now);
      setState(() {
        _dateOfBirth = picked;
        _dobError = dobErr;
      });
      if (dobErr == null) {
        ref.read(onboardingStateProvider.notifier).clearFieldError('dateOfBirth');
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
    final dob =
        '${_dateOfBirth!.year.toString().padLeft(4, '0')}-${_dateOfBirth!.month.toString().padLeft(2, '0')}-${_dateOfBirth!.day.toString().padLeft(2, '0')}';
    final ok = await ref
        .read(onboardingStateProvider.notifier)
        .savePersonalDetails(
          fullName: _nameController.text.trim(),
          dateOfBirth: dob,
          gender: _gender,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pushNamed(RouteNames.address);
    } else {
      final obState = ref.read(onboardingStateProvider);
      if (obState.fieldErrors.isNotEmpty) {
        setState(() {
          _mapBackendFieldErrors(obState.fieldErrors);
        });
        _scrollToFirstError();
      }
      final error = PhoneNumberUtils.sanitizeErrorMessage(
        obState.errorMessage,
        defaultMessage: 'Could not save your details. Please retry.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'personal-details',
      onBack: () =>
          Navigator.of(context).pushReplacementNamed(RouteNames.profilePhoto),
      title: 'Tell us about yourself',
      subtitle: 'These details create your worker profile.',
      footer: SnPrimaryButton(
        label: 'Continue',
        isLoading: _saving,
        enabled: !_saving,
        onPressed: _continue,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text.rich(
            TextSpan(
              text: '* ',
              style: TextStyle(color: AppColors.danger),
              children: [
                TextSpan(
                  text: 'Required fields',
                  style: TextStyle(
                    color: AppColors.textBody,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          KeyedSubtree(
            key: _nameKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Full name', required: true),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (_nameError != null) {
                      setState(() => _nameError = null);
                      ref
                          .read(onboardingStateProvider.notifier)
                          .clearFieldError('name');
                    } else {
                      setState(() {});
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'Enter your full name',
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: _nameController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear full name',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _nameController.clear();
                              setState(() => _nameError = null);
                            },
                          ),
                    errorText: _nameError,
                    errorMaxLines: 3,
                    errorStyle: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12,
                      height: 1.3,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Mobile number',
            style: TextStyle(
              fontFamily: AppTheme.sans,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _mobile ?? 'Verified during sign in',
                    style: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pushReplacementNamed(RouteNames.login),
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tealInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'This mobile number is verified via OTP and locked for security. Tap Change to register or log in with a different number.',
                  style: TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 12,
                    color: AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          KeyedSubtree(
            key: _dobKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Date of birth', required: true),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickDate,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _dobError != null
                            ? AppColors.danger
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _dateOfBirth == null
                                ? 'Select your date of birth'
                                : '${_dateOfBirth!.day.toString().padLeft(2, '0')}/${_dateOfBirth!.month.toString().padLeft(2, '0')}/${_dateOfBirth!.year}',
                            style: TextStyle(
                              fontFamily: AppTheme.sans,
                              fontSize: 15,
                              fontWeight: _dateOfBirth == null
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                              color: _dateOfBirth == null
                                  ? AppColors.textMuted
                                  : AppColors.navy,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_dobError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _dobError!,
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
          const SizedBox(height: 16),
          KeyedSubtree(
            key: _genderKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SnFieldLabel('Gender', required: true),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stack = ResponsiveLayout.shouldStackColumns(
                      context,
                      availableWidth: constraints.maxWidth,
                      minTwoColumnWidth: 300,
                    );
                    Widget buildCard(String gender) {
                      final selected = _gender == gender;
                      final icon = switch (gender) {
                        'Female' => Icons.female_rounded,
                        'Male' => Icons.male_rounded,
                        'Other' => Icons.brightness_7_rounded,
                        _ => Icons.visibility_off_outlined,
                      };
                      return SnSelectionCard(
                        label: gender,
                        icon: icon,
                        selected: selected,
                        onTap: () {
                          setState(() {
                            _gender = gender;
                            _genderError = null;
                          });
                          ref
                              .read(onboardingStateProvider.notifier)
                              .clearFieldError('gender');
                        },
                      );
                    }

                    if (stack) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < _genders.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            buildCard(_genders[i]),
                          ],
                        ],
                      );
                    }

                    return Column(
                      children: [
                        for (var i = 0; i < _genders.length; i += 2) ...[
                          if (i > 0) const SizedBox(height: 10),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: buildCard(_genders[i])),
                                const SizedBox(width: 10),
                                if (i + 1 < _genders.length)
                                  Expanded(child: buildCard(_genders[i + 1]))
                                else
                                  const Spacer(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                if (_genderError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _genderError!,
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
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.infoTint,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: AppColors.navy,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    size: 17,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your information is safe with us.',
                        style: TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'We use it only to create your profile and enable work opportunities.',
                        style: TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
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
