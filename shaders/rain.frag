#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uProgress;
uniform float uWind;
uniform float uIntensity;
uniform vec4 uColor;

out vec4 fragColor;

float hash(float n) {
  return fract(sin(n * 127.1) * 43758.5453);
}

float rainLayer(
  vec2 position,
  float columnWidth,
  float period,
  float streakLength,
  float cycles,
  float seed,
  float opacity
) {
  vec2 p = position;
  p.x -= uWind * p.y;

  float column = floor(p.x / columnWidth);
  float randomValue = hash(column + seed);
  float y = mod(
    p.y - uProgress * cycles * period + randomValue * period,
    period
  );
  float centerX =
      (column + 0.2 + 0.6 * hash(column + seed + 7.0)) * columnWidth;

  float line = 1.0 - smoothstep(0.2, 1.1, abs(p.x - centerX));
  float tail = smoothstep(0.0, streakLength, y) * step(y, streakLength);
  float visible = step(hash(column + seed + 3.0), uIntensity);
  return line * tail * visible * opacity;
}

void main() {
  vec2 position = clamp(FlutterFragCoord().xy, vec2(0.0), uSize);
  float rain = 0.0;

  rain += rainLayer(position, 23.0, 260.0, 34.0, 24.0, 1.0, 0.90);
  rain += rainLayer(position, 17.0, 200.0, 24.0, 22.0, 41.0, 0.58);
  rain += rainLayer(position, 11.0, 150.0, 14.0, 20.0, 83.0, 0.34);

  float alpha = clamp(rain, 0.0, 1.0) * uColor.a;
  fragColor = vec4(uColor.rgb * alpha, alpha);
}
