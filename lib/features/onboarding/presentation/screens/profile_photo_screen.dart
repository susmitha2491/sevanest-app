import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/widgets/profile_photo_adjust_screen.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 3: profile photo.
/// Ported from `SevaNest-Worker-App/src/screens/ProfilePhotoScreen.tsx`.
class ProfilePhotoScreen extends ConsumerStatefulWidget {
  const ProfilePhotoScreen({super.key});

  @override
  ConsumerState<ProfilePhotoScreen> createState() => _ProfilePhotoScreenState();
}

class _ProfilePhotoScreenState extends ConsumerState<ProfilePhotoScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  int? _selectedFileSizeBytes;
  bool _isUploading = false;
  String? _error;

  bool get _isImageOversized =>
      _selectedFileSizeBytes != null &&
      !DocumentValidationUtils.isFileSizeValid(_selectedFileSizeBytes);

  @override
  void initState() {
    super.initState();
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

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 88,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        setState(() {
          _selectedImage = null;
          _selectedFileSizeBytes = null;
          _error = 'Selected photo is empty. Please select another photo.';
        });
        return;
      }
      final fileSize = bytes.length;
      final isOversized = !DocumentValidationUtils.isFileSizeValid(fileSize);

      if (isOversized) {
        setState(() {
          _selectedImage = file;
          _selectedFileSizeBytes = fileSize;
          _error = DocumentValidationUtils.photoSizeExceededMessage;
        });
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
      final confirmedSize = confirmedBytes.length;
      final confirmedOversized =
          !DocumentValidationUtils.isFileSizeValid(confirmedSize);

      setState(() {
        _selectedImage = confirmedFile;
        _selectedFileSizeBytes = confirmedSize;
        if (confirmedOversized) {
          _error = DocumentValidationUtils.photoSizeExceededMessage;
        } else {
          _error = null;
        }
      });
      if (confirmedOversized) return;

      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'profilePhotoPath': confirmedFile.path,
        'profilePhotoName': confirmedFile.name,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not access the camera or gallery.');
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

                ListTile(
                  key: const Key('actionTakePhoto'),
                  leading: const Icon(Icons.photo_camera_outlined,
                      color: AppColors.navy),
                  title: const Text('Take photo using camera',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pick(ImageSource.camera);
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
                    _pick(ImageSource.gallery);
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
                          errorBuilder: _fallbackPhotoIcon,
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
      _error = null;
    });
    ref.read(onboardingStateProvider.notifier).setPhotoUrl(null);
    ref.read(onboardingStateProvider.notifier).saveStepDraft({
      'profilePhotoPath': null,
      'profilePhotoConfirmed': false,
      'profilePhotoDocumentId': null,
      'profilePhotoUrl': null,
    });
  }

  Future<void> _continue() async {
    final obState = ref.read(onboardingStateProvider);
    final existingRemoteUrl = obState.photoUrl;
    final hasExistingRemotePhoto =
        existingRemoteUrl != null && existingRemoteUrl.isNotEmpty;

    if (_selectedImage == null) {
      if (hasExistingRemotePhoto) {
        await ref.read(onboardingStateProvider.notifier).saveStepDraft({
          'profilePhotoConfirmed': true,
          'profilePhotoUrl': existingRemoteUrl,
        });
        if (!mounted) return;
        Navigator.of(context).pushNamed(RouteNames.personalDetails);
        return;
      }
      setState(() {
        _error = 'Please upload or capture a clear profile photo to continue.';
      });
      return;
    }

    if (_isImageOversized) {
      setState(() {
        _error = DocumentValidationUtils.photoSizeExceededMessage;
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _error = null;
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final bytes = await _selectedImage!.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Selected photo is empty (0 bytes). Please select another photo.');
      }
      if (bytes.length > 10 * 1024 * 1024) {
        throw Exception('Profile photo must not exceed 10MB.');
      }

      final fileName = _selectedImage!.name.toLowerCase();
      final contentType = fileName.endsWith('.png') ? 'image/png' : 'image/jpeg';

      try {
        await repo.createProfile(name: 'Worker');
      } catch (_) {}

      final instruction = await repo.requestPhotoUpload(
        contentType: contentType,
        sizeBytes: bytes.length,
      );

      if (instruction.uploadUrl.isEmpty) {
        throw Exception('Server did not return a valid photo upload URL.');
      }

      await repo.uploadDocumentFile(
        uploadUrl: instruction.uploadUrl,
        httpMethod: instruction.httpMethod,
        fileBytes: bytes,
        contentType: instruction.contentType,
      );

      if (instruction.documentId.isNotEmpty) {
        await repo.confirmPhotoUpload(instruction.documentId);
      }

      String? persistedPhotoUrl;
      try {
        persistedPhotoUrl = await repo.getPhotoUrl();
      } catch (_) {}

      await ref.read(onboardingStateProvider.notifier).saveStepDraft({
        'profilePhotoConfirmed': true,
        'profilePhotoPath': _selectedImage!.path,
        'profilePhotoDocumentId': instruction.documentId,
        if (persistedPhotoUrl != null && persistedPhotoUrl.isNotEmpty)
          'profilePhotoUrl': persistedPhotoUrl,
      });

      if (!mounted) return;
      Navigator.of(context).pushNamed(RouteNames.personalDetails);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      setState(() => _error = 'Could not save your photo: $msg. Please retry.');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final remotePhotoUrl = obState.photoUrl;
    final hasRemotePhoto =
        remotePhotoUrl != null && remotePhotoUrl.isNotEmpty;
    final hasLocalPhoto = _selectedImage != null;
    final hasPhoto = hasLocalPhoto || hasRemotePhoto;
    return OnboardingShell(
      stepId: 'profile-photo',
      onBack: () async {
        await ref.read(authStateProvider.notifier).exitRegistrationToLogin();
        if (context.mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(RouteNames.login, (r) => false);
        }
      },
      title: 'Add your profile photo',
      subtitle:
          'A clear photo helps households recognise and trust you. You can change it later.',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.sans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ),
          SnPrimaryButton(
            label: 'Continue',
            isLoading: _isUploading,
            enabled: !_isUploading,
            onPressed: _continue,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final avatarSize =
                  (constraints.maxWidth * 0.65).clamp(112.0, 168.0).toDouble();
              return Center(
                child: GestureDetector(
                  key: const Key('profilePhotoAvatarTap'),
                  onTap: _showPhotoActionMenu,
                  child: Container(
                    width: avatarSize,
                    height: avatarSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.infoTint,
                      border: Border.all(
                        color: hasPhoto
                            ? (_isImageOversized
                                ? AppColors.error
                                : AppColors.navy)
                            : AppColors.borderLight,
                        width: hasPhoto ? 3 : 1.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: hasLocalPhoto
                        ? Image.file(
                            File(_selectedImage!.path),
                            fit: BoxFit.cover,
                          )
                        : (hasRemotePhoto
                              ? Image.network(
                                  remotePhotoUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: _fallbackPhotoIcon,
                                )
                              : const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Image(
                                    image: AssetImage(
                                      'assets/profile/worker-photo-raw.png',
                                    ),
                                    fit: BoxFit.contain,
                                    errorBuilder: _fallbackPhotoIcon,
                                  ),
                                )),
                  ),
                ),
              );
            },
          ),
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
          const SizedBox(height: 18),
          Center(
            child: Text(
              hasPhoto && !_isImageOversized
                  ? 'Looking good!'
                  : (hasPhoto
                      ? 'Image exceeds size limit'
                      : 'Add a clear face photo'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Face the camera in good light, without filters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 22),
          ResponsiveFieldPair(
            minTwoColumnWidth: 260,
            verticalSpacing: 10,
            first: OutlinedButton(
              onPressed: _isUploading ? null : () => _pick(ImageSource.camera),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_camera_outlined, size: 19),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text('Take Photo', textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
            second: OutlinedButton(
              onPressed: _isUploading ? null : () => _pick(ImageSource.gallery),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_library_outlined, size: 19),
                  SizedBox(width: 8),
                  Flexible(child: Text('Gallery', textAlign: TextAlign.center)),
                ],
              ),
            ),
          ),
          if (hasPhoto) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _removePhoto,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Remove photo'),
            ),
          ],
          const SizedBox(height: 22),
          const SnSectionLabel('Photo guidelines'),
          const SizedBox(height: 10),
          const _Guideline(
            icon: Icons.wb_sunny_outlined,
            text: 'Use bright, even lighting',
          ),
          const _Guideline(
            icon: Icons.face_retouching_natural_outlined,
            text: 'Keep your face fully visible',
          ),
          const _Guideline(
            icon: Icons.face_retouching_off_rounded,
            text: 'Avoid sunglasses, filters and group photos',
          ),
        ],
      ),
    );
  }

  static Widget _fallbackPhotoIcon(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return const Icon(
      Icons.person_rounded,
      size: 64,
      color: AppColors.navy,
    );
  }
}

class _Guideline extends StatelessWidget {
  const _Guideline({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.infoTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.navy),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
