import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/widgets/document_preview_helper.dart';

class DocumentsVerificationScreen extends ConsumerStatefulWidget {
  const DocumentsVerificationScreen({super.key});

  @override
  ConsumerState<DocumentsVerificationScreen> createState() =>
      _DocumentsVerificationScreenState();
}

class _DocumentsVerificationScreenState
    extends ConsumerState<DocumentsVerificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(onboardingStateProvider.notifier).loadInitialProgress(silent: true);
    });
  }

  Future<void> _openDocumentUpload(
    BuildContext context, {
    required KycCategoryConfig config,
    String? reviewerRemarks,
    String? rejectionCode,
    bool isTerminal = false,
    bool isInitialUpload = false,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ResubmitDocumentScreen(
          checkType: config.checkType,
          checkTitle: config.title,
          reviewerRemarks: reviewerRemarks,
          rejectionCode: rejectionCode,
          isTerminal: isTerminal,
          isInitialUpload: isInitialUpload,
        ),
      ),
    );
    if (mounted) {
      await ref.read(onboardingStateProvider.notifier).loadInitialProgress(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final statusModel = obState.verificationStatus;
    final profile = obState.profile;
    final draft = obState.draftData;

    final categories = KycCategoryConfig.all;
    final items = categories.map((cat) {
      final subtitle = cat.resolvedSubtitle(profile: profile, draft: draft);
      final status = cat.evaluateStatus(
        statusModel: statusModel,
        profile: profile,
        draft: draft,
      );
      return (config: cat, subtitle: subtitle, status: status);
    }).toList();

    final totalCount = items.length;
    final verifiedCount = items.where((i) => i.status.isVerified).length;
    final actionRequiredCount =
        items.where((i) => i.status.isActionRequired).length;
    final pendingCount =
        items.where((i) => i.status.isPending || i.status.isSubmitted).length;
    final progressPct = totalCount > 0 ? (verifiedCount / totalCount) : 0.0;

    final actionItem = items
        .where((i) => i.status.isActionRequired)
        .firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 26,
              height: 26,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Documents & Verification',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textNavy,
                    ),
                  ),
                  Text(
                    'KYC Compliance & Security ID Status',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Status Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(5),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: actionRequiredCount > 0
                                ? const Color(0xFFFFDAD6)
                                : (verifiedCount == totalCount
                                    ? const Color(0xFFCCFBF1)
                                    : (pendingCount > 0
                                        ? const Color(0xFFDBEAFE)
                                        : const Color(0xFFF1F5F9))),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            actionRequiredCount > 0
                                ? Icons.assignment_late_outlined
                                : (verifiedCount == totalCount
                                    ? Icons.verified_rounded
                                    : (pendingCount > 0
                                        ? Icons.hourglass_top_rounded
                                        : Icons.description_outlined)),
                            color: actionRequiredCount > 0
                                ? const Color(0xFF93000A)
                                : (verifiedCount == totalCount
                                    ? const Color(0xFF0F766E)
                                    : (pendingCount > 0
                                        ? const Color(0xFF1D4ED8)
                                        : AppColors.textNavy)),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                actionRequiredCount > 0
                                    ? 'Action Required ($actionRequiredCount Document${actionRequiredCount > 1 ? 's' : ''})'
                                    : (verifiedCount == totalCount
                                        ? 'All Documents Verified'
                                        : (pendingCount > 0
                                            ? 'Verification In Progress'
                                            : 'Documents Pending Submission')),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textNavy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                actionRequiredCount > 0
                                    ? 'Resolve verification corrections to maintain active dispatch status.'
                                    : (verifiedCount == totalCount
                                        ? 'Your KYC compliance and security checks are complete.'
                                        : (pendingCount > 0
                                            ? 'Our verification team is reviewing your submissions.'
                                            : 'Upload your documents to complete worker KYC verification.')),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Progress bar
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF4FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '$verifiedCount of $totalCount Documents Verified',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textNavy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(progressPct * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9999),
                            child: LinearProgressIndicator(
                              value: progressPct,
                              backgroundColor: const Color(0xFFD3E4FE),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF0F766E),
                              ),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Urgent Correction Notice Card (if actionItem is present)
              if (actionItem != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFDAD6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFB4AB)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFF93000A),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              actionItem.status.isReverificationRequested
                                  ? 'Action Required – Re-verification (${actionItem.config.title})'
                                  : 'Correction Requested by Verifier',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF93000A),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (actionItem.status.rejectionCode != null &&
                          actionItem.status.rejectionCode!
                              .trim()
                              .isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Reason: ${CheckViewModel.formatRejectionCode(actionItem.status.rejectionCode)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF93000A),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        actionItem.status.remarks ??
                            'Document needs correction. Please review reviewer remarks.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF93000A),
                          height: 1.3,
                        ),
                      ),
                      if (actionItem.status.recheckRequestedAt != null &&
                          actionItem.status.recheckRequestedAt!
                              .isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Requested: ${actionItem.status.recheckRequestedAt}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF93000A),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF93000A),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(Icons.camera_alt_outlined, size: 16),
                          label: Text(
                            'Re-upload ${actionItem.config.title} Now',
                          ),
                          onPressed: () => _openDocumentUpload(
                            context,
                            config: actionItem.config,
                            reviewerRemarks: actionItem.status.remarks,
                            rejectionCode: actionItem.status.rejectionCode,
                            isTerminal: actionItem.status.isTerminal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const Text(
                'Submitted Documents Checklist',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textNavy,
                ),
              ),
              const SizedBox(height: 12),

              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isActionNeeded = item.status.isActionRequired;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isActionNeeded
                            ? const Color(0xFFFFB4AB)
                            : Colors.grey.shade200,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: item.status.backgroundColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isActionNeeded
                                ? Icons.error_outline_rounded
                                : (item.status.isVerified || item.status.isSubmitted
                                    ? Icons.verified_rounded
                                    : Icons.verified_outlined),
                            color: item.status.textColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.config.title,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textNavy,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: item.status.backgroundColor,
                                        borderRadius: BorderRadius.circular(9999),
                                      ),
                                      child: Text(
                                        item.status.statusLabel,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: item.status.textColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.subtitle,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (item.status.rejectionCode != null &&
                                  item.status.rejectionCode!.trim().isNotEmpty &&
                                  (isActionNeeded || item.status.isTerminal)) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'Category: ${CheckViewModel.formatRejectionCode(item.status.rejectionCode)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF93000A),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                item.status.descriptionText,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isActionNeeded
                                      ? const Color(0xFF93000A)
                                      : (item.status.isSubmitted
                                          ? const Color(0xFF1D4ED8)
                                          : AppColors.textMuted),
                                ),
                              ),
                              if (item.status.recheckRequestedAt != null &&
                                  item.status.recheckRequestedAt!
                                      .isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Requested: ${item.status.recheckRequestedAt}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF93000A),
                                  ),
                                ),
                              ],
                              if (item.status.latestDocument != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.insert_drive_file_outlined,
                                      size: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        DocumentPreviewHelper.formatSummary(
                                          item.status.latestDocument!,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (item.status.latestDocument!.fileUrl !=
                                            null &&
                                        item.status.latestDocument!.fileUrl!
                                            .trim()
                                            .isNotEmpty)
                                      TextButton(
                                        key: Key(
                                          'viewDoc_${item.config.checkType}',
                                        ),
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                        ),
                                        onPressed: () =>
                                            DocumentPreviewHelper.openPreview(
                                          context,
                                          title: item.config.title,
                                          doc: item.status.latestDocument!,
                                        ),
                                        child: const Text(
                                          'View',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (isActionNeeded) ...[
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF93000A),
                                    side: const BorderSide(
                                      color: Color(0xFF93000A),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 14,
                                  ),
                                  label: const Text('Re-upload Document'),
                                  onPressed: () => _openDocumentUpload(
                                    context,
                                    config: item.config,
                                    reviewerRemarks: item.status.remarks,
                                    rejectionCode: item.status.rejectionCode,
                                    isTerminal: item.status.isTerminal,
                                  ),
                                ),
                              ] else if (item.config.isFileBased &&
                                  !item.status.isVerified &&
                                  (!item.status.isSubmitted ||
                                      (!item.config.isMandatory &&
                                          item.status.latestDocument == null &&
                                          item.status.rawStatus != 'IN_REVIEW'))) ...[
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  key: Key('uploadDoc_${item.config.checkType}'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primaryDark,
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.upload_file_outlined,
                                    size: 15,
                                  ),
                                  label: Text(
                                    item.config.isMandatory
                                        ? 'Upload Document'
                                        : 'Upload Optional Document',
                                  ),
                                  onPressed: () => _openDocumentUpload(
                                    context,
                                    config: item.config,
                                    isInitialUpload: true,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
