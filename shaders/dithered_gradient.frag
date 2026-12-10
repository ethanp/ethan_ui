#version 460 core

#include <flutter/runtime_effect.glsl>

// Linear or radial gradient, dithered. Each channel is rounded down or up at
// random in proportion to its fractional part, so a slow dark gradient
// averages to its true value instead of banding into 8-bit steps.
//
// Uniform order is the order DitheredGradientUniforms.writeTo writes floats.

// Device pixels per logical pixel, so noise varies per device pixel.
uniform float uDevicePixelRatio;
// Gradient geometry in the painted rect's own logical pixels (the rect is
// drawn at the canvas origin, and FlutterFragCoord is a logical position in
// that same space): linear start and end, or radial center (uStart) and
// radius. uIsRadial is 1 for radial, else 0.
uniform vec2 uStart;
uniform vec2 uEnd;
uniform float uRadius;
uniform float uIsRadial;
// Straight-alpha colors (0 to 1) and their stops; unused slots repeat the last.
uniform vec4 uColor0;
uniform vec4 uColor1;
uniform vec4 uColor2;
uniform vec4 uColor3;
uniform vec4 uColor4;
uniform vec4 uColor5;
uniform vec4 uColor6;
uniform vec4 uColor7;
uniform vec4 uStops0;
uniform vec4 uStops1;

out vec4 fragColor;

float noiseAt(vec2 devicePixel, float channel) {
  vec3 p3 = fract(vec3(devicePixel.xyx + channel * 17.0) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float positionAlongGradient(vec2 local) {
  if (uIsRadial > 0.5) {
    return distance(local, uStart) / uRadius;
  }
  vec2 direction = uEnd - uStart;
  float lengthSquared = dot(direction, direction);
  if (lengthSquared == 0.0) return 0.0;
  return clamp(dot(local - uStart, direction) / lengthSquared, 0.0, 1.0);
}

void main() {
  vec2 local = FlutterFragCoord().xy;
  vec2 devicePixel = floor(local * uDevicePixelRatio);
  float along = positionAlongGradient(local);

  float stop0 = uStops0.x;
  float stop1 = uStops0.y;
  float stop2 = uStops0.z;
  float stop3 = uStops0.w;
  float stop4 = uStops1.x;
  float stop5 = uStops1.y;
  float stop6 = uStops1.z;
  float stop7 = uStops1.w;

  // Segment [lower, upper] holding `along`, found without arrays or dynamic
  // indexing so the shader also compiles for SkSL. Starts at the last segment
  // and moves down while the next lower stop still reaches `along`.
  vec4 lowerColor = uColor6;
  vec4 upperColor = uColor7;
  float lowerStop = stop6;
  float upperStop = stop7;
  if (stop6 >= along) {
    lowerColor = uColor5;
    upperColor = uColor6;
    lowerStop = stop5;
    upperStop = stop6;
  }
  if (stop5 >= along) {
    lowerColor = uColor4;
    upperColor = uColor5;
    lowerStop = stop4;
    upperStop = stop5;
  }
  if (stop4 >= along) {
    lowerColor = uColor3;
    upperColor = uColor4;
    lowerStop = stop3;
    upperStop = stop4;
  }
  if (stop3 >= along) {
    lowerColor = uColor2;
    upperColor = uColor3;
    lowerStop = stop2;
    upperStop = stop3;
  }
  if (stop2 >= along) {
    lowerColor = uColor1;
    upperColor = uColor2;
    lowerStop = stop1;
    upperStop = stop2;
  }
  if (stop1 >= along) {
    lowerColor = uColor0;
    upperColor = uColor1;
    lowerStop = stop0;
    upperStop = stop1;
  }
  if (stop0 >= along) {
    lowerColor = uColor0;
    upperColor = uColor0;
    lowerStop = stop0;
    upperStop = stop0;
  }
  float span = upperStop - lowerStop;
  float blend = span <= 0.0 ? 1.0 : clamp((along - lowerStop) / span, 0.0, 1.0);
  vec4 straight = mix(lowerColor, upperColor, blend);

  vec4 premultiplied = vec4(straight.rgb * straight.a, straight.a) * 255.0;
  vec4 noise = vec4(
    noiseAt(devicePixel, 0.0),
    noiseAt(devicePixel, 1.0),
    noiseAt(devicePixel, 2.0),
    noiseAt(devicePixel, 3.0)
  );
  fragColor = clamp(floor(premultiplied + noise), 0.0, 255.0) / 255.0;
}
