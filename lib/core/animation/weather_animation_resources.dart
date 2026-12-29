import 'dart:ui' as ui;

Future<ui.FragmentProgram>? _weatherShaderProgram;

ui.FragmentProgram? get preloadedWeatherShaderProgram =>
    _weatherShaderProgram == null ? null : _resolvedWeatherShaderProgram;

ui.FragmentProgram? _resolvedWeatherShaderProgram;

Future<ui.FragmentProgram?> preloadWeatherShader() async {
  final existing = _weatherShaderProgram;
  if (existing != null) {
    try {
      return await existing;
    } catch (_) {
      return null;
    }
  }

  final loading = ui.FragmentProgram.fromAsset('shaders/rain.frag');
  _weatherShaderProgram = loading;
  try {
    final program = await loading;
    _resolvedWeatherShaderProgram = program;
    return program;
  } catch (_) {
    _weatherShaderProgram = null;
    _resolvedWeatherShaderProgram = null;
    return null;
  }
}
