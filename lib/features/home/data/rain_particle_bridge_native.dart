import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Android FFI adapter for Rust-computed precipitation particles.
/// Flutter remains responsible for animation timing and drawing.
class RainParticleBridge {
  factory RainParticleBridge() {
    if (!Platform.isAndroid) return RainParticleBridge._disabled();
    try {
      final library = DynamicLibrary.open('libpasos_weather_sim.so');
      final compute = library.lookupFunction<_NativeCompute, _DartCompute>(
        'pasos_rain_particles',
      );
      final buffer = calloc<Float>(_floatCapacity);
      return RainParticleBridge._(compute, buffer);
    } catch (_) {
      // A missing native library must never prevent the weather scene loading.
      return RainParticleBridge._disabled();
    }
  }

  RainParticleBridge._(this._compute, Pointer<Float>? buffer)
      : _buffer = buffer,
        _view = buffer == null ? null : buffer.asTypedList(_floatCapacity);

  RainParticleBridge._disabled()
      : _compute = null,
        _buffer = null,
        _view = null;

  static const int _particleCount = 60;
  static const int _stride = 5;
  static const int _floatCapacity = _particleCount * _stride;

  final _DartCompute? _compute;
  final Pointer<Float>? _buffer;
  final Float32List? _view;

  Float32List? compute({
    required double progress,
    required double centerX,
    required double centerY,
    required double windSideways,
    required double opacity,
    required double nearSpeed,
    required double farSpeed,
    required double stormMultiplier,
    required int particleCount,
  }) {
    final compute = _compute;
    final buffer = _buffer;
    final view = _view;
    if (compute == null || buffer == null || view == null) return null;
    final written = compute(
      progress, centerX, centerY, windSideways, opacity,
      nearSpeed, farSpeed, stormMultiplier, particleCount, buffer, _floatCapacity,
    );
    if (written != particleCount * 2) return null;
    return view.buffer.asFloat32List(view.offsetInBytes, written * _stride);
  }

  void dispose() {
    final buffer = _buffer;
    if (buffer != null) calloc.free(buffer);
  }
}

typedef _NativeCompute = IntPtr Function(
  Float, Float, Float, Float, Float, Float, Float, Float,
  IntPtr, Pointer<Float>, IntPtr,
);
typedef _DartCompute = int Function(
  double, double, double, double, double, double, double, double,
  int, Pointer<Float>, int,
);
