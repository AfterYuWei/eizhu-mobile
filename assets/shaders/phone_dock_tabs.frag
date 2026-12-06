#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uTabSize;
uniform vec4 uLens;
uniform float uLift;
uniform sampler2D uTabs;
out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 logical = uv * uTabSize;
  vec2 local = logical - uLens.xy;
  float radius = 0.5 * uLens.w;
  float straight = max(0.0, 0.5 * uLens.z - radius);
  vec2 radial = local - vec2(clamp(local.x, -straight, straight), 0.0);
  float depth = radius - length(radial);
  if (depth <= 0.0) {
    fragColor = texture(uTabs, uv);
    return;
  }

  // Magnify toward the middle and bend along the rim. Taper the displacement
  // to zero at the outline, where this image meets the untouched tab row.
  float coverage = smoothstep(0.0, 2.0, depth);
  float shoulder = 1.0 - smoothstep(2.0, 16.0, depth);
  vec2 normal = radial / max(length(radial), 1.0);
  vec2 shift = -0.19 * local + 5.0 * shoulder * normal;
  vec2 sampleUv = (logical + shift * coverage * uLift) / uTabSize;
  fragColor = texture(uTabs, sampleUv);
}
