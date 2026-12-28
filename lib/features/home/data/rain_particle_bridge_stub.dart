import 'dart:typed_data';

/// No native FFI on Web or unsupported platforms; painter uses its Dart path.
class RainParticleBridge {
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
  }) => null;

  void dispose() {}
}
