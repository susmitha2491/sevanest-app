import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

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
      final error = ref.read(onboardingStateProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ??
                'Failed to save address details. Your draft has been preserved. Tap Next to retry.',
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
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.home_outlined,
                        size: 12,
                        color: AppColors.primaryDark,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'STEP 3 OF 6 • ADDRESS & EMERGENCY',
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
                  '50% Done',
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
                value: 3 / 6,
                minHeight: 6,
                backgroundColor: AppColors.primarySurface,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(height: 24),

            // Title & Description
            const Text(
              'Where do you live?',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textHeadline,
                letterSpacing: -0.55,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add your residential address and an emergency contact.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textBody,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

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
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Full name is required';
                      }
                      if (v.trim().toLowerCase() == 'worker') {
                        return 'Please enter your real full name';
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
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Area is required'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          label: 'City',
                          controller: _cityController,
                          hint: 'e.g. Hyderabad',
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'City is required'
                              : null,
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
                    validator: (v) => v == null || v.trim().length != 6
                        ? 'Enter 6-digit PIN code'
                        : null,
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
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Emergency contact name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    label: 'Emergency Mobile Number',
                    controller: _emergencyPhoneController,
                    hint: '10-digit number',
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: (v) => v == null || v.trim().length != 10
                        ? 'Enter valid 10-digit emergency number'
                        : null,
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
                      onPressed: isLoading ? null : _handleSaveAndNext,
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
          decoration: InputDecoration(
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
