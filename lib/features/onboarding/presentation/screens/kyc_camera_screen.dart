import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';

/// Worker onboarding KYC camera capture screen.
/// Ported from `SevaNest-Worker-App/src/screens/KycVerificationScreen.tsx`
/// (SCREEN 2 - document capture).
class KycCameraScreen extends StatefulWidget {
  const KycCameraScreen({super.key, this.sideLabel = 'front'});

  final String sideLabel;

  @override
  State<KycCameraScreen> createState() => _KycCameraScreenState();
}

class _KycCameraScreenState extends State<KycCameraScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;
  String? _error;

  Future<void> _capture(ImageSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 90,
      );
      if (!mounted) return;
      if (file == null) {
        setState(() => _busy = false);
        return;
      }
      Navigator.of(context).pop(file.path);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not open the camera. Try the gallery instead.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sideLabel =
        widget.sideLabel.isEmpty ? 'document' : widget.sideLabel.toLowerCase();
    return Scaffold(
      backgroundColor: const Color(0xFF0B1524),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back to document upload',
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withAlpha(20),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const Expanded(
                    child: Text(
                      'Capture Document',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Place the $sideLabel within the frame',
              style: TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 12.5,
                color: Colors.white.withAlpha(190),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: AspectRatio(
                aspectRatio: 1.58,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.teal,
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      for (final alignment in const [
                        Alignment.topLeft,
                        Alignment.topRight,
                        Alignment.bottomLeft,
                        Alignment.bottomRight,
                      ])
                        Align(
                          alignment: alignment,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.teal,
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      Center(
                        child: Icon(
                          Icons.credit_card_rounded,
                          size: 72,
                          color: Colors.white.withAlpha(40),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: const [
                  _CameraTip('Ensure all 4 corners are visible'),
                  _CameraTip('Avoid glare and reflections'),
                  _CameraTip('Use a well-lit area'),
                  _CameraTip('Keep the document flat on a surface'),
                ],
              ),
            ),
            const Spacer(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFCA5A5),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RoundAction(
                    icon: Icons.photo_library_outlined,
                    label: 'Gallery',
                    onTap: _busy ? null : () => _capture(ImageSource.gallery),
                  ),
                  const SizedBox(width: 28),
                  GestureDetector(
                    onTap: _busy ? null : () => _capture(ImageSource.camera),
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withAlpha(120),
                          width: 4,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: _busy
                              ? const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                  ),
                                )
                              : const Icon(
                                  Icons.photo_camera_rounded,
                                  color: Color(0xFF0B1524),
                                  size: 26,
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 28),
                  _RoundAction(
                    icon: Icons.close_rounded,
                    label: 'Cancel',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraTip extends StatelessWidget {
  const _CameraTip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: AppColors.teal,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 12.5,
                color: Colors.white.withAlpha(205),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(40),
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(22),
              ),
              child: Icon(icon, size: 21, color: Colors.white),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.sans,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Colors.white.withAlpha(200),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
