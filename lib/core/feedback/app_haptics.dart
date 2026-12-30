import 'package:flutter/services.dart';

/// Small, centralized haptic vocabulary for intentional app interactions.
///
/// Material controls already provide their platform-standard tap feedback.
/// Use these methods for custom gestures and state changes that need explicit
/// feedback, rather than layering extra vibration onto every InkWell tap.
abstract final class AppHaptics {
  /// A subtle confirmation for changing a selection or navigating a carousel.
  static void selection() {
    HapticFeedback.selectionClick();
  }

  /// A light physical response for dismissing or opening a meaningful surface.
  static void lightImpact() {
    HapticFeedback.lightImpact();
  }

  /// A stronger threshold response, such as arming pull-to-refresh.
  static void mediumImpact() {
    HapticFeedback.mediumImpact();
  }
}
