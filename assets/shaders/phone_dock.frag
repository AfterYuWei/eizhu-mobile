#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uViewportSize;
uniform vec4 uDock;
uniform vec4 uLens;
uniform float uPixelRatio;
uniform float uLift;
uniform float uDark;
uniform sampler2D uBackdrop;
out vec4 fragColor;

vec2 capsuleNormal(vec2 point, vec4 capsule) {
  vec2 local = point - capsule.xy;
  float straight = max(0.5 * (capsule.z - capsule.w), 0.0);
  return local - vec2(clamp(local.x, -straight, straight), 0.0);
}

void main() {
  vec2 point = FlutterFragCoord().xy;
  float edgeLight = 0.0;
  float radius = 2.6;
  float saturation = 1.0;

  if (all(lessThan(abs(uSize - uViewportSize), vec2(2.0)))) {
    vec2 radial = capsuleNormal(point, uDock);
    float depth = (0.5 * uDock.w - length(radial)) / uPixelRatio;
    float bevel = 1.0 - smoothstep(0.0, 20.0, depth);
    vec2 normal = radial / max(length(radial), 1.0);
    vec2 displacement = -normal * bevel * bevel * 21.0;
    saturation += 0.54 * bevel;
    edgeLight = (1.0 - smoothstep(0.0, 5.0, max(depth, 0.0)))
        * (0.065 - 0.15 * min(normal.y, 0.0));

    if (uLift > 0.01) {
      vec2 lensRadial = capsuleNormal(point, uLens);
      float lensDepth = (0.5 * uLens.w - length(lensRadial)) / uPixelRatio;
      if (lensDepth > -0.75) {
        vec2 lensNormal = lensRadial / max(length(lensRadial), 1.0);
        float lensBevel = 1.0 - smoothstep(0.0, 12.0, lensDepth);
        displacement = mix(
          displacement,
          lensNormal * lensBevel * 17.0 - 0.11 * (point - uLens.xy) / uPixelRatio,
          uLift
        );
        radius = mix(radius, 1.35, uLift);
        edgeLight += uLift * lensBevel * (0.04 + 0.14 * abs(lensNormal.y));
      }
    }
    point += displacement * uPixelRatio;
  }

  vec2 uv = point / uSize;
  vec2 stepSize = radius * uPixelRatio / uSize;
  vec4 color = vec4(0.0);
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      float weight = (2.0 - abs(float(x))) * (2.0 - abs(float(y))) / 16.0;
      color += texture(uBackdrop, uv + vec2(x, y) * stepSize) * weight;
    }
  }

  float luminance = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));
  vec3 glass = mix(vec3(luminance), color.rgb, saturation);
  glass = mix(glass, vec3(color.a), edgeLight * mix(0.72, 0.46, uDark));
  fragColor = vec4(clamp(glass, vec3(0.0), vec3(color.a)), color.a);
}
