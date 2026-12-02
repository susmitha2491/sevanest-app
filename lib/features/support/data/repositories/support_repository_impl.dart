import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return SupportRepositoryImpl(apiClient: apiClient);
});

class SupportRepositoryImpl implements SupportRepository {
  SupportRepositoryImpl({required this.apiClient});

  final ApiClient apiClient;

  static const List<SupportCategoryModel> _defaultCategories = [
    SupportCategoryModel(
      id: '01a11ef1-5797-7741-ba6a-54b7e8b21270',
      code: 'APP_PROBLEM',
      name: 'App Problem',
      description:
          'Help with phone OTP, clock-in errors, calendar sync, or app issues.',
    ),
    SupportCategoryModel(
      id: '01a11ef1-4cd2-76ae-9298-2a7fab49474c',
      code: 'BOOKING_ISSUE',
      name: 'Booking Issue',
      description:
          'Assists with household schedules, scope disputes, or location directions.',
    ),
    SupportCategoryModel(
      id: '01a11ef1-5047-732f-88ba-fdbe9324d54a',
      code: 'PAYMENT_ISSUE',
      name: 'Payment Issue',
      description:
          'Directs your ticket to the payroll and earnings reconciliation desk.',
    ),
    SupportCategoryModel(
      id: '01a11ef1-53f3-716d-a2f9-86f9ec31c76b',
      code: 'WORKER_CONDUCT',
      name: 'Safety & Workplace Conduct',
      description:
          'Report issues regarding workplace behavior, respect, safety, or household conduct.',
    ),
    SupportCategoryModel(
      id: '01a11ef1-5b0b-706d-b455-6cc62e8d8bde',
      code: 'OTHER',
      name: 'Other Assistance',
      description:
          'General questions regarding KYC, badges, or policy clarifications.',
    ),
  ];

  final List<SupportTicketModel> _ticketsCache = [];
  List<SupportCategoryModel>? _categoriesCache;

  void clearCache() {
    _ticketsCache.clear();
  }

  @override
  Future<List<SupportCategoryModel>> getCategories() async {
    if (_categoriesCache != null && _categoriesCache!.isNotEmpty) {
      return _categoriesCache!;
    }
    try {
      final response = await apiClient.get('/api/v1/support/categories');
      if (response is List) {
        final list = response
            .map(
              (item) =>
                  SupportCategoryModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
        if (list.isNotEmpty) {
          _categoriesCache = list;
          return list;
        }
      } else if (response is Map<String, dynamic>) {
        final rawList = response['data'] ?? response['items'];
        if (rawList is List) {
          final list = rawList
              .map(
                (item) =>
                    SupportCategoryModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
          if (list.isNotEmpty) {
            _categoriesCache = list;
            return list;
          }
        }
      }
    } catch (_) {
      // Use standard supported categories if offline
    }
    return _defaultCategories;
  }

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async {
    try {
      final response = await apiClient.get(
        '/api/v1/support/tickets',
        queryParams: statusFilter != null && statusFilter != 'All'
            ? {'status': statusFilter}
            : null,
      );

      if (response != null && response is Map<String, dynamic>) {
        final list =
            response['data'] ?? response['tickets'] ?? response['items'];
        if (list is List) {
          final parsed = list
              .map(
                (item) =>
                    SupportTicketModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
          _ticketsCache
            ..clear()
            ..addAll(parsed);
          return parsed;
        }
      }
    } catch (_) {
      // Fall through to return cached list on network failure
    }

    if (statusFilter == null || statusFilter == 'All') {
      return List.unmodifiable(_ticketsCache);
    }
    return _ticketsCache.where((t) {
      if (statusFilter == 'Pending' || statusFilter == 'Open') {
        return t.status == 'OPEN' || t.status == 'IN_PROGRESS';
      }
      if (statusFilter == 'Resolved') {
        return t.status == 'RESOLVED' || t.status == 'CLOSED';
      }
      return true;
    }).toList();
  }

  @override
  Future<SupportTicketModel?> getTicketById(String id) async {
    try {
      final response = await apiClient.get('/api/v1/support/tickets/$id');
      if (response != null && response is Map<String, dynamic>) {
        final data = response['data'] ?? response;
        return SupportTicketModel.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {
      // Local fallback lookup
    }
    try {
      return _ticketsCache.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  }) async {
    final sanitizedSubject = subject?.trim();
    final hasSubject = sanitizedSubject != null && sanitizedSubject.isNotEmpty;
    final trimmedSubject = hasSubject
        ? (sanitizedSubject.length > 120
              ? sanitizedSubject.substring(0, 120)
              : sanitizedSubject)
        : null;

    // Resolve both categoryId (UUID) and category code for backend compatibility
    String categoryId = category;
    String categoryCode = category;
    final allCats = _categoriesCache ?? _defaultCategories;
    for (final c in allCats) {
      if (c.id == category || c.code == category) {
        categoryId = c.id;
        categoryCode = c.code;
        break;
      }
    }

    final trimmedBooking = bookingReference?.trim();
    final hasValidBookingUuid = DisplayFormatters.isValidUuid(trimmedBooking);

    final payload = <String, dynamic>{
      'categoryId': categoryId,
      'category': categoryCode,
      'description': description.trim(),
      if (trimmedSubject != null && trimmedSubject.isNotEmpty)
        'subject': trimmedSubject,
      if (hasValidBookingUuid) 'bookingId': trimmedBooking,
      if (trimmedBooking != null &&
          trimmedBooking.isNotEmpty &&
          !hasValidBookingUuid)
        'bookingReference': trimmedBooking,
    };

    final response = await apiClient.post(
      '/api/v1/support/tickets',
      body: payload,
    );

    if (response != null && response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      final newTicket = SupportTicketModel.fromJson(
        data as Map<String, dynamic>,
      );
      _ticketsCache.insert(0, newTicket);
      return newTicket;
    }

    throw Exception('Failed to parse response for created support ticket');
  }

  @override
  Future<List<SupportTicketMessageModel>> getTicketMessages(
    String ticketId,
  ) async {
    try {
      final response = await apiClient.get(
        '/api/v1/support/tickets/$ticketId/messages',
      );
      if (response != null && response is Map<String, dynamic>) {
        final rawList =
            response['data'] ?? response['items'] ?? response['messages'];
        if (rawList is List) {
          return rawList
              .map(
                (item) => SupportTicketMessageModel.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList();
        }
      } else if (response is List) {
        return response
            .map(
              (item) => SupportTicketMessageModel.fromJson(
                item as Map<String, dynamic>,
              ),
            )
            .toList();
      }
    } catch (_) {
      // Return empty list on network failure
    }
    return const [];
  }

  @override
  Future<SupportTicketMessageModel> postTicketMessage(
    String ticketId,
    String body,
  ) async {
    final response = await apiClient.post(
      '/api/v1/support/tickets/$ticketId/messages',
      body: {'body': body.trim()},
    );

    if (response != null && response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return SupportTicketMessageModel.fromJson(data as Map<String, dynamic>);
    }

    throw Exception('Failed to post message on support ticket');
  }
}
