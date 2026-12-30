import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Centralized tactile feedback for intentional app interactions.
///
/// Android uses the device vibrator directly so feedback is not dependent on
/// Flutter's more subtle view-level haptic mapping. Other platforms retain
/// Flutter's native haptic implementation.
abstract final class AppHaptics {
  static void selection() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_androidPulse(14, 85, HapticFeedback.selectionClick));
    } else {
      HapticFeedback.selectionClick();
    }
  }

  static void lightImpact() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_androidPulse(20, 115, HapticFeedback.lightImpact));
    } else {
      HapticFeedback.lightImpact();
    }
  }

  static void mediumImpact() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_androidPulse(28, 155, HapticFeedback.mediumImpact));
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  static Future<void> _androidPulse(
    int duration,
    int amplitude,
    Future<void> Function() fallback,
  ) async {
    try {
      await Vibration.vibrate(duration: duration, amplitude: amplitude);
    } catch (_) {
      try {
        await fallback();
      } catch (_) {
        // Haptics must never interrupt the interaction they accompany.
      }
    }
  }
}
