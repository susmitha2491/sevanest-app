import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/widgets/attendance_map_template.dart';

/// Screen 16: Shift Attendance & Location Check-In Screen
/// Matches Figma Screen 16 (Screen16Attendance.tsx)
class AttendanceStatusScreen extends ConsumerStatefulWidget {
  final String bookingId;
  final String bookingReference;
  final String customerName;
  final String categoryTitle;
  final String locality;
  final String shiftTiming;

  // Backward-compatible named parameters
  final String? householdName;
  final String? shiftHours;
  final String? area;
  final String? customerAddress;
  final double? latitude;
  final double? longitude;

  const AttendanceStatusScreen({
    super.key,
    this.bookingId = 'bk-7821',
    this.bookingReference = '#BK-7821',
    String? customerName,
    this.categoryTitle = 'Cook / Chef',
    String? locality,
    String? shiftTiming,
    this.householdName,
    this.shiftHours,
    this.area,
    this.customerAddress,
    this.latitude,
    this.longitude,
  })  : customerName = customerName ?? householdName ?? 'Verified Household',
        locality = locality ?? area ?? 'Hyderabad',
        shiftTiming = shiftTiming ?? shiftHours ?? '07:00 AM – 11:00 AM';

  @override
  ConsumerState<AttendanceStatusScreen> createState() =>
      _AttendanceStatusScreenState();
}

class _AttendanceStatusScreenState
    extends ConsumerState<AttendanceStatusScreen> {
  final TextEditingController _notesController = TextEditingController();
  int _shiftSeconds = 0;
  Timer? _shiftTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref
          .read(attendanceStateProvider.notifier)
          .setBookingId(widget.bookingId);
      if (!mounted) return;
      final state = ref.read(attendanceStateProvider);
      if (state.isCheckedIn && !state.isCheckedOut) {
        _syncShiftTimer();
      }
    });
  }

  @override
  void dispose() {
    _shiftTimer?.cancel();
    _notesController.dispose();
    super.dispose();
  }

  void _syncShiftTimer() {
    final checkInAt = ref.read(attendanceStateProvider).checkInAt;
    if (checkInAt != null) {
      final diff = DateTime.now().difference(checkInAt).inSeconds;
      _shiftSeconds = diff > 0 ? diff : 0;
    }
    _startShiftTimer();
  }

  void _startShiftTimer() {
    _shiftTimer?.cancel();
    _shiftTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final checkInAt = ref.read(attendanceStateProvider).checkInAt;
      if (checkInAt != null) {
        final diff = DateTime.now().difference(checkInAt).inSeconds;
        setState(() => _shiftSeconds = diff > 0 ? diff : 0);
      } else {
        setState(() => _shiftSeconds++);
      }
    });
  }

  void _stopShiftTimer() {
    _shiftTimer?.cancel();
  }

  String _formatTimer(int totalSeconds) {
    final hrs = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final mins = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
  }

  String _formatDuration(DateTime start, DateTime end) {
    final diff = end.difference(start);
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    }
    return '${m}m';
  }

  Future<void> _handleCheckIn() async {
    final notifier = ref.read(attendanceStateProvider.notifier);
    final ok = await notifier.checkIn(bookingId: widget.bookingId);
    if (!mounted) return;
    final currentState = ref.read(attendanceStateProvider);
    if (ok) {
      _syncShiftTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentState.actionSuccess ??
                '✓ Checked in successfully at ${currentState.formattedCheckInTime ?? 'now'}.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final err = currentState.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Could not check in. Please retry.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _handleCheckIn,
          ),
        ),
      );
    }
  }

  Future<void> _handleCheckOut() async {
    final notifier = ref.read(attendanceStateProvider.notifier);
    final ok = await notifier.checkOut(bookingId: widget.bookingId);
    if (!mounted) return;
    final currentState = ref.read(attendanceStateProvider);
    if (ok) {
      _stopShiftTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentState.actionSuccess ??
                '✓ Shift completed! Checked out at ${currentState.formattedCheckOutTime ?? 'now'}.',
          ),
          backgroundColor: AppColors.teal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final err = currentState.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Could not check out. Please retry.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _handleCheckOut,
          ),
        ),
      );
    }
  }

  Future<void> _handleGetDirections() async {
    // 1. Resolve actual customer/household address from available booking/attendance data
    String? resolvedAddress = widget.customerAddress?.trim();

    if (resolvedAddress == null || resolvedAddress.isEmpty) {
      try {
        final bookings = ref.read(workBookingStateProvider).bookings;
        final match =
            bookings.where((b) => b.id == widget.bookingId).firstOrNull;
        if (match != null &&
            match.customerAddress != null &&
            match.customerAddress!.trim().isNotEmpty) {
          resolvedAddress = match.customerAddress!.trim();
        }
      } catch (_) {}
    }

    if (resolvedAddress == null || resolvedAddress.isEmpty) {
      if (widget.locality.trim().isNotEmpty &&
          widget.locality.trim().toLowerCase() != 'hyderabad' &&
          widget.locality.trim().toLowerCase() != 'unknown') {
        resolvedAddress = '${widget.locality.trim()}, Hyderabad, Telangana';
      }
    }

    // 2. If customer address is missing or invalid, do not open a fabricated destination
    if (resolvedAddress == null || resolvedAddress.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer address is unavailable'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 3. Construct safe Google Maps URL with encoded parameters
    String mapUrl;
    if (widget.latitude != null && widget.longitude != null) {
      mapUrl =
          'https://www.google.com/maps/dir/?api=1&destination=${widget.latitude},${widget.longitude}&travelmode=driving';
    } else {
      final encodedAddress = Uri.encodeComponent(resolvedAddress);
      mapUrl =
          'https://www.google.com/maps/dir/?api=1&destination=$encodedAddress&travelmode=driving';
    }

    final uri = Uri.parse(mapUrl);

    // 4. Try opening external map application, fallback to browser
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(
          uri,
          mode: LaunchMode.platformDefault,
        );
      }
    } catch (_) {
      try {
        await launchUrl(
          uri,
          mode: LaunchMode.platformDefault,
        );
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open external map navigation.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(attendanceStateProvider);
    final notifier = ref.read(attendanceStateProvider.notifier);

    final bool isCheckedIn = state.isCheckedIn;
    final bool isCheckedOut = state.isCheckedOut;

    // Start timer if checked in and not yet started
    if (isCheckedIn && !isCheckedOut && (_shiftTimer == null || !_shiftTimer!.isActive)) {
      _syncShiftTimer();
    }

    final String refDisplay = DisplayFormatters.formatBookingReference(
      widget.bookingId,
      backendRef: widget.bookingReference,
    );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.navy),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Shift Attendance',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.infoTint,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Text(
              refDisplay,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Shift Booking Context Card
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.lineWarm),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            widget.categoryTitle,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tealTint,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Active Roster',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.tealInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.customerName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                widget.locality,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                widget.shiftTiming,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Dynamic Shift Status / Map / Timer Display
              if (isCheckedOut) ...[
                // CASE: SHIFT COMPLETED FOR TODAY
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.success,
                      width: 1.5,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'SHIFT COMPLETED TODAY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppColors.successStrong,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            children: [
                              const Text(
                                'Check-In',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                state.formattedCheckInTime ?? '—',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            height: 32,
                            width: 1,
                            color: AppColors.lineWarm,
                          ),
                          Column(
                            children: [
                              const Text(
                                'Check-Out',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                state.formattedCheckOutTime ?? '—',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                          if (state.checkInAt != null &&
                              state.checkOutAt != null) ...[
                            Container(
                              height: 32,
                              width: 1,
                              color: AppColors.lineWarm,
                            ),
                            Column(
                              children: [
                                const Text(
                                  'Duration',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatDuration(
                                    state.checkInAt!,
                                    state.checkOutAt!,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.tealInk,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Authoritative timestamps recorded with backend.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else if (isCheckedIn) ...[
                // CASE: SHIFT IN PROGRESS (CHECKED IN, NOT CHECKED OUT)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.teal,
                      width: 1.5,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'SHIFT IN PROGRESS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppColors.successStrong,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _formatTimer(_shiftSeconds),
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navy,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Live Shift Duration',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (state.formattedCheckInTime != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Checked in at ${state.formattedCheckInTime}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                // CASE: NOT CHECKED IN YET
                AttendanceMapTemplate(
                  customerName: widget.customerName,
                  locality: widget.locality,
                  customerAddress: widget.customerAddress,
                  latitude: widget.latitude,
                  longitude: widget.longitude,
                  geofenceRadiusMeters: 45,
                  onGetDirections: _handleGetDirections,
                ),
                const SizedBox(height: 20),
              ],

              // 3. Status Override Pill Tabs (Present / Absent / Leave)
              // Only shown when not checked in
              if (!isCheckedIn && !isCheckedOut) ...[
                const Text(
                  'Attendance Status',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildStatusPill(
                      'PRESENT',
                      'Present',
                      state.selectedStatus == 'PRESENT',
                      notifier,
                    ),
                    const SizedBox(width: 8),
                    _buildStatusPill(
                      'HALF_DAY',
                      'Half Day',
                      state.selectedStatus == 'HALF_DAY',
                      notifier,
                    ),
                    const SizedBox(width: 8),
                    _buildStatusPill(
                      'ON_LEAVE',
                      'On Leave',
                      state.selectedStatus == 'ON_LEAVE',
                      notifier,
                    ),
                  ],
                ),
                if (state.selectedStatus == 'ON_LEAVE' ||
                    state.selectedStatus == 'ABSENT') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    onChanged: notifier.setNotes,
                    decoration: InputDecoration(
                      hintText: 'Enter reason for absence / leave...',
                      hintStyle: const TextStyle(fontSize: 13),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.lineWarm),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: state.isSaving
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final ok = await notifier.saveAttendance(
                                bookingReference: widget.bookingReference,
                              );
                              if (!mounted) return;
                              if (ok) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('✓ Leave recorded.'),
                                    backgroundColor: AppColors.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              } else {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(state.errorMessage ??
                                        'Failed to record leave.'),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                      child: const Text('Record Leave / Absence'),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],

              // 4. Primary Action Buttons (Check-In / Check-Out)
              if (isCheckedOut) ...[
                // CASE: ALREADY CHECKED OUT
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.lineWarm),
                  ),
                  child: const Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: AppColors.success,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Shift Attendance Completed for Today',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (isCheckedIn) ...[
                // CASE: CHECKED IN -> SHOW CHECK-OUT BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    icon: state.isCheckingOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded,
                            size: 20),
                    label: Text(
                      state.isCheckingOut
                          ? 'Checking out...'
                          : 'Complete Shift & Check Out',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.tealInk,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: state.isCheckingOut ? null : _handleCheckOut,
                  ),
                ),
              ] else ...[
                // CASE: NOT CHECKED IN -> SHOW CHECK-IN BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    icon: state.isCheckingIn
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.location_searching_rounded, size: 20),
                    label: Text(
                      state.isCheckingIn
                          ? 'Checking in...'
                          : 'Verify Location & Check-In',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: state.isCheckingIn ? null : _handleCheckIn,
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Emergency / SOS Button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  icon: const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: AppColors.danger,
                  ),
                  label: const Text(
                    'Report Safety Concern or Incident',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.lineWarm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: const Text('Safety & Emergency Help'),
                        content: const Text(
                          'If you feel unsafe or in immediate danger, call local emergency services at 112 immediately. For coordinator assistance, contact SevaNest support.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),

              // 5. Shift History Log Section
              if (state.history.isNotEmpty) ...[
                const Text(
                  'Recent Shift Attendance Records',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.lineWarm),
                  ),
                  child: Column(
                    children: state.history.take(5).map((rec) {
                      final hasIn = rec.formattedCheckInTime != null;
                      final hasOut = rec.formattedCheckOutTime != null;
                      final timingStr = hasIn
                          ? 'In: ${rec.formattedCheckInTime}${hasOut ? ' • Out: ${rec.formattedCheckOutTime}' : ''}'
                          : 'Recorded on ${rec.date.toIso8601String().split('T').first}';

                      return ListTile(
                        dense: true,
                        leading: Icon(
                          rec.status == 'PRESENT'
                              ? Icons.check_circle_rounded
                              : Icons.schedule_rounded,
                          color: rec.status == 'PRESENT'
                              ? AppColors.success
                              : AppColors.warning,
                          size: 18,
                        ),
                        title: Text(
                          rec.status.toDisplayLabel(),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy,
                          ),
                        ),
                        subtitle: Text(
                          timingStr,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          rec.date.toIso8601String().split('T').first,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(
    String key,
    String label,
    bool isSelected,
    AttendanceNotifier notifier,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () => notifier.setStatus(key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.navy : AppColors.lineWarm,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : AppColors.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
