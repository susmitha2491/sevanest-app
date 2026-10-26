import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class OnboardingStep1ProfilePhotoScreen extends ConsumerStatefulWidget {
  const OnboardingStep1ProfilePhotoScreen({super.key, required this.onNext});

  final VoidCallback onNext;

  @override
  ConsumerState<OnboardingStep1ProfilePhotoScreen> createState() =>
      _OnboardingStep1ProfilePhotoScreenState();
}

class _OnboardingStep1ProfilePhotoScreenState
    extends ConsumerState<OnboardingStep1ProfilePhotoScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  bool _isUploading = false;
  String? _uploadStatusText;
  String? _photoError;

  @override
  void initState() {
    super.initState();
    _restoreSelectedImage();
  }

  void _restoreSelectedImage() {
    final state = ref.read(onboardingStateProvider);
    final draft = state.draftData;
    final photoPath = (draft['profilePhotoPath'] as String?) ?? state.photoPath;
    if (photoPath != null && photoPath.isNotEmpty) {
      final file = File(photoPath);
      if (file.existsSync()) {
        _selectedImage = XFile(photoPath);
        _uploadStatusText =
            (draft['profilePhotoName'] as String?) ?? 'Photo attached';
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) return;

      setState(() {
        _selectedImage = file;
        _uploadStatusText = 'Selected: ${file.name}';
        _photoError = null;
      });

      // Save to draft and update photoPath in state
      ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'profilePhotoPath': file.path,
        'profilePhotoName': file.name,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not access image: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose Profile Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeadline,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Take photo with camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleContinue() async {
    if (_selectedImage == null) {
      setState(() {
        _photoError =
            'Please upload or select a clear profile photo to continue.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _photoError = null;
      _uploadStatusText = 'Saving profile photo...';
    });

    try {
      final bytes = await _selectedImage!.readAsBytes();
      final repo = ref.read(onboardingRepositoryProvider);

      // Ensure worker profile exists in backend database
      try {
        await repo.createProfile(name: 'Worker');
      } catch (err) {
        debugPrint('[ONBOARDING] Ensure profile in Step 1 notice: $err');
      }

      // Attempt dedicated photo upload endpoint if online
      try {
        final uploadInstruction = await repo.requestPhotoUpload(
          contentType: 'image/jpeg',
          sizeBytes: bytes.length,
        );
        if (uploadInstruction.uploadUrl.isNotEmpty) {
          await repo.uploadDocumentFile(
            uploadUrl: uploadInstruction.uploadUrl,
            httpMethod: uploadInstruction.httpMethod,
            fileBytes: bytes,
            contentType: uploadInstruction.contentType,
          );
          if (uploadInstruction.documentId.isNotEmpty) {
            await repo.confirmPhotoUpload(uploadInstruction.documentId);
          }
        }
      } catch (photoErr) {
        debugPrint('[ONBOARDING] Photo upload notice: $photoErr');
      }

      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'profilePhotoConfirmed': true,
        'profilePhotoPath': _selectedImage!.path,
      }, nextStep: 2);

      widget.onNext();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving photo: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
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
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 3,
                      backgroundColor: AppColors.primaryDark,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'STEP 1 OF 6',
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
                'Profile photo',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textBody,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: const LinearProgressIndicator(
              value: 1 / 6,
              minHeight: 6,
              backgroundColor: AppColors.primarySurface,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 24),

          // Title & Description
          const Text(
            'Add your profile photo',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textHeadline,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Help people recognize you by adding a clear photo of yourself.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textBody,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 36),

          // Photo Frame
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: _showImageSourceDialog,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBgTint,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: _selectedImage != null
                        ? ClipOval(
                            child: Image.file(
                              File(_selectedImage!.path),
                              width: 160,
                              height: 160,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.person_outline_rounded,
                              size: 88,
                              color: AppColors.textMuted,
                            ),
                          ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: _showImageSourceDialog,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Upload Button Trigger
          Center(
            child: SizedBox(
              width: 260,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: _showImageSourceDialog,
                icon: const Icon(Icons.file_upload_outlined, size: 18),
                label: Text(
                  _selectedImage == null ? 'Upload photo' : 'Change photo',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  backgroundColor: AppColors.primarySurface,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'PNG, JPG or JPEG up to 10MB',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          if (_uploadStatusText != null) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                _uploadStatusText!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
          if (_photoError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.error.withAlpha(80)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _photoError!,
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
          const SizedBox(height: 28),

          // Photo Guidelines Checklist Card (Figma Prototype)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(5),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Photo Guidelines',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeadline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildGuidelineItem(
                  'Clear, frontal face view looking directly at camera',
                ),
                const SizedBox(height: 8),
                _buildGuidelineItem(
                  'Well-lit environment with minimal shadows',
                ),
                const SizedBox(height: 8),
                _buildGuidelineItem(
                  'Plain, light-colored background preferred',
                ),
                const SizedBox(height: 8),
                _buildGuidelineItem('No sunglasses, caps, masks, or filters'),
              ],
            ),
          ),
          const SizedBox(height: 36),

          // Next Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isUploading ? null : _handleContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isUploading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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
                            letterSpacing: -0.2,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidelineItem(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 16,
          color: AppColors.success,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textBody,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
