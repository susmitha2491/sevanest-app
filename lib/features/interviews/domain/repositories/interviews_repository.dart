import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';

abstract interface class InterviewsRepository {
  Future<List<InterviewModel>> getInterviews({
    int page = 1,
    int limit = 20,
    String? status,
    String? type,
  });

  Future<InterviewModel?> getInterviewById(String interviewId);

  Future<InterviewModel> acceptInterview(String interviewId);

  Future<InterviewModel> declineInterview(
    String interviewId, {
    required String reason,
  });

  Future<InterviewModel> proposeInterviewSlot(
    String interviewId, {
    required String proposedAt,
    String? note,
  });

  Future<InterviewModel> cancelInterview(
    String interviewId, {
    required String reason,
  });

  Future<List<InterviewModel>> getBookingInterviews(String bookingId);
}
