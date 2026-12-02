import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';

/// OpenStreetMap-inspired static map preview template for Shift Attendance.
///
/// Features:
/// - Cartographic vector map rendering with roads, green spaces, waterways, and street labels
/// - Prominent Customer Household location pin with callout badge
/// - Distinct Worker Verified Location marker within the geofence perimeter
/// - Attribution label reflecting OpenStreetMap cartographic design
/// - Clear "Get Directions" action button directly below the map
class AttendanceMapTemplate extends StatelessWidget {
  final String customerName;
  final String locality;
  final String? customerAddress;
  final double? latitude;
  final double? longitude;
  final bool isVerified;
  final int geofenceRadiusMeters;
  final VoidCallback onGetDirections;

  const AttendanceMapTemplate({
    super.key,
    required this.customerName,
    required this.locality,
    this.customerAddress,
    this.latitude,
    this.longitude,
    this.isVerified = true,
    this.geofenceRadiusMeters = 45,
    required this.onGetDirections,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Radar Dot + Geofence Status Header
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'WITHIN GEOFENCE (${geofenceRadiusMeters}M) • READY',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppColors.tealInk,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppColors.tealTint,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 11, color: AppColors.tealInk),
                    SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        'Perimeter Verified',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.tealInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2. OpenStreetMap-inspired Cartographic Canvas
          Container(
            height: 190,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.lineWarm),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  // Layer A: Procedural OSM Cartography
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _OsmCartographyPainter(),
                    ),
                  ),

                  // Layer B: Subtle Asset Map Texture Overlay
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.18,
                      child: Image.asset(
                        'assets/address/map-preview-2x.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),

                  // Layer C: Geofence Translucent Boundary around customer pin
                  Positioned(
                    right: 48,
                    top: 36,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.teal.withValues(alpha: 0.12),
                        border: Border.all(
                          color: AppColors.teal.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                  // Layer D: Customer Household Destination Marker
                  Positioned(
                    right: 76,
                    top: 48,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Callout Bubble
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x22000000),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Text(
                            locality.isNotEmpty ? locality : 'Household Client',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        // Pointer triangle
                        CustomPaint(
                          size: const Size(8, 4),
                          painter: _TrianglePointerPainter(color: AppColors.navy),
                        ),
                        const SizedBox(height: 1),
                        // Pin Icon
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 5,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.home_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Layer E: Worker Verified Location Dot (Blue GPS dot)
                  Positioned(
                    left: 72,
                    top: 110,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF1A73E8).withValues(alpha: 0.25),
                          ),
                          child: Center(
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF1A73E8),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFF1A73E8), width: 0.8),
                          ),
                          child: const Text(
                            'You (Verified)',
                            style: TextStyle(
                              color: Color(0xFF1A73E8),
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Layer F: Scale Bar & Attribution Badges
                  Positioned(
                    left: 8,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.straighten_rounded, size: 10, color: AppColors.textMuted),
                          SizedBox(width: 3),
                          Text(
                            '100 m',
                            style: TextStyle(fontSize: 8.5, color: AppColors.textMuted, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    right: 8,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        '© OpenStreetMap style preview',
                        style: TextStyle(
                          fontSize: 8,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 3. Location Verification Explanation Note
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_outlined,
                size: 15,
                color: AppColors.tealInk,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Service household perimeter verified. Check in below or tap Get Directions for external Google Maps navigation.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textBody,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Get Directions Action Button
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: onGetDirections,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.navy, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.directions_rounded,
                    size: 18,
                    color: AppColors.navy,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Get Directions',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws an OpenStreetMap-inspired cartography background:
/// - Light cream base tiles
/// - Soft green park polygons with borders
/// - Curving canal / blue waterway
/// - Primary arterial roads with warm amber fills
/// - Secondary residential grid streets with crisp white fills
/// - Subtle street names
class _OsmCartographyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Base land use canvas (OSM light warm cream)
    final basePaint = Paint()..color = const Color(0xFFF2EFE9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), basePaint);

    // 2. Green Space / Parks (OSM #D0E8CA)
    final parkPaint = Paint()
      ..color = const Color(0xFFD0E8CA)
      ..style = PaintingStyle.fill;
    final parkBorderPaint = Paint()
      ..color = const Color(0xFFB5DDAE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Park 1 (Top right corner)
    final park1 = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.58, 8, size.width * 0.38, 52),
      const Radius.circular(8),
    );
    canvas.drawRRect(park1, parkPaint);
    canvas.drawRRect(park1, parkBorderPaint);

    // Park 2 (Bottom left area)
    final park2 = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, size.height * 0.52, size.width * 0.32, 60),
      const Radius.circular(8),
    );
    canvas.drawRRect(park2, parkPaint);
    canvas.drawRRect(park2, parkBorderPaint);

    // 3. Waterway / Canal (OSM #B5D0D0)
    final waterPaint = Paint()
      ..color = const Color(0xFFB8E2F2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final waterPath = Path();
    waterPath.moveTo(-10, size.height * 0.28);
    waterPath.quadraticBezierTo(
      size.width * 0.35,
      size.height * 0.38,
      size.width * 0.52,
      -10,
    );
    canvas.drawPath(waterPath, waterPaint);

    // 4. Secondary Street Casings (D3D3D3)
    final casingPaint = Paint()
      ..color = const Color(0xFFD6D6D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.square;

    // 5. Secondary Street Fills (Pure white)
    final streetFillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.square;

    // Street 1: Vertical road left
    final vRoad1 = Path()
      ..moveTo(size.width * 0.28, 0)
      ..lineTo(size.width * 0.28, size.height);
    canvas.drawPath(vRoad1, casingPaint);
    canvas.drawPath(vRoad1, streetFillPaint);

    // Street 2: Horizontal road middle
    final hRoad1 = Path()
      ..moveTo(0, size.height * 0.62)
      ..lineTo(size.width, size.height * 0.62);
    canvas.drawPath(hRoad1, casingPaint);
    canvas.drawPath(hRoad1, streetFillPaint);

    // Street 3: Vertical road right
    final vRoad2 = Path()
      ..moveTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.72, size.height);
    canvas.drawPath(vRoad2, casingPaint);
    canvas.drawPath(vRoad2, streetFillPaint);

    // Street 4: Diagonal cross-street
    final crossRoad = Path()
      ..moveTo(size.width * 0.15, size.height)
      ..lineTo(size.width * 0.85, 0);
    canvas.drawPath(crossRoad, casingPaint);
    canvas.drawPath(crossRoad, streetFillPaint);

    // 6. Primary Arterial Road (OSM warm amber / orange)
    final primaryCasing = Paint()
      ..color = const Color(0xFFDDA470)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final primaryFill = Paint()
      ..color = const Color(0xFFFCE7A4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;

    final mainArtery = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.44,
        size.width,
        size.height * 0.24,
      );
    canvas.drawPath(mainArtery, primaryCasing);
    canvas.drawPath(mainArtery, primaryFill);

    // 7. Subtle Cartographic Street Name Text
    _drawStreetLabel(canvas, 'Main Arterial Rd', size.width * 0.08, size.height * 0.36, -0.05);
    _drawStreetLabel(canvas, 'Cross Street 2', size.width * 0.30, size.height * 0.78, 1.57);
    _drawStreetLabel(canvas, 'Park Avenue', size.width * 0.60, size.height * 0.64, 0.0);
    _drawParkLabel(canvas, 'Jubilee Park', size.width * 0.68, 28);
  }

  void _drawStreetLabel(Canvas canvas, String text, double x, double y, double rotation) {
    canvas.save();
    canvas.translate(x, y);
    if (rotation != 0) canvas.rotate(rotation);

    final textSpan = TextSpan(
      text: text,
      style: const TextStyle(
        color: Color(0xFF787878),
        fontSize: 8.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  void _drawParkLabel(Canvas canvas, String text, double x, double y) {
    final textSpan = TextSpan(
      text: text,
      style: const TextStyle(
        color: Color(0xFF4C7B47),
        fontSize: 8.5,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.3,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TrianglePointerPainter extends CustomPainter {
  final Color color;

  _TrianglePointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
