#version 460 core

// Ash Dissolve: the snapshot of an expired card erodes away along a threshold-noise
// mask, the last of it turning to flat ash grey, while the particle pool (drawn by the
// painter) lifts off. Flat colors only: no glow, no blur (design-system.md).
//
// One FragmentShader instance is shared by every dissolve; the painter sets these
// uniforms right before each draw.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;       // card size in logical pixels
uniform float uProgress;  // 0 = whole card, 1 = gone
uniform vec3 uAsh;        // the `mist` palette color the card ends as
uniform sampler2D uImage; // the card snapshot

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / uSize;
  vec4 color = texture(uImage, uv);

  // Two octaves of noise at roughly 14 dp, plus a lean so the card burns from the
  // bottom up: ash rises, so the top is the last to go.
  float n = 0.65 * valueNoise(p / 14.0) + 0.35 * valueNoise(p / 5.0 + 11.7);
  float field = clamp(0.8 * n + 0.2 * uv.y, 0.0, 1.0);

  // The threshold sweeps from below zero (nothing gone) to above one (all gone).
  float threshold = uProgress * 1.3 - 0.15;
  float keep = smoothstep(threshold, threshold + 0.07, field);

  // Just behind the eroding edge the card is already ash: it loses its color first.
  float charred = 1.0 - smoothstep(threshold + 0.07, threshold + 0.22, field);
  vec3 rgb = mix(color.rgb, uAsh * color.a, 0.6 * charred);

  fragColor = vec4(rgb, color.a) * keep;
}
