import 'package:flutter/material.dart';

/// Shared responsive layout helpers for keeping visual spacing, max widths,
/// buttons, and multi-column inputs consistent across compact phones, large
/// phones, tablets, and increased accessibility text scaling.
abstract final class ResponsiveLayout {
  static const double compactWidthBreakpoint = 360.0;
  static const double maxContentWidth = 560.0;

  /// Returns consistent horizontal padding adapted for narrow (`< 360dp`) vs
  /// standard/large screens without shrinking usable form width.
  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 340) return 14.0;
    if (width < compactWidthBreakpoint) return 16.0;
    return 20.0;
  }

  /// Returns `true` when multi-column inputs should stack vertically to avoid
  /// cramping labels/error messages on very narrow widths or large text scales.
  static bool shouldStackColumns(
    BuildContext context, {
    double availableWidth = double.infinity,
    double minTwoColumnWidth = 280.0,
  }) {
    final width = availableWidth.isFinite
        ? availableWidth
        : MediaQuery.sizeOf(context).width;
    final scaledBody = MediaQuery.textScalerOf(context).scale(14.0);
    return width < minTwoColumnWidth || scaledBody >= 20.0;
  }
}

/// Centers content horizontally on wider displays/tablets while preserving
/// natural full-width layout on standard mobile devices.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveLayout.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Full-width button container with a minimum tap height (`minHeight`) that
/// can grow vertically when accessibility text scaling wraps button labels.
class ResponsiveButtonBox extends StatelessWidget {
  const ResponsiveButtonBox({
    super.key,
    required this.child,
    this.minHeight = 50.0,
  });

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: child,
      ),
    );
  }
}

/// Pairs two form widgets in a [Row] at normal scales and stacks them in a
/// [Column] when available width is narrow or system font scale is large.
class ResponsiveFieldPair extends StatelessWidget {
  const ResponsiveFieldPair({
    super.key,
    required this.first,
    required this.second,
    this.firstFlex = 1,
    this.secondFlex = 1,
    this.horizontalSpacing = 12.0,
    this.verticalSpacing = 14.0,
    this.minTwoColumnWidth = 280.0,
  });

  final Widget first;
  final Widget second;
  final int firstFlex;
  final int secondFlex;
  final double horizontalSpacing;
  final double verticalSpacing;
  final double minTwoColumnWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (ResponsiveLayout.shouldStackColumns(
          context,
          availableWidth: constraints.maxWidth,
          minTwoColumnWidth: minTwoColumnWidth,
        )) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              SizedBox(height: verticalSpacing),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: firstFlex, child: first),
            SizedBox(width: horizontalSpacing),
            Expanded(flex: secondFlex, child: second),
          ],
        );
      },
    );
  }
}
