import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/safety/data/models/safety_model.dart';
import 'package:sevanest_worker_app/features/safety/data/repositories/safety_repository_impl.dart';

final blockedUsersProvider = FutureProvider.autoDispose<List<SafetyBlockModel>>(
  (ref) async {
    final repo = ref.watch(safetyRepositoryProvider);
    return repo.listBlocks();
  },
);

class SafetyBlockedUsersScreen extends ConsumerStatefulWidget {
  const SafetyBlockedUsersScreen({super.key});

  @override
  ConsumerState<SafetyBlockedUsersScreen> createState() =>
      _SafetyBlockedUsersScreenState();
}

class _SafetyBlockedUsersScreenState
    extends ConsumerState<SafetyBlockedUsersScreen> {
  static const int _maxDetailedNoteLength = 500;
  String? _unblockingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(workBookingStateProvider).bookings.isEmpty) {
        ref.read(workBookingStateProvider.notifier).loadBookings();
      }
    });
  }

  Future<void> _handleUnblock(SafetyBlockModel block) async {
    setState(() => _unblockingId = block.id);
    try {
      final repo = ref.read(safetyRepositoryProvider);
      await repo.unblockCustomer(block.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Customer unblocked.')));
        ref.invalidate(blockedUsersProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(PhoneNumberUtils.sanitizeErrorMessage(e.toString())),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _unblockingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocksAsync = ref.watch(blockedUsersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Safety & Blocked Customers'),
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(blockedUsersProvider),
        child: blocksAsync.when(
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
                Text('Failed to load safety blocks: $err'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(blockedUsersProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (blocks) {
            if (blocks.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.shield_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No blocked customers',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      'If you block an abusive customer or household, their profile will be listed here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: blocks.length,
              separatorBuilder: (_, index) => const SizedBox(height: 12),
              itemBuilder: (ctx, idx) {
                final block = blocks[idx];
                final isUnblocking = _unblockingId == block.id;

                return Card(
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFEE2E2),
                      child: Icon(Icons.block, color: AppColors.error),
                    ),
                    title: Text(
                      'Block #${block.id.length > 8 ? block.id.substring(0, 8) : block.id}',
                    ),
                    subtitle: Text(
                      'Blocked on: ${block.createdAt.length > 10 ? block.createdAt.substring(0, 10) : block.createdAt}',
                    ),
                    trailing: TextButton(
                      onPressed: isUnblocking
                          ? null
                          : () => _handleUnblock(block),
                      child: isUnblocking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Unblock'),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.error,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.shield_rounded, size: 20),
        label: const Text(
          'Report Incident / Block',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: () => _showReportDialog(context),
      ),
    );
  }

  Future<void> _showReportDialog(BuildContext context) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => const _ReportIncidentDialog(),
    );
    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Incident reported. Coordinator alerted immediately.'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      ref.invalidate(blockedUsersProvider);
    }
  }
}

class _ReportIncidentDialog extends ConsumerStatefulWidget {
  const _ReportIncidentDialog();

  @override
  ConsumerState<_ReportIncidentDialog> createState() =>
      _ReportIncidentDialogState();
}

class _ReportIncidentDialogState extends ConsumerState<_ReportIncidentDialog> {
  static const int _maxDetailedNoteLength =
      _SafetyBlockedUsersScreenState._maxDetailedNoteLength;

  late final TextEditingController _bookingIdController;
  late final TextEditingController _noteController;
  String _reasonCode = 'HARASSMENT';
  bool _alsoBlock = false;
  String? _bookingIdError;
  String? _noteError;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _bookingIdController = TextEditingController();
    _noteController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(workBookingStateProvider).bookings.isEmpty) {
        ref.read(workBookingStateProvider.notifier).loadBookings();
      }
    });
  }

  @override
  void dispose() {
    _bookingIdController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bId = _bookingIdController.text.trim();
    final noteText = _noteController.text.trim();

    String? nextBookingErr;
    String? nextNoteErr;
    String? resolvedBookingUuid;

    if (noteText.isEmpty) {
      nextNoteErr = 'Please enter a detailed note describing the incident.';
    } else if (_noteController.text.length > _maxDetailedNoteLength) {
      nextNoteErr =
          'Detailed note cannot exceed $_maxDetailedNoteLength characters.';
    }

    if (bId.isEmpty) {
      nextBookingErr = 'Please enter the booking reference / ID.';
    } else if (!DisplayFormatters.isValidBookingReferenceFormat(bId)) {
      nextBookingErr =
          'Enter a valid Booking Reference (e.g. BK-01A1CE19) from your bookings.';
    } else {
      var currentBookings = ref.read(workBookingStateProvider).bookings;
      if (currentBookings.isEmpty) {
        await ref.read(workBookingStateProvider.notifier).loadBookings();
        currentBookings = ref.read(workBookingStateProvider).bookings;
      }
      resolvedBookingUuid =
          DisplayFormatters.resolveBookingUuid<WorkBookingModel>(
            bId,
            currentBookings,
            (b) => b.id,
            (b) => b.referenceId,
          );
      if (resolvedBookingUuid == null) {
        nextBookingErr =
            'Booking Reference ID was not found in your bookings.';
      }
    }

    if (!mounted) return;

    if (nextBookingErr != null ||
        nextNoteErr != null ||
        resolvedBookingUuid == null) {
      setState(() {
        _bookingIdError = nextBookingErr;
        _noteError = nextNoteErr;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final repo = ref.read(safetyRepositoryProvider);
      await repo.reportIncident(
        bookingId: resolvedBookingUuid,
        reasonCode: _reasonCode,
        note: noteText,
        alsoBlock: _alsoBlock,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submitError = PhoneNumberUtils.sanitizeErrorMessage(e.toString());
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(workBookingStateProvider).bookings;
    final noteLength = _noteController.text.length;
    final isNoteOverLimit = noteLength > _maxDetailedNoteLength;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      title: Row(
        children: [
          const Icon(Icons.shield_outlined, color: AppColors.error),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Report Safety Incident',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            key: const Key('closeSafetyReportButton'),
            tooltip: 'Close',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textMuted,
              size: 22,
            ),
            onPressed: _isSubmitting
                ? null
                : () => Navigator.of(context).maybePop(false),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your safety is our priority. Incidents are escalated directly to the Trust & Safety desk.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFDAD6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _submitError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF93000A),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Booking Reference / ID',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textNavy,
                    ),
                  ),
                  TextSpan(
                    text: ' *',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('reportBookingIdField'),
              controller: _bookingIdController,
              decoration: InputDecoration(
                hintText: 'e.g. BK-01A1CE19',
                border: const OutlineInputBorder(),
                errorText: _bookingIdError,
                errorMaxLines: 2,
              ),
              onChanged: (_) {
                if (_bookingIdError != null || _submitError != null) {
                  setState(() {
                    _bookingIdError = null;
                    _submitError = null;
                  });
                }
              },
            ),
            if (bookings.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: bookings.take(4).map((b) {
                  final code = DisplayFormatters.formatBookingReference(
                    b.id,
                    backendRef: b.referenceId,
                  );
                  return ActionChip(
                    label: Text(
                      code.replaceFirst('#', ''),
                      style: const TextStyle(fontSize: 11),
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _bookingIdController.text = code.replaceFirst(
                                '#',
                                '',
                              );
                              _bookingIdError = null;
                              _submitError = null;
                            });
                          },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Incident Category',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textNavy,
                    ),
                  ),
                  TextSpan(
                    text: ' *',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _reasonCode,
              isExpanded: true,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                  value: 'HARASSMENT',
                  child: Text('Verbal / Workplace Harassment'),
                ),
                DropdownMenuItem(
                  value: 'SAFETY_CONCERN',
                  child: Text('Unsafe Household Conditions'),
                ),
                DropdownMenuItem(
                  value: 'MISCONDUCT',
                  child: Text('Workplace Misconduct'),
                ),
                DropdownMenuItem(
                  value: 'THEFT',
                  child: Text('Theft / Property Dispute'),
                ),
                DropdownMenuItem(
                  value: 'FRAUD',
                  child: Text('Scope / Retainer Dispute'),
                ),
                DropdownMenuItem(
                  value: 'NO_SHOW',
                  child: Text('No-Show / Lockout'),
                ),
                DropdownMenuItem(
                  value: 'OTHER',
                  child: Text('Other Safety Concern'),
                ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (val) {
                      if (val != null) {
                        setState(() => _reasonCode = val);
                      }
                    },
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Detailed Note',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textNavy,
                          ),
                        ),
                        TextSpan(
                          text: ' *',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$noteLength / $_maxDetailedNoteLength',
                  key: const Key('reportDetailedNoteCounter'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isNoteOverLimit
                        ? AppColors.error
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('reportDetailedNoteField'),
              controller: _noteController,
              maxLines: 3,
              maxLength: _maxDetailedNoteLength,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              decoration: InputDecoration(
                counterText: '',
                hintText:
                    'Describe what occurred to assist our investigation...',
                border: const OutlineInputBorder(),
                errorText: _noteError,
                errorMaxLines: 2,
              ),
              onChanged: (val) {
                final over = val.length > _maxDetailedNoteLength;
                setState(() {
                  _noteError = over
                      ? 'Detailed note cannot exceed $_maxDetailedNoteLength characters.'
                      : null;
                });
              },
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              key: const Key('blockCustomerCheckbox'),
              contentPadding: EdgeInsets.zero,
              value: _alsoBlock,
              activeColor: AppColors.error,
              title: const Text(
                'Block this Customer Permanently',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              onChanged: _isSubmitting
                  ? null
                  : (val) {
                      setState(() => _alsoBlock = val ?? false);
                    },
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  key: const Key('cancelSafetyReportButton'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textNavy,
                    side: BorderSide(color: Colors.grey.shade400),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context, false),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Cancel',
                      maxLines: 1,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 44,
                child: ElevatedButton(
                  key: const Key('submitSafetyReportButton'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Submit Report',
                            maxLines: 1,
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
