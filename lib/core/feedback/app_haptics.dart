import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Centralized tactile feedback for intentional app interactions.
///
/// Android uses the device vibrator directly, checking hardware capabilities
/// before selecting an amplitude. Other platforms use Flutter's native
/// haptic mapping so the operating system can choose the appropriate effect.
abstract final class AppHaptics {
  static Future<bool>? _androidHasVibrator;
  static Future<bool>? _androidHasAmplitudeControl;

  /// A distinct but brief tick for selections, tabs, and card taps.
  static void selection() {
    _dispatch(
      duration: 28,
      amplitude: 190,
      fallback: HapticFeedback.selectionClick,
    );
  }

  /// A noticeable soft tap for dismissals and secondary interactions.
  static void lightImpact() {
    _dispatch(
      duration: 38,
      amplitude: 220,
      fallback: HapticFeedback.lightImpact,
    );
  }

  /// A firm confirmation for threshold actions such as pull-to-refresh.
  static void mediumImpact() {
    _dispatch(
      duration: 52,
      amplitude: 245,
      fallback: HapticFeedback.mediumImpact,
    );
  }

  static void _dispatch({
    required int duration,
    required int amplitude,
    required Future<void> Function() fallback,
  }) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_androidPulse(
        duration: duration,
        amplitude: amplitude,
        fallback: fallback,
      ));
    } else {
      unawaited(_safeFallback(fallback));
    }
  }

  static Future<void> _androidPulse({
    required int duration,
    required int amplitude,
    required Future<void> Function() fallback,
  }) async {
    try {
      // Cache capability checks so every tap can vibrate immediately without
      // repeating platform-channel capability queries.
      final hasVibrator =
          await (_androidHasVibrator ??= Vibration.hasVibrator());
      if (!hasVibrator) {
        await _safeFallback(fallback);
        return;
      }

      final hasAmplitudeControl = await (_androidHasAmplitudeControl ??=
          Vibration.hasAmplitudeControl());

      if (hasAmplitudeControl) {
        await Vibration.vibrate(
          duration: duration,
          amplitude: amplitude,
        );
      } else {
        // Older/basic vibration motors cannot scale amplitude. Use a
        // duration-only pulse instead of relying on unsupported intensity.
        await Vibration.vibrate(duration: duration);
      }
    } catch (_) {
      await _safeFallback(fallback);
    }
  }

  static Future<void> _safeFallback(
    Future<void> Function() fallback,
  ) async {
    try {
      await fallback();
    } catch (_) {
      // Haptic feedback must never interrupt the interaction it accompanies.
    }
  }
}
