#version 460 core

// GFX-52: a filter for ImageFilter.shader. It takes the color out of what is under it, by
// uAmount. The engine sets the first vec2 to the size of the picture it filters and the first
// sampler to that picture.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uAmount;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  vec4 color = texture(uTexture, uv);
  float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
  fragColor = vec4(mix(color.rgb, vec3(gray), uAmount), color.a);
}
