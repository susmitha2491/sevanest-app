import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';

class DocumentsVerificationScreen extends ConsumerStatefulWidget {
  const DocumentsVerificationScreen({super.key});

  @override
  ConsumerState<DocumentsVerificationScreen> createState() =>
      _DocumentsVerificationScreenState();
}

class _DocumentsVerificationScreenState
    extends ConsumerState<DocumentsVerificationScreen> {
  List<Map<String, dynamic>> _buildDocumentsList(
    VerificationStatusModel? status,
    WorkerProfileModel? profile,
  ) {
    final serverChecks = status?.checks ?? [];

    CheckViewModel? findCheck(List<String> types) {
      for (final t in types) {
        final match = serverChecks
            .where((c) => c.checkType.toUpperCase() == t.toUpperCase())
            .firstOrNull;
        if (match != null) return match;
      }
      return null;
    }

    final configs = [
      {
        'type': 'IDENTITY',
        'title': 'Aadhaar Identity Card',
        'alias': ['IDENTITY', 'AADHAAR', 'GOVERNMENT_ID'],
        'defaultIdentifier': 'Govt. Photo Identity Document',
      },
      {
        'type': 'ADDRESS',
        'title': 'Residential Address Proof',
        'alias': ['ADDRESS', 'RESIDENTIAL_ADDRESS'],
        'defaultIdentifier': profile?.address?.city != null
            ? 'City: ${profile!.address!.city}'
            : 'Utility Bill / Residence Proof',
      },
      {
        'type': 'POLICE_VERIFICATION',
        'title': 'Police Clearance / Criminal Declaration',
        'alias': ['POLICE_VERIFICATION', 'POLICE', 'CRIMINAL_DECLARATION'],
        'defaultIdentifier': 'Background Verification Record',
      },
      {
        'type': 'PREVIOUS_EMPLOYMENT',
        'title': 'Prior Reference / Experience Letter',
        'alias': ['PREVIOUS_EMPLOYMENT', 'EMPLOYMENT', 'REFERENCE'],
        'defaultIdentifier': profile?.experienceMonths != null
            ? '${(profile!.experienceMonths! / 12).round()} Yrs Experience'
            : 'Work Experience Record',
      },
      {
        'type': 'SKILL_CERTIFICATE',
        'title': 'Skill Certificate / License',
        'alias': ['SKILL_CERTIFICATE', 'SKILL', 'LICENSE'],
        'defaultIdentifier': 'Professional Qualification',
      },
      {
        'type': 'EMERGENCY_CONTACT',
        'title': 'Emergency Contact Verification',
        'alias': ['EMERGENCY_CONTACT'],
        'defaultIdentifier': 'Primary Emergency Reference',
      },
    ];

    return configs.map((cfg) {
      final chk = findCheck(cfg['alias'] as List<String>);
      final rawStatus = chk?.status.toUpperCase() ?? 'NOT_SUBMITTED';
      final isDone = rawStatus == 'APPROVED' || rawStatus == 'VERIFIED';
      final isRejected =
          rawStatus == 'REJECTED' ||
          rawStatus == 'ACTION_REQUIRED' ||
          rawStatus == 'FAILED';
      final isSubmitted = rawStatus == 'SUBMITTED';
      final isPending = rawStatus == 'IN_REVIEW' || rawStatus == 'PENDING';
      final isRecheck = rawStatus == 'RECHECK_DUE';

      final String statusLabel;
      final Color color;
      final Color bgColor;
      if (isDone) {
        statusLabel = 'Verified';
        color = const Color(0xFF0F766E);
        bgColor = const Color(0xFFCCFBF1);
      } else if (isRejected) {
        statusLabel = 'Action Needed';
        color = const Color(0xFF93000A);
        bgColor = const Color(0xFFFFDAD6);
      } else if (isPending) {
        statusLabel = 'Under Review';
        color = const Color(0xFFB45309);
        bgColor = const Color(0xFFFEF3C7);
      } else if (isSubmitted) {
        statusLabel = 'Submitted';
        color = const Color(0xFF1D4ED8);
        bgColor = const Color(0xFFDBEAFE);
      } else if (isRecheck) {
        statusLabel = 'Recheck Due';
        color = const Color(0xFFB45309);
        bgColor = const Color(0xFFFEF3C7);
      } else {
        statusLabel = 'Not Submitted';
        color = const Color(0xFF64748B);
        bgColor = const Color(0xFFF1F5F9);
      }

      final remarks = chk?.remarks?.toString().trim();
      final dateText = (remarks != null && remarks.isNotEmpty)
          ? 'Reviewer Remark: $remarks'
          : (isDone
                ? 'Verified by SevaNest operations'
                : (isPending
                      ? 'Under Review by operations'
                      : (isSubmitted
                            ? 'Submitted — Pending review'
                            : 'Not yet uploaded')));

      return {
        'type': cfg['type'] as String,
        'title': cfg['title'] as String,
        'identifier': cfg['defaultIdentifier'] as String,
        'status': rawStatus,
        'statusLabel': statusLabel,
        'color': color,
        'bgColor': bgColor,
        'date': dateText,
        'remarks': remarks,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final status = obState.verificationStatus;
    final profile = obState.profile;
    final documents = _buildDocumentsList(status, profile);

    final verifiedCount = documents
        .where((d) => d['status'] == 'APPROVED' || d['status'] == 'VERIFIED')
        .length;
    final totalCount = documents.length;
    final progressPct = totalCount > 0 ? (verifiedCount / totalCount) : 0.0;
    final needsActionDoc = documents.firstWhere(
      (d) =>
          d['status'] == 'ACTION_REQUIRED' ||
          d['status'] == 'REJECTED' ||
          d['status'] == 'FAILED',
      orElse: () => {},
    );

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
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Documents & Verification',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textNavy,
                  ),
                ),
                Text(
                  'KYC Compliance & Security ID Status',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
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
                            color: const Color(0xFFFFDAD6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.assignment_late_outlined,
                            color: Color(0xFF93000A),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Action Required (1 Document)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textNavy,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Resolve verification corrections to maintain active dispatch status.',
                                style: TextStyle(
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
                              Text(
                                '$verifiedCount of $totalCount Documents Verified',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textNavy,
                                ),
                              ),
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

              // Urgent Correction Notice Card (if needsActionDoc is present)
              if (needsActionDoc.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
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
                          const Text(
                            'Correction Requested by Verifier',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF93000A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        needsActionDoc['remarks'] ??
                            'Document image needs to be re-uploaded.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF93000A),
                          height: 1.3,
                        ),
                      ),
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
                            'Re-upload ${needsActionDoc['title'] ?? 'Document'} Now',
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ResubmitDocumentScreen(
                                  checkType:
                                      (needsActionDoc['type'] as String?) ??
                                      'IDENTITY',
                                  checkTitle:
                                      (needsActionDoc['title'] as String?) ??
                                      'Document',
                                  reviewerRemarks:
                                      needsActionDoc['remarks'] as String?,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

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
                itemCount: documents.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final doc = documents[index];
                  final isActionNeeded =
                      doc['status'] == 'ACTION_REQUIRED' ||
                      doc['status'] == 'REJECTED' ||
                      doc['status'] == 'FAILED';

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
                            color: doc['bgColor'] as Color,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isActionNeeded
                                ? Icons.error_outline_rounded
                                : Icons.verified_outlined,
                            color: doc['color'] as Color,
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
                                      doc['title'] as String,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textNavy,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: doc['bgColor'] as Color,
                                      borderRadius: BorderRadius.circular(9999),
                                    ),
                                    child: Text(
                                      doc['statusLabel'] as String,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: doc['color'] as Color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                doc['identifier'] as String,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                doc['date'] as String,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isActionNeeded
                                      ? const Color(0xFF93000A)
                                      : AppColors.textMuted,
                                ),
                              ),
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
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ResubmitDocumentScreen(
                                          checkType: doc['type'] as String,
                                          checkTitle: doc['title'] as String,
                                          reviewerRemarks:
                                              doc['remarks'] as String?,
                                        ),
                                      ),
                                    );
                                  },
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
