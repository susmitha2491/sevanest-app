import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

/// The six backend-supported document and compliance categories.
/// Used consistently across registration upload and verification screens.
enum KycCategoryType {
  aadhaar,
  address,
  police,
  reference,
  skill,
  emergency,
}

class KycCategoryConfig {
  const KycCategoryConfig({
    required this.type,
    required this.checkType,
    required this.title,
    required this.defaultSubtitle,
    required this.icon,
    required this.isMandatory,
    required this.isFileBased,
    required this.aliases,
  });

  final KycCategoryType type;

  /// Exact OpenAPI checkType identifier
  final String checkType;

  /// Display title matching approved UI/UX
  final String title;

  /// Default descriptive subtitle
  final String defaultSubtitle;

  final IconData icon;

  /// Whether this check/declaration is required for KYC completion
  final bool isMandatory;

  /// Whether this category involves a binary file upload
  final bool isFileBased;

  /// Alternative matching keys from backend responses
  final List<String> aliases;

  /// The authoritative list of all six categories in display order.
  static const List<KycCategoryConfig> all = [
    KycCategoryConfig(
      type: KycCategoryType.aadhaar,
      checkType: 'IDENTITY',
      title: 'Aadhaar Identity Card',
      defaultSubtitle: 'Govt. Photo Identity Document',
      icon: Icons.badge_outlined,
      isMandatory: true,
      isFileBased: true,
      aliases: ['IDENTITY', 'AADHAAR', 'GOVERNMENT_ID'],
    ),
    KycCategoryConfig(
      type: KycCategoryType.address,
      checkType: 'ADDRESS',
      title: 'Residential Address Proof',
      defaultSubtitle: 'Utility Bill / Residence Proof',
      icon: Icons.home_outlined,
      isMandatory: true,
      isFileBased: true,
      aliases: ['ADDRESS', 'RESIDENTIAL_ADDRESS'],
    ),
    KycCategoryConfig(
      type: KycCategoryType.police,
      checkType: 'POLICE_VERIFICATION',
      title: 'Police Clearance / Criminal Declaration',
      defaultSubtitle: 'Background Verification Record',
      icon: Icons.gavel_outlined,
      isMandatory: true,
      isFileBased: false,
      aliases: ['POLICE_VERIFICATION', 'POLICE', 'CRIMINAL_DECLARATION'],
    ),
    KycCategoryConfig(
      type: KycCategoryType.reference,
      checkType: 'PREVIOUS_EMPLOYMENT',
      title: 'Prior Employee Reference',
      defaultSubtitle: 'Work Experience Record',
      icon: Icons.work_outline_rounded,
      isMandatory: false,
      isFileBased: true,
      aliases: [
        'PREVIOUS_EMPLOYMENT',
        'EMPLOYMENT',
        'REFERENCE',
        'REFERENCES',
        'PRIOR_REFERENCE',
        'EXPERIENCE_LETTER',
      ],
    ),
    KycCategoryConfig(
      type: KycCategoryType.skill,
      checkType: 'SKILL_CERTIFICATE',
      title: 'Skill Certificate / License',
      defaultSubtitle: 'Professional Qualification',
      icon: Icons.card_membership_rounded,
      isMandatory: false,
      isFileBased: true,
      aliases: ['SKILL_CERTIFICATE', 'SKILL', 'LICENSE'],
    ),
    KycCategoryConfig(
      type: KycCategoryType.emergency,
      checkType: 'EMERGENCY_CONTACT',
      title: 'Emergency Contact Verification',
      defaultSubtitle: 'Primary Emergency Reference',
      icon: Icons.contact_phone_outlined,
      isMandatory: true,
      isFileBased: false,
      aliases: ['EMERGENCY_CONTACT'],
    ),
  ];

  /// Looks up a matching [KycCategoryConfig] from any checkType or alias.
  static KycCategoryConfig? findByCheckType(String? rawCheckType) {
    final norm = rawCheckType?.trim().toUpperCase();
    if (norm == null || norm.isEmpty) return null;
    for (final cat in all) {
      if (cat.checkType.toUpperCase() == norm ||
          cat.aliases.any((a) => a.toUpperCase() == norm)) {
        return cat;
      }
    }
    return null;
  }

  /// Resolves a human-friendly document name for any checkType / alias.
  static String displayTitleForCheckType(String? rawCheckType) {
    final match = findByCheckType(rawCheckType);
    if (match != null) return match.title;
    final clean = rawCheckType?.trim() ?? '';
    if (clean.isEmpty) return 'Verification Document';
    return clean
        .split('_')
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}')
        .join(' ');
  }

  /// Resolves dynamic subtitle based on live profile data (e.g. city or experience years).
  String resolvedSubtitle({
    WorkerProfileModel? profile,
    Map<String, dynamic>? draft,
  }) {
    switch (type) {
      case KycCategoryType.address:
        final city = profile?.address?.city ??
            draft?['city'] ??
            (draft?['address'] is Map ? (draft!['address'] as Map)['city'] : null);
        if (city != null && city.toString().trim().isNotEmpty) {
          return 'City: ${city.toString().trim()}';
        }
        return defaultSubtitle;

      case KycCategoryType.reference:
        final expYears = draft?['experienceYears'];
        if (expYears != null && expYears.toString().trim().isNotEmpty) {
          return '${expYears.toString().trim()} Yrs Experience';
        }
        final expMonths = profile?.experienceMonths ?? draft?['experienceMonths'];
        if (expMonths != null && expMonths is num && expMonths > 0) {
          final yrs = (expMonths / 12).round();
          return '$yrs Yrs Experience';
        }
        return defaultSubtitle;

      case KycCategoryType.emergency:
      default:
        return defaultSubtitle;
    }
  }

  /// Evaluates the category status by cross-referencing server checks,
  /// profile records, and local drafts.
  KycCategoryStatus evaluateStatus({
    VerificationStatusModel? statusModel,
    WorkerProfileModel? profile,
    Map<String, dynamic>? draft,
  }) {
    final serverChecks = statusModel?.checks ?? const [];
    CheckViewModel? matchedCheck;
    for (final alias in aliases) {
      final found = serverChecks
          .where((c) => c.checkType.toUpperCase() == alias.toUpperCase())
          .firstOrNull;
      if (found != null) {
        matchedCheck = found;
        break;
      }
    }

    final rawServerStatus = matchedCheck?.status.toUpperCase();
    final latestDoc = matchedCheck?.latestDocument;

    // 1. If backend explicitly verified or approved
    if (rawServerStatus == 'APPROVED' || rawServerStatus == 'VERIFIED') {
      return KycCategoryStatus(
        rawStatus: 'APPROVED',
        statusLabel: 'Verified',
        textColor: const Color(0xFF0F766E),
        backgroundColor: const Color(0xFFCCFBF1),
        descriptionText: 'Verified by SevaNest operations',
        remarks: matchedCheck?.effectiveRemark,
        rejectionCode: matchedCheck?.rejectionCode,
        isTerminal: matchedCheck?.terminal ?? false,
        latestDocument: latestDoc,
        isVerified: true,
        isActionRequired: false,
        isPending: false,
        isSubmitted: true,
      );
    }

    // 2. If backend explicitly rejected, requested action, or reopened for re-verification
    if (matchedCheck != null && matchedCheck.requiresWorkerReverification) {
      final isTerminal = matchedCheck.terminal;
      final isReverify =
          matchedCheck.isReverificationRequested ||
          matchedCheck.isExplicitRecheckInReview;
      final defaultMsg = isReverify
          ? 'Re-verification requested. Please upload an updated document.'
          : 'Correction requested';
      final remarks = matchedCheck.effectiveRemark.isNotEmpty
          ? matchedCheck.effectiveRemark
          : defaultMsg;
      return KycCategoryStatus(
        rawStatus: rawServerStatus ?? 'ACTION_REQUIRED',
        statusLabel: isTerminal
            ? 'Disqualified'
            : (isReverify
                ? 'Action Required – Re-verification'
                : 'Action Needed'),
        textColor: const Color(0xFF93000A),
        backgroundColor: const Color(0xFFFFDAD6),
        descriptionText: isTerminal
            ? 'Disqualified: $remarks'
            : 'Reviewer Remark: $remarks',
        remarks: remarks,
        rejectionCode: matchedCheck.rejectionCode,
        recheckRequestedAt: matchedCheck.formattedRecheckDate,
        isTerminal: isTerminal,
        isReverificationRequested: isReverify && !isTerminal,
        latestDocument: latestDoc,
        isVerified: false,
        isActionRequired: !isTerminal,
        isPending: false,
        isSubmitted: false,
      );
    }

    // 3. If in-review or submitted
    if (rawServerStatus == 'IN_REVIEW' || rawServerStatus == 'PENDING') {
      return KycCategoryStatus(
        rawStatus: 'IN_REVIEW',
        statusLabel: 'Under Review',
        textColor: const Color(0xFFB45309),
        backgroundColor: const Color(0xFFFEF3C7),
        descriptionText: 'Under Review by operations',
        latestDocument: latestDoc,
        isVerified: false,
        isActionRequired: false,
        isPending: true,
        isSubmitted: true,
      );
    }

    if (rawServerStatus == 'SUBMITTED' ||
        (matchedCheck != null &&
            matchedCheck.documents.isNotEmpty &&
            matchedCheck.documents.any((d) => d.isUploadedOrSubmitted))) {
      return KycCategoryStatus(
        rawStatus: 'SUBMITTED',
        statusLabel: 'Submitted',
        textColor: const Color(0xFF1D4ED8),
        backgroundColor: const Color(0xFFDBEAFE),
        descriptionText: 'Submitted — Pending review',
        latestDocument: latestDoc,
        isVerified: false,
        isActionRequired: false,
        isPending: true,
        isSubmitted: true,
      );
    }

    // Optional checks with backend NOT_SUBMITTED must render 'Optional' (not fallback 'Submitted')
    final isBackendOptionalNotSubmitted =
        matchedCheck != null &&
        rawServerStatus == 'NOT_SUBMITTED' &&
        (!isMandatory || !matchedCheck.required);
    if (isBackendOptionalNotSubmitted) {
      return const KycCategoryStatus(
        rawStatus: 'OPTIONAL',
        statusLabel: 'Optional',
        textColor: Color(0xFF475569),
        backgroundColor: Color(0xFFF1F5F9),
        descriptionText: 'Optional — upload if applicable',
        isVerified: false,
        isActionRequired: false,
        isPending: false,
        isSubmitted: false,
      );
    }

    // 4. Fallback checking registration data (only when no server check status says NOT_SUBMITTED):
    // Category 4: Prior Employee Reference (from profile or draft employer details)
    if (type == KycCategoryType.reference && matchedCheck == null) {
      final prevEmp = profile?.previousEmployer;
      final draftEmp = draft?['previousEmployer'] as Map<String, dynamic>?;
      final hasEmployer = (prevEmp != null &&
              (prevEmp.name.trim().isNotEmpty || prevEmp.mobile.trim().isNotEmpty)) ||
          (draftEmp != null &&
              (draftEmp['name']?.toString().trim().isNotEmpty == true ||
                  draftEmp['mobile']?.toString().trim().isNotEmpty == true)) ||
          (draft?['employerName']?.toString().trim().isNotEmpty == true);
      if (hasEmployer) {
        return const KycCategoryStatus(
          rawStatus: 'SUBMITTED',
          statusLabel: 'Submitted',
          textColor: Color(0xFF1D4ED8),
          backgroundColor: Color(0xFFDBEAFE),
          descriptionText: 'Employer details submitted — Pending verification',
          isVerified: false,
          isActionRequired: false,
          isPending: true,
          isSubmitted: true,
        );
      }
    }

    // Category 6: EMERGENCY_CONTACT is completed during registration step 5
    if (type == KycCategoryType.emergency) {
      final ecName = profile?.emergencyContact?.name ??
          draft?['emergencyName'] ??
          (draft?['emergencyContact'] is Map
              ? (draft!['emergencyContact'] as Map)['name']
              : null);
      if (ecName != null && ecName.toString().trim().isNotEmpty) {
        return const KycCategoryStatus(
          rawStatus: 'SUBMITTED',
          statusLabel: 'Submitted',
          textColor: Color(0xFF1D4ED8),
          backgroundColor: Color(0xFFDBEAFE),
          descriptionText: 'Submitted — Pending review',
          isVerified: false,
          isActionRequired: false,
          isPending: true,
          isSubmitted: true,
        );
      }
    }

    // Category 3: Criminal declaration
    if (type == KycCategoryType.police) {
      final declConfirmed = draft?['criminalSelfDeclarationConfirmed'] == true ||
          draft?['criminalDeclarationAccepted'] == true ||
          profile?.criminalDeclaration != null;
      final policeUploaded = draft?['isPoliceUploaded'] == true;
      if (declConfirmed || policeUploaded) {
        return const KycCategoryStatus(
          rawStatus: 'SUBMITTED',
          statusLabel: 'Submitted',
          textColor: Color(0xFF1D4ED8),
          backgroundColor: Color(0xFFDBEAFE),
          descriptionText: 'Submitted — Pending review',
          isVerified: false,
          isActionRequired: false,
          isPending: true,
          isSubmitted: true,
        );
      }
    }

    // File categories: NEVER mark locally selected file paths as uploaded.
    // Only honor explicit upload confirmation flags when no backend check record exists yet.
    final isUploadedInDraft = matchedCheck == null &&
        switch (type) {
          KycCategoryType.aadhaar => draft?['isAadhaarUploaded'] == true,
          KycCategoryType.address => draft?['isAddressProofUploaded'] == true,
          KycCategoryType.reference =>
            draft?['isExperienceLetterUploaded'] == true ||
                draft?['isReferenceUploaded'] == true,
          KycCategoryType.skill => draft?['isSkillUploaded'] == true,
          _ => false,
        };

    if (isUploadedInDraft) {
      return const KycCategoryStatus(
        rawStatus: 'SUBMITTED',
        statusLabel: 'Submitted',
        textColor: Color(0xFF1D4ED8),
        backgroundColor: Color(0xFFDBEAFE),
        descriptionText: 'Submitted — Pending review',
        isVerified: false,
        isActionRequired: false,
        isPending: true,
        isSubmitted: true,
      );
    }

    // 5. Default: Optional vs Mandatory Not Submitted
    if (!isMandatory || (matchedCheck != null && !matchedCheck.required)) {
      return const KycCategoryStatus(
        rawStatus: 'OPTIONAL',
        statusLabel: 'Optional',
        textColor: Color(0xFF475569),
        backgroundColor: Color(0xFFF1F5F9),
        descriptionText: 'Optional — upload if applicable',
        isVerified: false,
        isActionRequired: false,
        isPending: false,
        isSubmitted: false,
      );
    }

    return const KycCategoryStatus(
      rawStatus: 'NOT_SUBMITTED',
      statusLabel: 'Not Submitted',
      textColor: Color(0xFF64748B),
      backgroundColor: Color(0xFFF1F5F9),
      descriptionText: 'Not yet uploaded',
      isVerified: false,
      isActionRequired: false,
      isPending: false,
      isSubmitted: false,
    );
  }
}

class KycCategoryStatus {
  const KycCategoryStatus({
    required this.rawStatus,
    required this.statusLabel,
    required this.textColor,
    required this.backgroundColor,
    required this.descriptionText,
    this.remarks,
    this.rejectionCode,
    this.recheckRequestedAt,
    this.isTerminal = false,
    this.isReverificationRequested = false,
    this.latestDocument,
    required this.isVerified,
    required this.isActionRequired,
    required this.isPending,
    required this.isSubmitted,
  });

  final String rawStatus;
  final String statusLabel;
  final Color textColor;
  final Color backgroundColor;
  final String descriptionText;
  final String? remarks;
  final String? rejectionCode;
  final String? recheckRequestedAt;
  final bool isTerminal;
  final bool isReverificationRequested;
  final DocumentViewModel? latestDocument;
  final bool isVerified;
  final bool isActionRequired;
  final bool isPending;
  final bool isSubmitted;
}
