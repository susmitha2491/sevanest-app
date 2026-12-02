import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/job_requirement_summary_screen.dart';

class JobDetailsLoaderScreen extends ConsumerStatefulWidget {
  const JobDetailsLoaderScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<JobDetailsLoaderScreen> createState() =>
      _JobDetailsLoaderScreenState();
}

class _JobDetailsLoaderScreenState
    extends ConsumerState<JobDetailsLoaderScreen> {
  JobOpportunityModel? _job;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final job = await ref
          .read(jobsRepositoryProvider)
          .getJobDetails(widget.bookingId);
      if (!mounted) return;
      if (job == null) {
        setState(() {
          _isLoading = false;
          _error = 'This booking could not be found.';
        });
      } else {
        setState(() {
          _isLoading = false;
          _job = job;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Failed to load booking details: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    if (!_isLoading && job != null) {
      return JobRequirementSummaryScreen(job: job);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textNavy,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Booking Details',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textHeadline,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: _isLoading
              ? const CircularProgressIndicator(color: AppColors.primary)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _error ?? 'Unable to load booking details.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textBody),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
