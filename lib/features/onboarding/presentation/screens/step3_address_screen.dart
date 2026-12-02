import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

class OnboardingStep3AddressScreen extends ConsumerStatefulWidget {
  const OnboardingStep3AddressScreen({
    super.key,
    required this.onNext,
    this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  ConsumerState<OnboardingStep3AddressScreen> createState() =>
      _OnboardingStep3AddressScreenState();
}

class _OnboardingStep3AddressScreenState
    extends ConsumerState<OnboardingStep3AddressScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _lineController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();

  String? _fullNameError;
  String? _emergencyNameError;
  String? _emergencyPhoneError;

  @override
  void initState() {
    super.initState();
    // Prefill from draft or profile if available
    final obState = ref.read(onboardingStateProvider);
    final draft = obState.draftData;

    final draftName = (draft['name'] ?? '').toString().trim();
    final profileName = (obState.profile?.name ?? '').trim();

    if (draftName.isNotEmpty && draftName.toLowerCase() != 'worker') {
      _fullNameController.text = draftName;
    } else if (profileName.isNotEmpty &&
        profileName.toLowerCase() != 'worker') {
      _fullNameController.text = profileName;
    }

    if (draft['address'] != null) {
      final addr = draft['address'] as Map<String, dynamic>;
      _lineController.text = (addr['line'] ?? '').toString();
      _areaController.text = (addr['area'] ?? '').toString();
      _cityController.text = (addr['city'] ?? '').toString();
      _pincodeController.text = (addr['pincode'] ?? '').toString();
    }
    if (draft['emergencyContact'] != null) {
      final ec = draft['emergencyContact'] as Map<String, dynamic>;
      _emergencyNameController.text = (ec['name'] ?? '').toString();
      _emergencyPhoneController.text = (ec['mobile'] ?? '').toString();
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _lineController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveAndNext() async {
    setState(() {
      _fullNameError = null;
      _emergencyNameError = null;
      _emergencyPhoneError = null;
    });

    // BUG-006: Compare emergency contact number with registered number
    final registeredMobile = ref.read(authStateProvider).session?.mobile ??
        ref.read(authStateProvider).pendingMobile ??
        ref.read(onboardingStateProvider).profile?.mobile;
    final emergencyPhone = _emergencyPhoneController.text.trim();
    if (PhoneNumberUtils.areSame(emergencyPhone, registeredMobile)) {
      setState(() => _emergencyPhoneError =
          'Emergency contact number cannot be the same as your registered mobile number.');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(onboardingStateProvider.notifier)
        .saveAddressAndEmergencyContact(
          fullName: _fullNameController.text.trim(),
          line: _lineController.text.trim(),
          area: _areaController.text.trim(),
          city: _cityController.text.trim(),
          pincode: _pincodeController.text.trim(),
          emergencyName: _emergencyNameController.text.trim(),
          emergencyPhone: _emergencyPhoneController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      widget.onNext();
    } else {
      final obState = ref.read(onboardingStateProvider);
      if (obState.fieldErrors.isNotEmpty) {
        setState(() {
          for (final entry in obState.fieldErrors.entries) {
            final key = entry.key.toLowerCase();
            final msg = entry.value;
            if (key == 'name' || key.contains('fullname') || key == 'legalname') {
              _fullNameError = msg;
            } else if (key.contains('emergency') && key.contains('name')) {
              _emergencyNameError = msg;
            } else if (key.contains('emergency') &&
                (key.contains('phone') || key.contains('mobile'))) {
              _emergencyPhoneError = msg;
            }
          }
        });
      }

      final error = PhoneNumberUtils.sanitizeErrorMessage(
        obState.errorMessage,
        defaultMessage:
            'Failed to save address details. Your draft has been preserved. Tap Next to retry.',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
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
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.horizontalPadding(context),
        vertical: 12.0,
      ),
      child: ResponsiveContentContainer(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Progress Header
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
                        color: AppColors.borderSubtle,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textNavy,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'STEP 3 OF 6',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textNavy,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    '50% completed',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Title and Subtitle
              const Text(
                'Personal & Address Details',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeadline,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Please enter your full legal name, current address, and emergency contact.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),

              // Personal Details Card
              Container(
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
                    const Text(
                      'Personal Details',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      label: 'Full Legal Name',
                      controller: _fullNameController,
                      hint: 'e.g. Ramesh Kumar',
                      errorText: _fullNameError,
                      onChanged: (_) {
                        if (_fullNameError != null) {
                          setState(() => _fullNameError = null);
                        }
                      },
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Full name is required';
                        }
                        final trimmed = v.trim();
                        if (RegExp(r'\d').hasMatch(trimmed)) {
                          return 'Full name cannot contain numbers';
                        }
                        if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(trimmed)) {
                          return 'Name can only contain letters, spaces, and punctuation';
                        }
                        if (trimmed.toLowerCase() == 'worker') {
                          return 'Please enter your real full name';
                        }
                        if (trimmed.length < 2) {
                          return 'Full name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Address Card
              Container(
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
                    const Text(
                      'Your Address',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      label: 'Street / House / Building',
                      controller: _lineController,
                      hint: 'e.g. 4-5-6, Gandhi Nagar',
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Address line is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Area / Locality',
                            controller: _areaController,
                            hint: 'e.g. Kukatpally',
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Area is required';
                              }
                              if (!RegExp(r'[a-zA-Z]').hasMatch(v.trim())) {
                                return 'Area must contain letters';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            label: 'City',
                            controller: _cityController,
                            hint: 'e.g. Hyderabad',
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'City is required';
                              }
                              if (v.trim().length < 2) {
                                return 'City must be at least 2 characters';
                              }
                              if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(v.trim())) {
                                return 'City must contain only letters';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      label: 'PIN Code',
                      controller: _pincodeController,
                      hint: 'e.g. 500072',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Enter 6-digit PIN code';
                        }
                        if (!RegExp(r'^[1-9]\d{5}$').hasMatch(v.trim())) {
                          return 'PIN code must be 6 digits starting with 1-9';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Emergency Contact Card
              Container(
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
                    const Text(
                      'Emergency Contact',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      label: 'Contact Person Name',
                      controller: _emergencyNameController,
                      hint: 'Family member, spouse, or friend',
                      errorText: _emergencyNameError,
                      onChanged: (_) {
                        if (_emergencyNameError != null) {
                          setState(() => _emergencyNameError = null);
                        }
                      },
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Emergency contact name is required';
                        }
                        final trimmed = v.trim();
                        if (RegExp(r'\d').hasMatch(trimmed)) {
                          return 'Emergency contact name cannot contain numbers';
                        }
                        if (!RegExp(r"^[a-zA-Z\s\.\'\-]+$").hasMatch(trimmed)) {
                          return 'Name can only contain letters, spaces, and punctuation';
                        }
                        if (trimmed.length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      label: 'Emergency Mobile Number',
                      controller: _emergencyPhoneController,
                      hint: '10-digit number',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      errorText: _emergencyPhoneError,
                      onChanged: (_) {
                        if (_emergencyPhoneError != null) {
                          setState(() => _emergencyPhoneError = null);
                        }
                      },
                      validator: (v) {
                        if (v == null || v.trim().isEmpty || v.trim().length != 10) {
                          return 'Enter valid 10-digit emergency number';
                        }
                        final digits = v.replaceAll(RegExp(r'\D'), '');
                        if (v.trim() != digits || digits.length != 10) {
                          return 'Enter valid 10-digit emergency number';
                        }
                        if (!PhoneNumberUtils.isValidIndianMobile(digits)) {
                          return 'Mobile number must start with 6, 7, 8, or 9';
                        }
                        final registeredMobile = ref.read(authStateProvider).session?.mobile ??
                            ref.read(authStateProvider).pendingMobile ??
                            ref.read(onboardingStateProvider).profile?.mobile;
                        if (PhoneNumberUtils.areSame(digits, registeredMobile)) {
                          return 'Emergency contact number cannot be the same as your registered mobile number.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),

              // Navigation Buttons (Back & Next)
              Row(
                children: [
                  if (widget.onBack != null) ...[
                    Expanded(
                      flex: 1,
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: widget.onBack,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: AppColors.borderLight,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.arrow_back_rounded, size: 16),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Back',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textNavy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _handleSaveAndNext,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppColors.primary.withAlpha(128),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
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
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? errorText,
    void Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textHeadline,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          decoration: InputDecoration(
            errorMaxLines: 3,
            errorStyle: const TextStyle(
              fontSize: 12,
              height: 1.3,
              color: AppColors.danger,
            ),
            errorText: errorText,
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppColors.textPlaceholder,
              fontSize: 13,
            ),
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
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }
}
