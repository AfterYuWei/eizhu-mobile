#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uViewportSize;
uniform vec2 uDockCenter;
uniform vec2 uDockSize;
uniform float uPixelRatio;
uniform sampler2D uBackdrop;
out vec4 fragColor;

void main() {
  vec2 point = FlutterFragCoord().xy;
  // Only use viewport coordinates when the backdrop covers the viewport.
  if (all(lessThan(abs(uSize - uViewportSize), vec2(2.0)))) {
    float radius = 0.5 * uDockSize.y;
    float end = max(0.5 * uDockSize.x - radius, 0.0);
    vec2 local = point - uDockCenter;
    vec2 radial = local - vec2(clamp(local.x, -end, end), 0.0);
    float bevel = smoothstep(0.55, 1.0, length(radial) / radius);
    point -= 0.27 * bevel * radial;
  }

  // Soften detail behind labels with a 3x3 Gaussian kernel.
  vec2 uv = point / uSize;
  vec2 stepSize = 3.5 * uPixelRatio / uSize;
  fragColor = vec4(0.0);
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      float weight = (2.0 - abs(float(x))) * (2.0 - abs(float(y))) / 16.0;
      fragColor += texture(uBackdrop, uv + vec2(x, y) * stepSize) * weight;
    }
  }
}
