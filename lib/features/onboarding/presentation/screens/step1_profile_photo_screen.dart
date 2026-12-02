import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/widgets/profile_photo_adjust_screen.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

/// Screen 04: Profile Photo Step Screen
/// Matches Figma Screen 04 (ProfilePhotoScreen.tsx)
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
  int? _selectedFileSizeBytes;
  bool _isUploading = false;
  String? _photoError;

  bool get _isImageOversized =>
      _selectedFileSizeBytes != null &&
      !DocumentValidationUtils.isFileSizeValid(_selectedFileSizeBytes);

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
        final length = file.lengthSync();
        if (DocumentValidationUtils.isFileSizeValid(length)) {
          _selectedImage = XFile(photoPath);
          _selectedFileSizeBytes = length;
        }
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

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        setState(() {
          _selectedImage = null;
          _selectedFileSizeBytes = null;
          _photoError = 'Selected photo is empty. Please choose another photo.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected photo is empty. Please choose another photo.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      final fileSize = bytes.length;
      final isOversized = !DocumentValidationUtils.isFileSizeValid(fileSize);

      if (isOversized) {
        setState(() {
          _selectedImage = file;
          _selectedFileSizeBytes = fileSize;
          _photoError = DocumentValidationUtils.photoSizeExceededMessage;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(DocumentValidationUtils.photoSizeExceededMessage),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      XFile confirmedFile = file;
      if (source == ImageSource.gallery) {
        if (!mounted) return;
        final adjusted =
            await ProfilePhotoAdjustScreen.show(context, file);
        if (adjusted == null) {
          // User cancelled photo adjustment
          return;
        }
        confirmedFile = adjusted;
      }

      final confirmedBytes = await confirmedFile.readAsBytes();
      if (!mounted) return;
      final confirmedSize = confirmedBytes.length;
      final confirmedOversized =
          !DocumentValidationUtils.isFileSizeValid(confirmedSize);

      setState(() {
        _selectedImage = confirmedFile;
        _selectedFileSizeBytes = confirmedSize;
        if (confirmedOversized) {
          _photoError = DocumentValidationUtils.photoSizeExceededMessage;
        } else {
          _photoError = null;
        }
      });

      if (confirmedOversized) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(DocumentValidationUtils.photoSizeExceededMessage),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'profilePhotoPath': confirmedFile.path,
        'profilePhotoName': confirmedFile.name,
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

  Future<void> _showPhotoActionMenu() async {
    final obState = ref.read(onboardingStateProvider);
    final hasRemotePhoto =
        obState.photoUrl != null && obState.photoUrl!.isNotEmpty;
    final hasLocalPhoto = _selectedImage != null;
    final hasPhoto = hasLocalPhoto || hasRemotePhoto;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.lineWarm,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Profile Photo Options',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 16),
                if (hasPhoto) ...[
                  ListTile(
                    key: const Key('actionPreviewPhoto'),
                    leading: const Icon(Icons.visibility_outlined,
                        color: AppColors.navy),
                    title: const Text('Preview photo',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _showPhotoPreview();
                    },
                  ),
                ],
                if (_selectedImage != null) ...[
                  ListTile(
                    key: const Key('actionAdjustPhoto'),
                    leading: const Icon(Icons.crop_rotate_rounded,
                        color: AppColors.navy),
                    title: const Text('Adjust & frame photo',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      final adjusted = await ProfilePhotoAdjustScreen.show(
                        context,
                        _selectedImage!,
                      );
                      if (adjusted != null && mounted) {
                        final bytes = await adjusted.readAsBytes();
                        setState(() {
                          _selectedImage = adjusted;
                          _selectedFileSizeBytes = bytes.length;
                        });
                        ref.read(onboardingStateProvider.notifier).saveStepDraft({
                          'profilePhotoPath': adjusted.path,
                          'profilePhotoName': adjusted.name,
                        });
                      }
                    },
                  ),
                ],
                ListTile(
                  key: const Key('actionTakePhoto'),
                  leading: const Icon(Icons.photo_camera_outlined,
                      color: AppColors.navy),
                  title: const Text('Take photo using camera',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  key: const Key('actionChooseGallery'),
                  leading: const Icon(Icons.photo_library_outlined,
                      color: AppColors.navy),
                  title: const Text('Choose photo from gallery',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (hasPhoto) ...[
                  const Divider(height: 8),
                  ListTile(
                    key: const Key('actionRemovePhoto'),
                    leading: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger),
                    title: const Text(
                      'Remove photo',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _removePhoto();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPhotoPreview() {
    final obState = ref.read(onboardingStateProvider);
    final remoteUrl = obState.photoUrl;
    final localPath = _selectedImage?.path;
    if (localPath == null && (remoteUrl == null || remoteUrl.isEmpty)) return;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  key: const Key('closePhotoPreviewButton'),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 28),
                  tooltip: 'Close Preview',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 400),
                  color: Colors.black,
                  child: localPath != null
                      ? Image.file(
                          File(localPath),
                          fit: BoxFit.contain,
                        )
                      : Image.network(
                          remoteUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stackTrace) => const Center(
                            child: Icon(
                              Icons.person_rounded,
                              size: 64,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _removePhoto() {
    setState(() {
      _selectedImage = null;
      _selectedFileSizeBytes = null;
      _photoError = null;
    });
    ref.read(onboardingStateProvider.notifier).setPhotoUrl(null);
    ref.read(onboardingStateProvider.notifier).saveStepDraft({
      'profilePhotoPath': null,
      'profilePhotoConfirmed': false,
      'profilePhotoDocumentId': null,
      'profilePhotoUrl': null,
    });
  }

  Future<void> _handleContinue() async {
    if (_selectedImage == null) {
      setState(() {
        _photoError = 'Please upload or select a clear profile photo to continue.';
      });
      return;
    }

    if (_isImageOversized) {
      setState(() {
        _photoError = DocumentValidationUtils.photoSizeExceededMessage;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(DocumentValidationUtils.photoSizeExceededMessage),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _photoError = null;
    });

    try {
      final bytes = await _selectedImage!.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        setState(() => _photoError = 'Selected photo is empty. Please choose another photo.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected photo is empty. Please choose another photo.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      if (!DocumentValidationUtils.isFileSizeValid(bytes.length)) {
        setState(() => _photoError = DocumentValidationUtils.photoSizeExceededMessage);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(DocumentValidationUtils.photoSizeExceededMessage),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      final fileName = _selectedImage!.name.toLowerCase();
      final contentType = fileName.endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';

      final repo = ref.read(onboardingRepositoryProvider);

      try {
        await repo.createProfile(name: 'Worker');
      } catch (_) {}

      final uploadInstruction = await repo.requestPhotoUpload(
        contentType: contentType,
        sizeBytes: bytes.length,
      );
      if (uploadInstruction.uploadUrl.isEmpty) {
        throw Exception('Server did not return a valid photo upload URL.');
      }
      await repo.uploadDocumentFile(
        uploadUrl: uploadInstruction.uploadUrl,
        httpMethod: uploadInstruction.httpMethod,
        fileBytes: bytes,
        contentType: uploadInstruction.contentType,
      );
      if (uploadInstruction.documentId.isNotEmpty) {
        await repo.confirmPhotoUpload(uploadInstruction.documentId);
      }

      String? persistedPhotoUrl;
      try {
        persistedPhotoUrl = await repo.getPhotoUrl();
      } catch (_) {}

      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'profilePhotoConfirmed': true,
        'profilePhotoPath': _selectedImage!.path,
        if (persistedPhotoUrl != null && persistedPhotoUrl.isNotEmpty)
          'profilePhotoUrl': persistedPhotoUrl,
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
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.horizontalPadding(context),
        vertical: 12.0,
      ),
      child: ResponsiveContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Step Header & Progress Indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.infoTint,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 3,
                        backgroundColor: AppColors.teal,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'STEP 1 OF 6',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.tealInk,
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
                  'Profile photo',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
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
              value: 1 / 6,
              minHeight: 6,
              backgroundColor: AppColors.surfaceSoft,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.teal),
            ),
          ),
          const SizedBox(height: 20),

          // Title & Description
          const Text(
            'Add your profile photo',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: const Text(
              'Optional — you can add this later',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Help households recognize you when you arrive.',
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textBody,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),

          // 184px Avatar Container
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  key: const Key('profilePhotoAvatarTap'),
                  onTap: _showPhotoActionMenu,
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.infoTint,
                      border: Border.all(
                        color: _selectedImage != null
                            ? (_isImageOversized
                                ? AppColors.error
                                : Colors.white)
                            : AppColors.lineWarm,
                        width: 3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: _selectedImage != null
                          ? Image.file(
                              File(_selectedImage!.path),
                              fit: BoxFit.cover,
                              width: 180,
                              height: 180,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  size: 84,
                                  color: AppColors.lineStrong,
                                ),
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.person_outline_rounded,
                                size: 84,
                                color: AppColors.lineStrong,
                              ),
                            ),
                    ),
                  ),
                ),
                // Camera FAB on bottom right
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: InkWell(
                    onTap: () => _pickImage(ImageSource.camera),
                    borderRadius: BorderRadius.circular(9999),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _selectedImage != null
                            ? Colors.white
                            : AppColors.navy,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedImage != null
                              ? AppColors.lineWarm
                              : Colors.white,
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 20,
                        color: _selectedImage != null
                            ? AppColors.navy
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Display selected image file size
          if (_selectedFileSizeBytes != null) ...[
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _isImageOversized
                      ? AppColors.errorLight
                      : AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: _isImageOversized
                        ? AppColors.error.withAlpha(80)
                        : AppColors.lineWarm,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isImageOversized
                          ? Icons.error_outline_rounded
                          : Icons.insert_drive_file_outlined,
                      size: 14,
                      color: _isImageOversized
                          ? AppColors.error
                          : AppColors.textNavy,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Selected image size: ${DocumentValidationUtils.formatBytesToMb(_selectedFileSizeBytes!)}',
                      key: const Key('selectedPhotoSizeText'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isImageOversized
                            ? AppColors.error
                            : AppColors.textNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Two Balanced Photo Action Buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(_selectedImage != null ? 'Retake Photo' : 'Take Photo'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.lineWarm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _pickImage(ImageSource.camera),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('From Gallery'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.lineWarm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ),
            ],
          ),

          // Adjust & Remove action pills if photo selected
          if (_selectedImage != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  key: const Key('adjustPhotoActionButton'),
                  icon: const Icon(
                    Icons.crop_rotate_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: const Text(
                    'Adjust framing',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  onPressed: () async {
                    final adjusted = await ProfilePhotoAdjustScreen.show(
                      context,
                      _selectedImage!,
                    );
                    if (adjusted != null && mounted) {
                      final bytes = await adjusted.readAsBytes();
                      setState(() {
                        _selectedImage = adjusted;
                        _selectedFileSizeBytes = bytes.length;
                      });
                      ref.read(onboardingStateProvider.notifier).saveStepDraft({
                        'profilePhotoPath': adjusted.path,
                        'profilePhotoName': adjusted.name,
                      });
                    }
                  },
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  key: const Key('removePhotoButton'),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: AppColors.danger,
                  ),
                  label: const Text(
                    'Remove photo',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.danger,
                    ),
                  ),
                  onPressed: _removePhoto,
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),

          // Photo Confirmation or Guidelines Card
          if (_selectedImage != null && !_isImageOversized)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.success.withAlpha(40)),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.successStrong,
                    child: Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Photo looks good!',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.successStrong,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Your photo will be visible to households so they can recognize you.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textBody,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else if (_selectedImage == null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.lineWarm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, size: 18, color: AppColors.navy),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Photo guidelines',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildGuidelineItem('Face clearly visible in frame'),
                  const SizedBox(height: 4),
                  _buildGuidelineItem('Use natural or well-lit lighting'),
                  const SizedBox(height: 4),
                  _buildGuidelineItem('Avoid sunglasses, masks, or heavy filters'),
                ],
              ),
            ),
          const SizedBox(height: 24),

          if (_photoError != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.error.withAlpha(60)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 18,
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

          // Primary Next Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isUploading ? null : _handleContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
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
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),

          // Skip for now Action
          Center(
            child: TextButton(
              onPressed: () => widget.onNext(),
              child: const Text(
                'Skip for now',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
        ),
      ),
    );
  }

  Widget _buildGuidelineItem(String text) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.infoTint,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(
              Icons.check_rounded,
              size: 11,
              color: AppColors.navy,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textBody,
            ),
          ),
        ),
      ],
    );
  }
}
