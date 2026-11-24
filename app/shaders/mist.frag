#version 460 core

// Mists of Forgetfulness: a slow, quiet haze that gathers at the margins of a decayed
// card and thins to almost nothing under the text (design-system.md, GR-05).
//
// One FragmentShader instance is shared by every card. The painter sets these uniforms
// right before each card's draw call, so nothing here depends on per-card shader state.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;          // card size in logical pixels
uniform float uTime;         // seconds from the shared AmbientClock (0 when reduced)
uniform float uIntensity;    // 0 = crisp, 1 = fully misted (Decay.mistIntensity)
uniform vec3 uColor;         // the `mist` palette color
uniform float uCenterAlpha;  // veil under the text, capped at 4% (Decay.maxVeilAlpha)
uniform float uMarginAlpha;  // veil in the margins and corners, which hold no text
uniform float uMargin;       // width of the margin band in logical pixels
uniform vec3 uLantern;       // xy = pointer in card space, z = radius (<= 0 when off)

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

  // Distance to the nearest edge: 0 on the border, large in the middle.
  float edge = min(min(p.x, uSize.x - p.x), min(p.y, uSize.y - p.y));
  // 1 in the outer margin, fading to 0 where the text starts.
  float margin = 1.0 - smoothstep(uMargin * 0.25, uMargin, edge);

  // Two octaves of drifting noise, so the haze breathes instead of sitting still.
  vec2 q = p / 46.0 + vec2(uTime * 0.018, -uTime * 0.012);
  float n = 0.6 * valueNoise(q) + 0.4 * valueNoise(q * 2.3 + 7.1);
  float haze = 0.62 + 0.38 * n;

  float alpha = uIntensity * mix(uCenterAlpha, uMarginAlpha, margin) * haze;

  // The lantern clears the mist under the pointer.
  if (uLantern.z > 0.0) {
    float d = distance(p, uLantern.xy);
    alpha *= smoothstep(uLantern.z * 0.35, uLantern.z, d);
  }

  fragColor = vec4(uColor * alpha, alpha);
}
