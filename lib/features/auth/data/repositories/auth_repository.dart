import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';

abstract interface class AuthRepository {
  Future<void> requestOtp({required String mobile});
  Future<AuthSession> verifyOtp({required String mobile, required String otp});
  Future<void> logout();
  Future<AuthSession?> restoreSession();
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  });
  Future<void> unbindDeviceToken();
  Future<List<UserSessionModel>> listSessions();
  Future<void> revokeSession(String sessionId);
  Future<DeletionRequestModel> requestAccountDeletion({String? reason});
  Future<DeletionRequestModel?> getAccountDeletionStatus();
  Future<void> cancelAccountDeletion();
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this.apiClient, required this.tokenStorage});

  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  @override
  Future<void> requestOtp({required String mobile}) async {
    await apiClient.post(
      '/api/v1/auth/otp/request',
      body: {'mobile': mobile, 'appType': 'WORKER'},
      requiresAuth: false,
    );
  }

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async {
    final response = await apiClient.post(
      '/api/v1/auth/otp/verify',
      body: {'mobile': mobile, 'appType': 'WORKER', 'otp': otp},
      requiresAuth: false,
    );

    final session = AuthSession.fromJson(
      response as Map<String, dynamic>,
      mobile: mobile,
    );
    await tokenStorage.saveSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      workerId: session.workerId,
    );
    return session;
  }

  @override
  Future<void> logout() async {
    try {
      await apiClient.post('/api/v1/auth/logout', requiresAuth: true);
    } catch (_) {
      // Proceed with local logout regardless of network failure
    } finally {
      await tokenStorage.clearTokens();
    }
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final accessToken = await tokenStorage.getAccessToken();
    final refreshToken = await tokenStorage.getRefreshToken();
    final workerId = await tokenStorage.getWorkerId();

    if (accessToken == null || refreshToken == null) {
      return null;
    }

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      workerId: workerId,
    );
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    await apiClient.put(
      '/api/v1/auth/device-token',
      body: {'token': token, 'platform': platform.toUpperCase()},
      requiresAuth: true,
    );
  }

  @override
  Future<void> unbindDeviceToken() async {
    try {
      await apiClient.delete('/api/v1/auth/device-token', requiresAuth: true);
    } catch (_) {}
  }

  @override
  Future<List<UserSessionModel>> listSessions() async {
    final res = await apiClient.get(
      '/api/v1/auth/sessions',
      requiresAuth: true,
    );
    if (res is List) {
      return res
          .map((e) => UserSessionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (res is Map<String, dynamic>) {
      final list = res['data'] ?? res['sessions'] ?? res['items'];
      if (list is List) {
        return list
            .map((e) => UserSessionModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }
    return const [];
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    await apiClient.delete(
      '/api/v1/auth/sessions/$sessionId',
      requiresAuth: true,
    );
  }

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async {
    final res = await apiClient.post(
      '/api/v1/me/deletion-request',
      body: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      requiresAuth: true,
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return DeletionRequestModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async {
    try {
      final res = await apiClient.get(
        '/api/v1/me/deletion-request',
        requiresAuth: true,
      );
      if (res != null && res is Map<String, dynamic>) {
        final data = res['data'] ?? res;
        return DeletionRequestModel.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> cancelAccountDeletion() async {
    await apiClient.delete('/api/v1/me/deletion-request', requiresAuth: true);
  }
}
