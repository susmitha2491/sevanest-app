import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';

/// Screen 15: Booking Details & Schedule Screen
/// Matches Figma Screen 15 (Screen15ConfirmedBooking.tsx)
class ConfirmedBookingScreen extends ConsumerWidget {
  final WorkBookingModel booking;

  const ConfirmedBookingScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isCompleted = booking.isCompleted;
    final bool isConfirmed = booking.isConfirmedByHousehold;
    final bool isCancelled = booking.isCancelledOrClosed;

    final Color badgeBg;
    final Color badgeTextColor;
    final Color badgeBorderColor;
    final String badgeText;

    if (isCancelled) {
      badgeBg = AppColors.dangerTint;
      badgeTextColor = AppColors.dangerStrong;
      badgeBorderColor = AppColors.danger.withAlpha(60);
      badgeText = booking.displayStatusLabel;
    } else if (isCompleted) {
      badgeBg = AppColors.successLight;
      badgeTextColor = AppColors.successStrong;
      badgeBorderColor = AppColors.success.withAlpha(60);
      badgeText = booking.displayStatusLabel;
    } else if (isConfirmed) {
      badgeBg = AppColors.successLight;
      badgeTextColor = AppColors.successStrong;
      badgeBorderColor = AppColors.success.withAlpha(60);
      badgeText = booking.displayStatusLabel;
    } else {
      badgeBg = AppColors.warningLight;
      badgeTextColor = AppColors.warningStrong;
      badgeBorderColor = AppColors.warning.withAlpha(60);
      badgeText = booking.displayStatusLabel;
    }

    final String refDisplay = DisplayFormatters.formatBookingReference(
      booking.id,
      backendRef: booking.referenceId,
    );

    final attendanceState = ref.watch(attendanceStateProvider);
    final bookingAttendance = attendanceState.history
        .where((r) => r.bookingId == booking.id)
        .firstOrNull;
    final bool isCheckedIn = bookingAttendance?.isCheckedIn ?? false;
    final bool isCheckedOut = bookingAttendance?.isCheckedOut ?? false;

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
          'Booking schedule',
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
              color: badgeBg,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: badgeBorderColor),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: badgeTextColor,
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
              // CONTRACT SUMMARY CARD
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                refDisplay,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                booking.title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                booking.customerName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isConfirmed
                                    ? 'Household agreement confirmed • Full service address authorized'
                                    : isCancelled
                                        ? 'Booking cancelled • Access revoked'
                                        : 'Accepted by you • Awaiting household confirmation',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              booking.monthlyRetainer > 0
                                  ? '₹${booking.monthlyRetainer}'
                                  : 'Not specified',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppColors.tealInk,
                              ),
                            ),
                            if (booking.monthlyRetainer > 0)
                              Text(
                                booking.rateLongUnit,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Schedule & Commute Info Box
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.lineWarm),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Recurring days',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                booking.dateDescription,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Shift time',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                booking.scheduleTime,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Commute',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                '${booking.distanceKm > 0 ? '${booking.distanceKm.toStringAsFixed(1)} km' : 'Nearby'} • ${booking.area}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // LOCATION & VISIT DETAILS SECTION
              const Text(
                'Location & Visit Details',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.lineWarm),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.infoTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.home_work_outlined,
                            size: 18,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${booking.area}, Hyderabad',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isConfirmed
                                    ? 'Ayyappa Society, Main Road, Hyderabad 500081'
                                    : 'Street & House Number hidden until confirmation',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isConfirmed
                                      ? AppColors.textBody
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Map View Box
                    Container(
                      height: 130,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.lineWarm),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.map_outlined,
                              size: 28,
                              color: AppColors.teal,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isConfirmed
                                  ? 'Map authorized for ${booking.area}'
                                  : 'Map locked until household confirmation',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Contact Customer Button
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.phone_outlined, size: 16),
                        label: Text('Contact ${booking.customerName}'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navy,
                          side: const BorderSide(color: AppColors.lineWarm),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Masked contact channel active for ${booking.customerName}',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ATTENDANCE CHECK-IN CTA
              if (isConfirmed) ...[
                if (isCheckedOut) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.success.withAlpha(60)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 16, color: AppColors.successStrong),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Shift completed today (${bookingAttendance?.formattedCheckInTime ?? '—'} – ${bookingAttendance?.formattedCheckOutTime ?? '—'})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.successStrong,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (isCheckedIn) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.tealTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.teal.withAlpha(60)),
                    ),
                    child: Row(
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
                        Expanded(
                          child: Text(
                            'Shift in progress • Checked in at ${bookingAttendance?.formattedCheckInTime ?? 'today'}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.tealInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (ctx) => AttendanceStatusScreen(
                            bookingId: booking.id,
                            bookingReference: booking.referenceId,
                            customerName: booking.customerName,
                            categoryTitle: booking.title,
                            locality: booking.area,
                            shiftTiming: booking.scheduleTime,
                            customerAddress: booking.customerAddress,
                            latitude: booking.latitude,
                            longitude: booking.longitude,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isCheckedIn && !isCheckedOut
                          ? AppColors.tealInk
                          : AppColors.navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isCheckedOut
                              ? 'View Shift Summary & History'
                              : isCheckedIn
                                  ? 'Complete Shift / Check Out'
                                  : 'Proceed to Shift Attendance',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ] else if (isCancelled) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.dangerTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.danger.withAlpha(50)),
                  ),
                  child: const Center(
                    child: Text(
                      'Attendance is disabled for cancelled bookings.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.dangerStrong,
                      ),
                    ),
                  ),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lineWarm,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Attendance Locked (Awaiting Confirmation)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'Shift check-in and full address unlock once the household confirms.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Need Assistance Support Link Button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton.icon(
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    size: 16,
                    color: AppColors.tealInk,
                  ),
                  label: const Text(
                    'Need assistance with this schedule?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.tealInk,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushNamed(RouteNames.support);
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
