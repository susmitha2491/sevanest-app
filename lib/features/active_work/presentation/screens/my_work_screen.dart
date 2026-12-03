import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/confirmed_booking_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';

/// Screen 14: My Work — Current Bookings Screen
/// Matches Figma Screen 14 (Screen14MyWork.tsx)
class MyWorkScreen extends ConsumerStatefulWidget {
  final VoidCallback? onNavigateToJobs;

  const MyWorkScreen({super.key, this.onNavigateToJobs});

  @override
  ConsumerState<MyWorkScreen> createState() => _MyWorkScreenState();
}

class _MyWorkScreenState extends ConsumerState<MyWorkScreen> {
  String _activeFilter = 'All'; // 'All', 'Accepted', 'In Progress', 'Completed'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(workBookingStateProvider.notifier).loadBookings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workBookingStateProvider);
    final notifier = ref.read(workBookingStateProvider.notifier);

    final allBookings = state.bookings;
    final acceptedBookings = allBookings.where((b) => b.isUpcoming).toList();
    final inProgressBookings =
        allBookings.where((b) => b.isInProgress).toList();
    final completedBookings = allBookings
        .where(
          (b) =>
              b.isCompleted ||
              b.isCancelledOrClosed ||
              b.status.toUpperCase() == 'INTERVIEW_TRIAL_COMPLETED',
        )
        .toList();

    final List<WorkBookingModel> visibleBookings;
    if (_activeFilter == 'Accepted') {
      visibleBookings = acceptedBookings;
    } else if (_activeFilter == 'In Progress') {
      visibleBookings = inProgressBookings;
    } else if (_activeFilter == 'Completed') {
      visibleBookings = completedBookings;
    } else {
      visibleBookings = allBookings;
    }

    final ratedBookings =
        allBookings.where((b) => b.monthlyRetainer > 0).toList();
    final distinctBases = ratedBookings
        .map((b) => b.chargeBasis)
        .whereType<ChargeBasis>()
        .toSet();
    final bool hasMixedBases = distinctBases.length > 1;
    final ChargeBasis? singleBasis =
        distinctBases.length == 1 ? distinctBases.first : null;
    final int totalOffer = allBookings.fold(
      0,
      (sum, b) => sum + b.monthlyRetainer,
    );
    final String summaryTitle = hasMixedBases
        ? 'Offer breakdown'
        : (singleBasis == ChargeBasis.monthly
              ? 'Monthly offer total'
              : (singleBasis != null
                    ? '${singleBasis.label} offer total'
                    : 'Offer rate total'));
    final String summaryValue = hasMixedBases
        ? '${allBookings.length} mixed plans'
        : (totalOffer > 0
              ? '₹${totalOffer.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}'
              : '—');

    final String firstShiftStart = allBookings.isNotEmpty
        ? allBookings.first.scheduleTime.split(RegExp(r'[–-]')).first.trim()
        : '—';

    final canPopRoute = ModalRoute.of(context)?.canPop ?? false;
    final isStandalone = widget.onNavigateToJobs == null;

    return PopScope(
      canPop: !isStandalone || canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isStandalone && !canPopRoute) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            RouteNames.home,
            (route) => false,
            arguments: 0,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => notifier.loadBookings(),
            color: AppColors.teal,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Brand & Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (canPopRoute || isStandalone) ...[
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: AppColors.navy,
                                ),
                                onPressed: () {
                                  if (Navigator.of(context).canPop()) {
                                    Navigator.of(context).maybePop();
                                  } else {
                                    Navigator.of(
                                      context,
                                    ).pushNamedAndRemoveUntil(
                                      RouteNames.home,
                                      (route) => false,
                                      arguments: 0,
                                    );
                                  }
                                },
                              ),
                              const SizedBox(width: 4),
                            ],
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              'assets/images/sevanest_icon.png',
                              width: 28,
                              height: 28,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: RichText(
                                text: const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Seva',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Nest',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w400,
                                        color: AppColors.teal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Tab status pill
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: allBookings.isEmpty
                              ? AppColors.surfaceSoft
                              : AppColors.tealTint,
                          borderRadius: BorderRadius.circular(9999),
                          border: Border.all(
                            color: allBookings.isEmpty
                                ? AppColors.lineStrong
                                : AppColors.teal.withAlpha(50),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            allBookings.isEmpty
                                ? 'No accepted jobs'
                                : '${allBookings.length} accepted',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: allBookings.isEmpty
                                  ? AppColors.textMuted
                                  : AppColors.tealInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Eyebrow & Title
                const Text(
                  'WORKER DASHBOARD',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.teal,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'My Work',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 14),

                // Quick Metrics Bar (3 columns in a rounded card)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.lineWarm),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              summaryTitle,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              summaryValue,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.teal,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 36,
                        width: 1,
                        color: AppColors.lineWarm,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              'Accepted jobs',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${allBookings.length}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 36,
                        width: 1,
                        color: AppColors.lineWarm,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              'Shift starts',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              firstShiftStart,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.navy,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Offer amounts are shown for reference and are not payment records.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),

                // Filter Pills Tab List
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.lineWarm),
                  ),
                  child: Row(
                    children: [
                      _buildFilterTab(
                        'All',
                        'All (${allBookings.length})',
                        _activeFilter == 'All',
                      ),
                      _buildFilterTab(
                        'Accepted',
                        'Accepted (${acceptedBookings.length})',
                        _activeFilter == 'Accepted',
                      ),
                      _buildFilterTab(
                        'In Progress',
                        'Active (${inProgressBookings.length})',
                        _activeFilter == 'In Progress',
                      ),
                      _buildFilterTab(
                        'Completed',
                        'Done (${completedBookings.length})',
                        _activeFilter == 'Completed',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Booking Feed or Empty State
                if (state.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(color: AppColors.teal),
                    ),
                  )
                else if (visibleBookings.isEmpty)
                  _buildEmptyState()
                else
                  ...visibleBookings.map((b) => _buildBookingCard(b)),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildFilterTab(String key, String label, bool isSelected) {
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _activeFilter = key);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? AppColors.navy : AppColors.textMuted,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookingCard(WorkBookingModel booking) {
    final bool isCompleted = booking.isCompleted;
    final bool isConfirmed = booking.isConfirmedByHousehold;
    final bool isCancelled = booking.isCancelledOrClosed;
    final String statusUpper = booking.status.toUpperCase();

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
      badgeBg = statusUpper == 'ACTIVE' || statusUpper == 'IN_PROGRESS' || statusUpper == 'WORKING'
          ? AppColors.tealTint
          : AppColors.successLight;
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

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lineWarm),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F3B82),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Reference + Status Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                refDisplay,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: badgeBorderColor),
                  ),
                  child: Text(
                    badgeText,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Role Title
          Text(
            booking.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 3),

          // Customer Name (Verified Household)
          Text(
            '${booking.customerName} (Verified Household)',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),

          // Locality & Distance
          Text(
            '${booking.area} • ${booking.distanceKm > 0 ? '${booking.distanceKm.toStringAsFixed(1)} km' : 'Within cluster'}',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),

          // Service Address Preview Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.lineWarm),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.teal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isConfirmed
                        ? '${booking.area}, Hyderabad (Address authorized)'
                        : 'Full address unlocks once household confirms',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Shift Hours & Accepted Rate Strip
          Divider(height: 1, thickness: 1, color: AppColors.lineWarm),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Shift hours',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.scheduleTime,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isCompleted ? 'Earned amount' : 'Accepted rate',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.formattedRate,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.tealInk,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action Buttons
          if (isCompleted) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed(RouteNames.ratings);
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.lineWarm),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star_rounded, size: 16, color: AppColors.navy),
                    SizedBox(width: 6),
                    Text(
                      'Ratings',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Column(
              children: [
                // Primary Action: Shift Attendance
                SizedBox(
                  width: double.infinity,
                  height: 46,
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
                      backgroundColor: AppColors.navy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.location_on_rounded, size: 16, color: Colors.white),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Proceed to Shift Attendance →',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Secondary Action: View Schedule & Contract Details
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (ctx) => ConfirmedBookingScreen(
                            booking: booking,
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.lineWarm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'View Schedule & Contract Details',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineWarm),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.warm,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.work_outline_rounded,
              size: 26,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _activeFilter == 'Completed'
                ? 'No completed jobs'
                : 'No bookings yet',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _activeFilter == 'Completed'
                ? 'Jobs will appear here only after shift completion is recorded.'
                : 'Accept a job from the Jobs feed and it will appear here with its contract details.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () {
                if (widget.onNavigateToJobs != null) {
                  widget.onNavigateToJobs!();
                } else if (Navigator.of(context).canPop()) {
                  Navigator.of(context).maybePop();
                } else {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    RouteNames.home,
                    (route) => false,
                    arguments: 0,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.tealInk,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Browse Job Requests',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
