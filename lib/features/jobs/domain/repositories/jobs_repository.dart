import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';

abstract interface class JobsRepository {
  Future<List<JobOpportunityModel>> getOpportunities();

  Future<JobOpportunityModel?> getJobDetails(String jobId);

  Future<JobOpportunityModel> acceptJob(String jobId);

  Future<void> declineJob(String jobId, {String? reason});
}
