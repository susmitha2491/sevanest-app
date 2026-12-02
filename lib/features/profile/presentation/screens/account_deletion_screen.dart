import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

final deletionStatusProvider =
    FutureProvider.autoDispose<DeletionRequestModel?>((ref) async {
      final repo = ref.watch(authRepositoryProvider);
      return repo.getAccountDeletionStatus();
    });

class AccountDeletionScreen extends ConsumerStatefulWidget {
  const AccountDeletionScreen({super.key});

  @override
  ConsumerState<AccountDeletionScreen> createState() =>
      _AccountDeletionScreenState();
}

class _AccountDeletionScreenState extends ConsumerState<AccountDeletionScreen> {
  final _reasonController = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleRequestDeletion() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account (DPDP Notice)'),
        content: const SingleChildScrollView(
          child: Text(
            'Under the Digital Personal Data Protection Act, your personal data will be scheduled for permanent erasure. You have a 30-day grace period during which you can cancel this request.\n\nAre you sure you want to proceed?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep My Account'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Deletion'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isProcessing = true);
      try {
        final repo = ref.read(authRepositoryProvider);
        await repo.requestAccountDeletion(
          reason: _reasonController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account deletion requested successfully.'),
            ),
          );
          ref.invalidate(deletionStatusProvider);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to request deletion: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _handleCancelDeletion() async {
    setState(() => _isProcessing = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.cancelAccountDeletion();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Account deletion cancelled. Your account remains active.',
            ),
          ),
        );
        ref.invalidate(deletionStatusProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to cancel deletion: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deletionAsync = ref.watch(deletionStatusProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Privacy & Account Deletion'),
        elevation: 0,
      ),
      body: Stack(
        children: [
          deletionAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text('Failed to load status: $err'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.refresh(deletionStatusProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: (req) {
              final isPending = req != null && req.isPending;

              return SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                    ResponsiveLayout.horizontalPadding(context),
                  ),
                  child: ResponsiveContentContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isPending) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppColors.error,
                                    ),
                                    SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Deletion Scheduled',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'You requested account deletion on ${req.requestedAt.length > 10 ? req.requestedAt.substring(0, 10) : req.requestedAt}.\nYour personal data and documents will be permanently purged after the 30-day compliance grace period.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: _isProcessing
                                      ? null
                                      : _handleCancelDeletion,
                                  child: const Text('Cancel Deletion Request'),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          const Text(
                            'Delete Your SevaNest Account',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textNavy,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Deleting your account is permanent. If you delete your account:\n'
                            '• Your verified worker profile and badge will be removed.\n'
                            '• Your KYC documents will be purged from secure storage.\n'
                            '• You will forfeit access to booking history and earnings statements.\n'
                            '• Active bookings must be completed or cancelled before deletion.',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Reason for leaving (Optional):',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _reasonController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText:
                                  'Help us improve by telling us why you want to delete your account...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 24),
                          ResponsiveButtonBox(
                            minHeight: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.error,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(64, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _isProcessing
                                  ? null
                                  : _handleRequestDeletion,
                              child: const Text(
                                'Request Account Deletion',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (_isProcessing)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
