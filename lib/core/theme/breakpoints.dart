import 'package:flutter/widgets.dart';

/// Width below which the shell switches from a permanent sidebar to a Drawer.
/// The prototype itself is desktop-fixed (no mobile mode); this responsive
/// breakpoint is a deliberate enhancement, not a parity requirement.
const double kSidebarBreakpoint = 1000;

/// Matches the prototype's own `@media (max-width:1200px)` grid-collapse and
/// `@media (max-width:1000px)` form-grid collapse thresholds in styles.css.
const double kGridCollapseWide = 1200;
const double kFormGridCollapse = 1000;

/// Hard floor below which any responsive grid collapses to a single column,
/// regardless of the caller's requested column counts — real phone widths
/// the desktop-only source was never designed to fit.
const double kPhoneBreakpoint = 640;

/// Below this a tablet layout is used (two-column forms collapse, header
/// actions move under the title, tighter page gutters).
const double kTabletBreakpoint = 900;

/// Screen-class helpers for layout decisions -- read the full window width
/// (MediaQuery), not the local constraints.
extension ScreenSize on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  bool get isPhone => screenWidth < kPhoneBreakpoint;
  bool get isTablet => screenWidth >= kPhoneBreakpoint && screenWidth < kTabletBreakpoint;
  bool get isCompact => screenWidth < kTabletBreakpoint;
}
