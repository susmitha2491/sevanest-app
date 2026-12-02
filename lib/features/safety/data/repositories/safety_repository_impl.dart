import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/safety/data/models/safety_model.dart';
import 'package:sevanest_worker_app/features/safety/domain/repositories/safety_repository.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return SafetyRepositoryImpl(apiClient: apiClient);
});

class SafetyRepositoryImpl implements SafetyRepository {
  final ApiClient apiClient;

  SafetyRepositoryImpl({required this.apiClient});

  @override
  Future<SafetyBlockModel> blockCustomer({
    required String bookingId,
    String? reason,
  }) async {
    final res = await apiClient.post(
      '/api/v1/safety/blocks',
      body: {
        'bookingId': bookingId,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      requiresAuth: true,
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return SafetyBlockModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<List<SafetyBlockModel>> listBlocks() async {
    final res = await apiClient.get(
      '/api/v1/safety/blocks',
      requiresAuth: true,
    );
    if (res is List) {
      return res
          .map((e) => SafetyBlockModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (res is Map<String, dynamic>) {
      final list = res['data'] ?? res['items'] ?? res['blocks'];
      if (list is List) {
        return list
            .map((e) => SafetyBlockModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }
    return const [];
  }

  @override
  Future<void> unblockCustomer(String blockId) async {
    await apiClient.delete(
      '/api/v1/safety/blocks/$blockId',
      requiresAuth: true,
    );
  }

  @override
  Future<SafetyReportModel> reportIncident({
    required String bookingId,
    required String reasonCode,
    String? note,
    bool alsoBlock = false,
  }) async {
    final res = await apiClient.post(
      '/api/v1/safety/reports',
      body: {
        'bookingId': bookingId,
        'reasonCode': reasonCode,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        'alsoBlock': alsoBlock,
      },
      requiresAuth: true,
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return SafetyReportModel.fromJson(data as Map<String, dynamic>);
  }
}
