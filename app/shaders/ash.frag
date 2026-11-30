#version 460 core

// Ash Dissolve: the snapshot of an expired card is eaten away from the bottom edge upward,
// the way a sheet of paper burns back from its edge.
//
// Along the receding front, and only there:
//   * a hairline of low-saturation terracotta, 1 to 2 dp wide, that
//   * fades at once into charred warm-stone ash (the paper darkens just ahead of it and a
//     soft, grainy fringe of ash trails just behind), and
//   * the card is gone below that: transparent, with no hard cut-out and no glow.
//
// The front is a smooth height field: a straight line rising with progress, bent by four
// octaves of value noise that only depends on the column and on how far the front has come.
// It is never a threshold of a 2D noise field, so there are no islands or pinholes.
// `lib/fx/ash_front.dart` mirrors the constants and the noise below to put the ash slivers
// on this same edge; keep the two in step.
//
// One FragmentShader instance is shared by every dissolve; the painter sets these
// uniforms right before each draw. Flat colors only: no glow, no blur (design-system.md).

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;       // card size in logical pixels
uniform float uProgress;  // 0 = whole card, 1 = gone
uniform float uSeed;      // 0 to 100, varies the wave from card to card
uniform vec3 uAsh;        // charred warm stone
uniform vec3 uEmber;      // the hairline: terracotta, desaturated toward the ash
uniform sampler2D uImage; // the card snapshot

out vec4 fragColor;

const float PI = 3.14159265;
const float START = 0.0;
const float END = 0.80;
const float AMPLITUDE = 16.0;
const float CELL = 52.0;
const float REACH = 12.0;

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
  float sum = 0.0;
  float amp = 0.5;
  float norm = 0.0;
  for (int i = 0; i < 4; i++) {
    sum += amp * valueNoise(p);
    norm += amp;
    p = p * 2.03 + vec2(17.1, 9.2);
    amp *= 0.42;
  }
  return sum / norm;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / uSize;
  vec4 card = texture(uImage, uv);

  // How far the front has come, 0 to 1: half a steady climb, half an ease-in-out sine.
  float t = clamp((uProgress - START) / (END - START), 0.0, 1.0);
  float travel = 0.5 * t + 0.25 * (1.0 - cos(PI * t));

  // The front's height above the card's bottom edge at this column, and this pixel's
  // distance from it: positive is paper, negative is already ash.
  float line = -REACH + travel * (uSize.y + 2.0 * REACH);
  // The wave is flat where the front enters and leaves the card, formed through the middle.
  float ramp = smoothstep(0.0, 0.2, travel) * (1.0 - smoothstep(0.8, 1.0, travel));
  float bend = AMPLITUDE * (fbm(vec2(p.x / CELL, travel * 1.4 + uSeed)) - 0.5) * 2.2 * ramp;
  float d = (uSize.y - p.y) - (line + bend);

  // The ember only lives while the front is on the card: it fades in as the front enters
  // the bottom edge and out as it leaves the top.
  float envelope = smoothstep(0.0, 0.10, travel) * (1.0 - smoothstep(0.90, 1.0, travel));

  // Paper. The edge is anti-aliased over about a pixel, and the paper darkens toward ash in
  // the few dp just ahead of the front.
  float paper = smoothstep(-0.4, 0.8, d);
  float scorch = 1.0 - smoothstep(0.0, 5.0, d);
  vec3 body = mix(card.rgb, uAsh * card.a, 0.45 * scorch * envelope);
  vec4 result = vec4(body, card.a) * paper;

  // The hairline: about 1.5 dp wide, uneven along its length, never fully opaque.
  float grain = valueNoise(p / 3.0 + vec2(uSeed, 0.0));
  float rim = smoothstep(-0.3, 0.5, d) * (1.0 - smoothstep(1.0, 2.0, d));
  float ember = rim * (0.45 + 0.4 * grain) * envelope;
  result.rgb = mix(result.rgb, uEmber * result.a, ember);

  // The ash behind the front: the card's own shape, in charred stone, grainy and soft,
  // fading to nothing within 8 dp. Composited under the paper.
  float behind = smoothstep(0.0, 0.8, -d) * (1.0 - smoothstep(0.0, 8.0, -d));
  float fringe = behind * (0.25 + 0.30 * grain) * card.a * envelope;
  vec3 stone = uAsh * (0.82 + 0.30 * valueNoise(p / 2.0 + vec2(3.1, uSeed)));
  result += vec4(stone * fringe, fringe) * (1.0 - result.a);

  fragColor = result;
}
