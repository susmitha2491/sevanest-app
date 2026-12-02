import 'package:flutter/foundation.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/utils/document_upload_diagnostics.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

abstract interface class OnboardingRepository {
  Future<WorkerProfileModel?> getProfile();
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  });
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  });
  Future<void> updateRoles(List<String> categoryIds);
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  });
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  });
  Future<void> confirmPhotoUpload(String photoId);
  Future<String?> getPhotoUrl();
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  });
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  });
  Future<void> confirmDocumentUpload(String documentId);
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  });
  Future<void> setReferences(List<Map<String, dynamic>> references);
  Future<List<Map<String, dynamic>>> getReferences();
  Future<List<Map<String, dynamic>>> getServiceCategories();
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city});
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  });
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  });
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId);
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId);
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]);
  Future<VerificationStatusModel> getVerificationStatus();
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  });

  // Local draft handling
  Future<Map<String, dynamic>?> getDraft();
  Future<void> saveDraft(Map<String, dynamic> draft);
  Future<void> clearDraft();
}

class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl({
    required this.apiClient,
    required this.draftStorage,
  });

  final ApiClient apiClient;
  final LocalDraftStorage draftStorage;

  @override
  Future<WorkerProfileModel?> getProfile() async {
    try {
      final res = await apiClient.get('/api/v1/workers/me', requiresAuth: true);
      if (res is Map<String, dynamic>) {
        return WorkerProfileModel.fromJson(res);
      }
      return null;
    } on NotFoundFailure catch (e) {
      if (e.code == 'WORKER_PROFILE_NOT_FOUND') {
        // Known contract: brand new worker account without a profile row yet.
        return null;
      }
      rethrow;
    }
  }

  Future<String> _resolveWorkerName([String? preferredName]) async {
    if (preferredName != null && preferredName.trim().isNotEmpty) {
      return preferredName.trim();
    }
    final draft = await draftStorage.getOnboardingDraft();
    final draftName = (draft?['name'] as String?)?.trim();
    if (draftName != null && draftName.isNotEmpty) {
      return draftName;
    }
    return 'Worker';
  }

  Future<void> _ensureProfileExists([String? preferredName]) async {
    final name = await _resolveWorkerName(preferredName);
    await createProfile(name: name);
  }

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {
    try {
      final body = <String, dynamic>{'name': name};
      if (dateOfBirth != null && dateOfBirth.isNotEmpty) {
        body['dateOfBirth'] = dateOfBirth;
      }
      if (gender != null && gender.isNotEmpty) {
        body['gender'] = gender;
      }
      await apiClient.post(
        '/api/v1/workers/me',
        body: body,
        requiresAuth: true,
      );
    } on ServerFailure catch (e) {
      // 409 Conflict indicates the profile already exists. Safe to proceed.
      if (e.statusCode == 409 ||
          e.code == 'PROFILE_ALREADY_EXISTS' ||
          e.message.toLowerCase().contains('already exists')) {
        return;
      }
      rethrow;
    } catch (e) {
      if (e.toString().contains('409') ||
          e.toString().toLowerCase().contains('already exists')) {
        return;
      }
      rethrow;
    }
  }

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {
    try {
      await apiClient.patch(
        '/api/v1/workers/me',
        body: stepData,
        requiresAuth: true,
      );
    } on NotFoundFailure catch (e) {
      if (e.code == 'WORKER_PROFILE_NOT_FOUND' ||
          e.message.toLowerCase().contains('profile') ||
          e.message.toLowerCase().contains('worker')) {
        final resolvedName = await _resolveWorkerName(
          stepData['name'] as String? ?? defaultName,
        );
        await createProfile(name: resolvedName);

        // Retry the step update now that the profile is created.
        await apiClient.patch(
          '/api/v1/workers/me',
          body: stepData,
          requiresAuth: true,
        );
        return;
      }
      rethrow;
    }
  }

  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    try {
      await apiClient.put(
        '/api/v1/workers/me/categories',
        body: {'categoryIds': categoryIds},
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint(
        '[ONBOARDING] Primary updateRoles failed ($e), attempting fallback to categories key...',
      );
      // Fallback: If backend schema expects 'categories'
      await apiClient.put(
        '/api/v1/workers/me/categories',
        body: {'categories': categoryIds},
        requiresAuth: true,
      );
    }
  }

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {
    final body = <String, dynamic>{};
    if (engagementPreference != null) {
      body['engagementPreference'] = engagementPreference;
    }
    if (areaIds != null && areaIds.isNotEmpty) {
      body['areaIds'] = areaIds;
    }
    if (timeWindows != null && timeWindows.isNotEmpty) {
      body['timeWindows'] = timeWindows;
    }

    try {
      await apiClient.patch(
        '/api/v1/workers/me/availability',
        body: body,
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint(
        '[ONBOARDING] Primary updateAvailability failed ($e), attempting fallback...',
      );
      // Fallback: If backend schema expects 'areas' instead of 'areaIds'
      if (body.containsKey('areaIds')) {
        final fallbackBody = Map<String, dynamic>.from(body)
          ..remove('areaIds')
          ..['areas'] = areaIds;
        await apiClient.patch(
          '/api/v1/workers/me/availability',
          body: fallbackBody,
          requiresAuth: true,
        );
      } else {
        rethrow;
      }
    }
  }

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async {
    try {
      final res = await apiClient.post(
        '/api/v1/workers/me/photo',
        body: {'contentType': contentType, 'sizeBytes': sizeBytes},
        requiresAuth: true,
      );
      final map = res as Map<String, dynamic>;
      final upload = (map['upload'] as Map<String, dynamic>?) ?? map;
      return DocumentUploadInstructionModel(
        documentId: (map['photoId'] ?? map['id'] ?? map['documentId'] ?? '')
            .toString(),
        checkType: 'PHOTO',
        uploadUrl: (upload['url'] ?? upload['uploadUrl'] ?? '').toString(),
        httpMethod: (upload['method'] ?? upload['httpMethod'] ?? 'PUT')
            .toString(),
        contentType: (upload['contentType'] ?? contentType).toString(),
        maxBytes: (upload['maxBytes'] ?? sizeBytes) as int,
      );
    } on NotFoundFailure catch (e) {
      if (e.code == 'WORKER_PROFILE_NOT_FOUND' ||
          e.message.toLowerCase().contains('profile') ||
          e.message.toLowerCase().contains('worker')) {
        await _ensureProfileExists();
        final res = await apiClient.post(
          '/api/v1/workers/me/photo',
          body: {'contentType': contentType, 'sizeBytes': sizeBytes},
          requiresAuth: true,
        );
        final map = res as Map<String, dynamic>;
        final upload = (map['upload'] as Map<String, dynamic>?) ?? map;
        return DocumentUploadInstructionModel(
          documentId: (map['photoId'] ?? map['id'] ?? map['documentId'] ?? '')
              .toString(),
          checkType: 'PHOTO',
          uploadUrl: (upload['url'] ?? upload['uploadUrl'] ?? '').toString(),
          httpMethod: (upload['method'] ?? upload['httpMethod'] ?? 'PUT')
              .toString(),
          contentType: (upload['contentType'] ?? contentType).toString(),
          maxBytes: (upload['maxBytes'] ?? sizeBytes) as int,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> confirmPhotoUpload(String photoId) async {
    await apiClient.post(
      '/api/v1/workers/me/photo/$photoId/confirm',
      requiresAuth: true,
    );
  }

  @override
  Future<String?> getPhotoUrl() async {
    try {
      final res = await apiClient.get(
        '/api/v1/workers/me/photo',
        requiresAuth: true,
      );
      if (res is Map<String, dynamic>) {
        final url = res['largeUrl'] ?? res['url'];
        if (url != null && url.toString().isNotEmpty) {
          return url.toString();
        }
      }
      return null;
    } on NotFoundFailure {
      // 404 PHOTO_NOT_FOUND when worker has no uploaded photo yet
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async {
    final sw = Stopwatch()..start();
    DocumentUploadDiagnostics.instance.logStage(
      UploadDiagnosticStage.UPLOAD_URL_REQUEST_STARTED,
      checkType: checkType,
      extra: {'contentType': contentType, 'sizeBytes': sizeBytes},
    );
    try {
      final res = await apiClient.post(
        '/api/v1/workers/me/verification/checks/$checkType/documents',
        body: {'contentType': contentType, 'sizeBytes': sizeBytes},
        requiresAuth: true,
      );
      sw.stop();
      final model = DocumentUploadInstructionModel.fromJson(
        res as Map<String, dynamic>,
      );
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_URL_REQUEST_SUCCESS,
        checkType: checkType,
        duration: sw.elapsed,
        extra: {'documentId': model.documentId, 'method': model.httpMethod},
      );
      return model;
    } on ValidationFailure catch (e) {
      if (e.code == 'PROFILE_NOT_SUBMITTED' ||
          e.message.toLowerCase().contains('submit your profile') ||
          e.message.toLowerCase().contains('starting verification')) {
        debugPrint(
          '[ONBOARDING] Profile not submitted prior to doc upload. Submitting profile now...',
        );
        try {
          await submitProfileForVerification();
        } catch (subErr) {
          debugPrint('[ONBOARDING] Notice on auto-submission: $subErr');
        }
        final res = await apiClient.post(
          '/api/v1/workers/me/verification/checks/$checkType/documents',
          body: {'contentType': contentType, 'sizeBytes': sizeBytes},
          requiresAuth: true,
        );
        sw.stop();
        final model = DocumentUploadInstructionModel.fromJson(
          res as Map<String, dynamic>,
        );
        DocumentUploadDiagnostics.instance.logStage(
          UploadDiagnosticStage.UPLOAD_URL_REQUEST_SUCCESS,
          checkType: checkType,
          duration: sw.elapsed,
          extra: {'documentId': model.documentId, 'method': model.httpMethod},
        );
        return model;
      }
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_URL_REQUEST_FAILED,
        checkType: checkType,
        httpStatus: e.statusCode,
        errorCode: e.code,
        message: e.message,
        duration: sw.elapsed,
      );
      rethrow;
    } on NotFoundFailure catch (e) {
      if (e.code == 'WORKER_PROFILE_NOT_FOUND' ||
          e.message.toLowerCase().contains('profile') ||
          e.message.toLowerCase().contains('worker')) {
        await _ensureProfileExists();
        final res = await apiClient.post(
          '/api/v1/workers/me/verification/checks/$checkType/documents',
          body: {'contentType': contentType, 'sizeBytes': sizeBytes},
          requiresAuth: true,
        );
        sw.stop();
        final model = DocumentUploadInstructionModel.fromJson(
          res as Map<String, dynamic>,
        );
        DocumentUploadDiagnostics.instance.logStage(
          UploadDiagnosticStage.UPLOAD_URL_REQUEST_SUCCESS,
          checkType: checkType,
          duration: sw.elapsed,
          extra: {'documentId': model.documentId, 'method': model.httpMethod},
        );
        return model;
      }
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_URL_REQUEST_FAILED,
        checkType: checkType,
        httpStatus: e.statusCode,
        errorCode: e.code,
        message: e.message,
        duration: sw.elapsed,
      );
      rethrow;
    } catch (e) {
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_URL_REQUEST_FAILED,
        checkType: checkType,
        message: e.toString(),
        duration: sw.elapsed,
      );
      rethrow;
    }
  }

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {
    final sw = Stopwatch()..start();
    DocumentUploadDiagnostics.instance.logStage(
      UploadDiagnosticStage.STORAGE_UPLOAD_STARTED,
      extra: {'method': httpMethod, 'bytes': fileBytes.length, 'contentType': contentType},
    );
    try {
      await apiClient.uploadFileToSignedUrl(
        signedUrl: uploadUrl,
        httpMethod: httpMethod,
        fileBytes: fileBytes,
        contentType: contentType,
      );
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.STORAGE_UPLOAD_SUCCESS,
        duration: sw.elapsed,
        extra: {'bytesUploaded': fileBytes.length},
      );
    } catch (e) {
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.STORAGE_UPLOAD_FAILED,
        message: e.toString(),
        duration: sw.elapsed,
      );
      rethrow;
    }
  }

  @override
  Future<void> confirmDocumentUpload(String documentId) async {
    final sw = Stopwatch()..start();
    DocumentUploadDiagnostics.instance.logStage(
      UploadDiagnosticStage.UPLOAD_CONFIRMATION_STARTED,
      extra: {'documentId': documentId},
    );
    try {
      await apiClient.post(
        '/api/v1/workers/me/verification/documents/$documentId/confirm',
        requiresAuth: true,
      );
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_CONFIRMATION_SUCCESS,
        duration: sw.elapsed,
        extra: {'documentId': documentId},
      );
    } catch (e) {
      sw.stop();
      DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.UPLOAD_CONFIRMATION_FAILED,
        message: e.toString(),
        duration: sw.elapsed,
      );
      rethrow;
    }
  }

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {
    final body = <String, dynamic>{
      if (documentNumber != null && documentNumber.trim().isNotEmpty)
        'documentNumber': documentNumber.trim(),
      if (expiresOn != null && expiresOn.trim().isNotEmpty)
        'expiresOn': expiresOn.trim(),
    };
    await apiClient.post(
      '/api/v1/workers/me/verification/checks/$checkType/submit',
      body: body,
      requiresAuth: true,
    );
  }

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {
    try {
      await apiClient.put(
        '/api/v1/workers/me/references',
        body: {'references': references},
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint('[ONBOARDING] setReferences notice: $e');
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getReferences() async {
    try {
      final res = await apiClient.get(
        '/api/v1/workers/me/references',
        requiresAuth: true,
      );
      return _extractList(res);
    } catch (e) {
      debugPrint('[ONBOARDING] getReferences error: $e');
      rethrow;
    }
  }

  List<Map<String, dynamic>> _extractList(dynamic res, [String? fallbackKey]) {
    List rawList = const [];
    if (res is List) {
      rawList = res;
    } else if (res is Map<String, dynamic>) {
      if (res['items'] is List) {
        rawList = res['items'] as List;
      } else if (res['data'] is List) {
        rawList = res['data'] as List;
      } else if (res['data'] is Map<String, dynamic> &&
          res['data']['items'] is List) {
        rawList = res['data']['items'] as List;
      } else if (fallbackKey != null && res[fallbackKey] is List) {
        rawList = res[fallbackKey] as List;
      } else if (res['results'] is List) {
        rawList = res['results'] as List;
      }
    }

    return rawList.whereType<Map<String, dynamic>>().map((item) {
      final id = item['id'] ?? item['_id'] ?? item['uuid'] ?? item['code'];
      return {...item, if (id != null) 'id': id.toString()};
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async {
    try {
      final res = await apiClient.get(
        '/api/v1/service-categories',
        queryParams: {'limit': 50},
        requiresAuth: true,
      );
      return _extractList(res, 'categories');
    } catch (e) {
      debugPrint('[ONBOARDING] getServiceCategories error: $e');
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async {
    try {
      final queryParams = <String, dynamic>{'limit': 50};
      if (city != null && city.trim().isNotEmpty) {
        queryParams['city'] = city.trim();
      }
      final res = await apiClient.get(
        '/api/v1/service-areas',
        queryParams: queryParams,
        requiresAuth: true,
      );
      return _extractList(res, 'areas');
    } catch (e) {
      debugPrint('[ONBOARDING] getServiceAreas error: $e');
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final res = await apiClient.get(
        '/api/v1/locations/service-area',
        queryParams: {'latitude': latitude, 'longitude': longitude},
        requiresAuth: true,
      );
      if (res != null && res is Map<String, dynamic>) {
        final data = res['data'] ?? res;
        if (data is Map<String, dynamic> &&
            (data.containsKey('id') ||
                data.containsKey('name') ||
                data.containsKey('code'))) {
          return data;
        }
      }
    } catch (e) {
      debugPrint('[ONBOARDING] resolveServiceArea notice: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async {
    try {
      final query = <String, dynamic>{
        'category': category,
        if (areaId != null && areaId.isNotEmpty) 'areaId': areaId,
        if (engagement != null && engagement.isNotEmpty)
          'engagement': engagement,
      };
      final res = await apiClient.get(
        '/api/v1/pricing/guidance',
        queryParams: query,
        requiresAuth: true,
      );
      if (res != null && res is Map<String, dynamic>) {
        final data = res['data'] ?? res;
        if (data is Map<String, dynamic> &&
            (data.containsKey('minMinor') ||
                data.containsKey('maxMinor') ||
                data.containsKey('recommendedMinor') ||
                data.containsKey('minPrice') ||
                data.containsKey('maxPrice'))) {
          return data;
        }
      }
    } catch (e) {
      debugPrint('[ONBOARDING] getPricingGuidance notice: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async {
    try {
      final res = await apiClient.get(
        '/api/v1/service-categories/$categoryId',
        requiresAuth: true,
      );
      if (res != null && res is Map<String, dynamic>) {
        return res['data'] ?? res;
      }
    } catch (e) {
      debugPrint('[ONBOARDING] getServiceCategoryById error: $e');
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async {
    try {
      final res = await apiClient.get(
        '/api/v1/service-areas/$areaId',
        requiresAuth: true,
      );
      if (res != null && res is Map<String, dynamic>) {
        return res['data'] ?? res;
      }
    } catch (e) {
      debugPrint('[ONBOARDING] getServiceAreaById error: $e');
    }
    return null;
  }

  @override
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? data,
  ]) async {
    await apiClient.post(
      '/api/v1/workers/me/submit',
      body: data,
      requiresAuth: true,
    );
    // Note: Do NOT clear local draft here because KYC document paths
    // in draftData are required for subsequent document upload stages.
    // Draft is cleared only when the full onboarding flow is completed.
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    final res = await apiClient.get(
      '/api/v1/workers/me/verification',
      requiresAuth: true,
    );
    return VerificationStatusModel.fromJson(res as Map<String, dynamic>);
  }

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async {
    final body = <String, dynamic>{
      'hasCriminalRecord': hasCriminalRecord,
      'accepted': accepted,
      if (details != null && details.trim().isNotEmpty)
        'details': details.trim(),
    };
    try {
      final res = await apiClient.put(
        '/api/v1/workers/me/criminal-declaration',
        body: body,
        requiresAuth: true,
      );
      return WorkerProfileModel.fromJson(res as Map<String, dynamic>);
    } on NotFoundFailure catch (e) {
      if (e.code == 'WORKER_PROFILE_NOT_FOUND' ||
          e.message.toLowerCase().contains('profile') ||
          e.message.toLowerCase().contains('worker')) {
        await _ensureProfileExists();
        final res = await apiClient.put(
          '/api/v1/workers/me/criminal-declaration',
          body: body,
          requiresAuth: true,
        );
        return WorkerProfileModel.fromJson(res as Map<String, dynamic>);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> fetchAvailability() async {
    try {
      final res = await apiClient.get(
        '/api/v1/workers/me/availability',
        requiresAuth: true,
      );
      if (res is Map<String, dynamic>) {
        final data = res['data'] is Map<String, dynamic>
            ? res['data'] as Map<String, dynamic>
            : res;
        return data;
      }
    } on NotFoundFailure {
      return null;
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> getDraft() => draftStorage.getOnboardingDraft();

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) =>
      draftStorage.saveOnboardingDraft(draft);

  @override
  Future<void> clearDraft() => draftStorage.clearOnboardingDraft();
}
