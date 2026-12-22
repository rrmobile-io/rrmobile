#version 460 core

// GFX-52: fills a box with bands of two colors. The bands move with uTime.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform vec4 uColorA;
uniform vec4 uColorB;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float wave = 0.5 + 0.5 * sin(uv.x * 18.85 + uv.y * 4.0 + uTime);
  fragColor = mix(uColorA, uColorB, wave);
}
