import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';

abstract class SupportRepository {
  Future<List<SupportCategoryModel>> getCategories();
  Future<List<SupportTicketModel>> getTickets({String? statusFilter});
  Future<SupportTicketModel?> getTicketById(String id);
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  });
  Future<List<SupportTicketMessageModel>> getTicketMessages(String ticketId);
  Future<SupportTicketMessageModel> postTicketMessage(
    String ticketId,
    String body,
  );
}
