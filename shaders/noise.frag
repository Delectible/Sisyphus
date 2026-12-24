#include <flutter/runtime_effect.glsl>
precision highp float;

// Baked once at start: a 256 x 256 tile of random values, with a border of
// one so it can be sampled smoothly across its edges. Everything else reads
// its noise from here, which is far cheaper than working it out per pixel.
out vec4 fragColor;

float h(vec2 p, float s) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973) + s);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

void main() {
  vec2 c = mod(floor(FlutterFragCoord().xy) - 1.0, 256.0);
  fragColor = vec4(h(c, 0.0), h(c, 0.37), h(c, 0.71), 1.0);
}
