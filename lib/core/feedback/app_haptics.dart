import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

enum HapticStrength { off, normal, strong }

/// Centralized tactile feedback for intentional app interactions.
///
/// Android drives the vibrator directly (duration and amplitude); other
/// platforms use Flutter's native haptics.
abstract final class AppHaptics {
  static const _key = 'haptic_strength';
  static final strength = ValueNotifier(HapticStrength.strong);
  static Future<bool>? _hasVibrator;
  static Future<bool>? _hasAmplitude;
  static DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<void> load() async {
    try {
      final name = (await SharedPreferences.getInstance()).getString(_key);
      strength.value = HapticStrength.values.firstWhere(
        (s) => s.name == name,
        orElse: () => HapticStrength.strong,
      );
    } catch (_) {
      // Keep the default.
    }
  }

  static Future<void> setStrength(HapticStrength value) async {
    strength.value = value;
    mediumImpact(); // preview the new strength
    try {
      await (await SharedPreferences.getInstance())
          .setString(_key, value.name);
    } catch (_) {
      // The choice still applies for this session.
    }
  }

  /// Taps, tabs, chips and slider steps.
  static void selection() {
    // Rapid slider steps would otherwise merge into one long buzz.
    final now = DateTime.now();
    if (now.difference(_lastTick) < const Duration(milliseconds: 60)) return;
    _lastTick = now;
    _play([0, 35], HapticFeedback.mediumImpact);
  }

  /// Dismissals and secondary actions.
  static void lightImpact() => _play([0, 45], HapticFeedback.mediumImpact);

  /// Primary actions such as play or reaching the refresh threshold.
  static void mediumImpact() => _play([0, 70], HapticFeedback.heavyImpact);

  /// Important changes such as saving a place.
  static void heavyImpact() => _play([0, 110], HapticFeedback.heavyImpact);

  /// Two rising pulses.
  static void success() =>
      _play([0, 40, 80, 90], HapticFeedback.heavyImpact);

  /// Three hard pulses.
  static void error() =>
      _play([0, 80, 60, 80, 60, 120], HapticFeedback.vibrate);

  /// [pattern] alternates wait and vibrate times in milliseconds.
  static void _play(List<int> pattern, Future<void> Function() fallback) {
    if (strength.value == HapticStrength.off) return;
    unawaited(_run(pattern, fallback));
  }

  static Future<void> _run(
    List<int> pattern,
    Future<void> Function() fallback,
  ) async {
    try {
      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          await (_hasVibrator ??= Vibration.hasVibrator())) {
        final strong = strength.value == HapticStrength.strong;
        final timed = [
          for (var i = 0; i < pattern.length; i++)
            i.isOdd && !strong ? (pattern[i] * 0.6).round() : pattern[i],
        ];
        if (await (_hasAmplitude ??= Vibration.hasAmplitudeControl())) {
          await Vibration.vibrate(
            pattern: timed,
            intensities: [
              for (var i = 0; i < timed.length; i++)
                i.isOdd ? (strong ? 255 : 170) : 0,
            ],
          );
        } else {
          await Vibration.vibrate(pattern: timed);
        }
      } else {
        await fallback();
      }
    } catch (_) {
      // Haptics must never interrupt the interaction they accompany.
    }
  }
}
