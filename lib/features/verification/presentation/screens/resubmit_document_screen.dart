import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class ResubmitDocumentScreen extends ConsumerStatefulWidget {
  const ResubmitDocumentScreen({
    super.key,
    required this.checkType,
    required this.checkTitle,
    this.reviewerRemarks,
    this.rejectionCode,
    this.isTerminal = false,
  });

  final String
  checkType; // 'IDENTITY', 'ADDRESS', 'EMPLOYMENT', 'LICENSE', 'POLICE_VERIFICATION'
  final String checkTitle;
  final String? reviewerRemarks;
  final String? rejectionCode;
  final bool isTerminal;

  @override
  ConsumerState<ResubmitDocumentScreen> createState() =>
      _ResubmitDocumentScreenState();
}

class _ResubmitDocumentScreenState
    extends ConsumerState<ResubmitDocumentScreen> {
  final _picker = ImagePicker();
  XFile? _selectedFile;
  bool _isUploading = false;
  String? _uploadError;

  late final TextEditingController _docNumberController;
  late final TextEditingController _expiresOnController;
  String? _expiresOnError;
  late bool _isTerminalLocal;

  bool get _requiresExpiryDate {
    final ct = widget.checkType.toUpperCase();
    return ct.contains('LICENSE') ||
        ct.contains('SKILL') ||
        ct.contains('POLICE');
  }

  @override
  void initState() {
    super.initState();
    _isTerminalLocal = widget.isTerminal;
    _docNumberController = TextEditingController();
    _expiresOnController = TextEditingController();
  }

  @override
  void dispose() {
    _docNumberController.dispose();
    _expiresOnController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isTerminalLocal) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _selectedFile = picked;
          _uploadError = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not access camera/gallery: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 25)),
    );
    if (picked != null) {
      final yyyy = picked.year.toString().padLeft(4, '0');
      final mm = picked.month.toString().padLeft(2, '0');
      final dd = picked.day.toString().padLeft(2, '0');
      setState(() {
        _expiresOnController.text = '$yyyy-$mm-$dd';
        _expiresOnError = null;
      });
    }
  }

  Future<void> _handleUploadAndSubmit() async {
    if (_isUploading || _isTerminalLocal) return;

    if (_selectedFile == null) {
      setState(() {
        _uploadError = 'Upload the required document.';
      });
      return;
    }

    String? expiresOn;
    final expText = _expiresOnController.text.trim();
    if (expText.isNotEmpty) {
      final dateReg = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      if (!dateReg.hasMatch(expText)) {
        setState(() {
          _expiresOnError = 'Format must be YYYY-MM-DD (e.g. 2028-12-31)';
        });
        return;
      }
      final parsed = DateTime.tryParse(expText);
      if (parsed == null || !parsed.isAfter(DateTime.now())) {
        setState(() {
          _expiresOnError = 'Expiry date must be in the future.';
        });
        return;
      }
      expiresOn = expText;
    } else if (_requiresExpiryDate) {
      setState(() {
        _expiresOnError =
            'Expiry date is required for license and police clearance.';
      });
      return;
    }

    final docNumText = _docNumberController.text.trim();
    final String? documentNumber = docNumText.isNotEmpty ? docNumText : null;

    setState(() {
      _isUploading = true;
      _uploadError = null;
      _expiresOnError = null;
    });

    final repo = ref.read(onboardingRepositoryProvider);
    try {
      final bytes = await _selectedFile!.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        setState(() {
          _isUploading = false;
          _uploadError =
              'File size exceeds 5MB limit. Please select a smaller photo or document.';
        });
        return;
      }

      final ext = _selectedFile!.name.toLowerCase();
      final contentType = ext.endsWith('.pdf')
          ? 'application/pdf'
          : (ext.endsWith('.png') ? 'image/png' : 'image/jpeg');

      final instruction = await repo.requestDocumentUpload(
        checkType: widget.checkType,
        contentType: contentType,
        sizeBytes: bytes.length,
      );

      await repo.uploadDocumentFile(
        uploadUrl: instruction.uploadUrl,
        httpMethod: instruction.httpMethod,
        fileBytes: bytes,
        contentType: instruction.contentType,
      );

      await repo.confirmDocumentUpload(instruction.documentId);
      await repo.submitCheck(
        widget.checkType,
        documentNumber: documentNumber,
        expiresOn: expiresOn,
      );

      await ref.read(onboardingStateProvider.notifier).loadInitialProgress();

      if (!mounted) return;
      setState(() => _isUploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.checkTitle} re-uploaded and sent for review.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final errStr = e.toString();
      final isDisqualified =
          errStr.contains('CHECK_DISQUALIFIED') || errStr.contains('409');
      final isLocked =
          errStr.contains('CHECK_NOT_EDITABLE') ||
          errStr.contains('cannot be changed');

      if (isDisqualified) {
        setState(() {
          _isUploading = false;
          _isTerminalLocal = true;
          _uploadError =
              'This check has been disqualified (409 CHECK_DISQUALIFIED). Resubmission is not permitted.';
        });
        return;
      }

      final userMessage = isLocked
          ? 'This check is currently under review or already approved and cannot be modified.'
          : 'Upload failed: $e. Tap Retry to try again.';
      setState(() {
        _isUploading = false;
        _uploadError = userMessage;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(userMessage),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final remarks =
        widget.reviewerRemarks ??
        'The uploaded image was unclear or edges were cut off. Please ensure all 4 corners are visible with no glare.';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textNavy,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _isTerminalLocal
                    ? 'Disqualified Check'
                    : 'Resubmit ${widget.checkTitle}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeadline,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Terminal Check Notice or Reviewer Remarks Card
              if (_isTerminalLocal)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.error.withAlpha(120)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.block_rounded,
                            color: AppColors.error,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.rejectionCode != null
                                  ? 'Disqualified Check (${widget.rejectionCode})'
                                  : 'Check Permanently Disqualified',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        remarks,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textHeadline,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'This check has been permanently disqualified by compliance operations. Resubmission is not permitted.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight.withAlpha(120),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warning.withAlpha(100)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.warning,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Action Needed: Reviewer Remark',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textHeadline,
                                  ),
                                ),
                                if (widget.rejectionCode != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.warning.withAlpha(40),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      widget.rejectionCode!,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              remarks,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textBody,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),

              if (_isTerminalLocal) ...[
                // Resubmission blocked for terminal checks
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textNavy,
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text('Back to Verification Status'),
                  ),
                ),
              ] else ...[
                // Optional Document Number Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Document / Certificate Number (Optional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textHeadline,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _docNumberController,
                      decoration: InputDecoration(
                        hintText: 'e.g. DL-0420110012345 or certificate ID',
                        helperText:
                            'Only the last 4 characters are kept and masked by server for privacy.',
                        helperMaxLines: 2,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.borderLight,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.borderLight,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Expiry Date Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _requiresExpiryDate
                          ? 'Document Expiry Date (Required)'
                          : 'Document Expiry Date (Optional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _requiresExpiryDate
                            ? AppColors.textNavy
                            : AppColors.textHeadline,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _expiresOnController,
                      readOnly: true,
                      onTap: _pickExpiryDate,
                      decoration: InputDecoration(
                        hintText: 'YYYY-MM-DD (e.g. 2028-12-31)',
                        suffixIcon: IconButton(
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          onPressed: _pickExpiryDate,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _expiresOnError != null
                                ? AppColors.error
                                : AppColors.borderLight,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _expiresOnError != null
                                ? AppColors.error
                                : AppColors.borderLight,
                          ),
                        ),
                      ),
                    ),
                    if (_expiresOnError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _expiresOnError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),

                // Framing Guide & Capture Box
                const Text(
                  'Capture Replacement Document',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Position your original document within the frame. Ensure good lighting and legible text.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                GestureDetector(
                  onTap: () => _pickImage(ImageSource.camera),
                  child: Container(
                    width: double.infinity,
                    height: 220,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _uploadError != null
                            ? AppColors.error
                            : AppColors.borderLight,
                        width: _uploadError != null ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(6),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: _selectedFile != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.file(
                                  File(_selectedFile!.path),
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  bottom: 12,
                                  right: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withAlpha(160),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Photo Selected',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: AppColors.primarySurface,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 28,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Tap to Capture with Camera',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textHeadline,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'JPG or PNG up to 5 MB',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                if (_uploadError != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2.0),
                        child: Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _uploadError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 12),
                Center(
                  child: TextButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: const Text('Or choose from photo gallery'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isUploading ? null : _handleUploadAndSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isUploading
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 12),
                              Text('Uploading & Encrypting...'),
                            ],
                          )
                        : const Text(
                            'Upload & Resubmit',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
