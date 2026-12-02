import 'package:sevanest_worker_app/features/safety/data/models/safety_model.dart';

abstract interface class SafetyRepository {
  Future<SafetyBlockModel> blockCustomer({
    required String bookingId,
    String? reason,
  });

  Future<List<SafetyBlockModel>> listBlocks();

  Future<void> unblockCustomer(String blockId);

  Future<SafetyReportModel> reportIncident({
    required String bookingId,
    required String reasonCode,
    String? note,
    bool alsoBlock = false,
  });
}
