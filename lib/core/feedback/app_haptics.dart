import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

enum HapticStrength { off, normal, strong }

/// Centralized tactile feedback for intentional app interactions.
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
        (value) => value.name == name,
        orElse: () => HapticStrength.strong,
      );
    } catch (_) {
      // Keep the default if preferences are unavailable.
    }
  }

  static Future<void> setStrength(HapticStrength value) async {
    strength.value = value;
    if (value != HapticStrength.off) mediumImpact();
    try {
      await (await SharedPreferences.getInstance()).setString(_key, value.name);
    } catch (_) {
      // The setting still applies for this session.
    }
  }

  static void selection() {
    final now = DateTime.now();
    if (now.difference(_lastTick) < const Duration(milliseconds: 55)) return;
    _lastTick = now;
    _play([0, 35], HapticFeedback.selectionClick);
  }

  static void lightImpact() => _play([0, 45], HapticFeedback.lightImpact);
  static void mediumImpact() => _play([0, 70], HapticFeedback.mediumImpact);
  static void heavyImpact() => _play([0, 110], HapticFeedback.heavyImpact);
  static void success() => _play([0, 40, 80, 90], HapticFeedback.heavyImpact);
  static void error() => _play([0, 80, 60, 80, 60, 120], HapticFeedback.vibrate);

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
        await _safeFallback(fallback);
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
      // Haptics must never interrupt the interaction they accompany.
    }
  }
}
