import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/data/repositories/interviews_repository_impl.dart';

final interviewsListProvider = FutureProvider.autoDispose<List<InterviewModel>>(
  (ref) async {
    final repository = ref.watch(interviewsRepositoryProvider);
    return repository.getInterviews();
  },
);
