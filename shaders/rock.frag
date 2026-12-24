#include <flutter/runtime_effect.glsl>
precision highp float;

// A loose stone, baked once per seed: a block cut by random planes.
uniform vec2 uSize;
uniform float uSeed;
uniform vec3 uL;
out vec4 fragColor;

float h11(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5453); }
float h21(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void main() {
  vec2 q = (FlutterFragCoord().xy / uSize - vec2(0.5, 0.66)) * 2.95;
  vec2 rough = vec2(vn(q * 9.0 + uSeed * 7.0), vn(q * 9.0 + 50.0 + uSeed * 3.0)) - 0.5;
  q += rough * 0.05;
  float front = 9.0, backz = -9.0;
  vec3 n = vec3(0.0, 0.0, 1.0);
  for (int i = 0; i < 17; i++) {
    float k = float(i) + uSeed * 31.0;
    float a = h11(k) * 6.2831853, zz = h11(k + 0.5) * 1.7 - 0.75;
    float r = sqrt(max(0.0, 1.0 - zz * zz));
    vec3 pn = vec3(cos(a) * r, sin(a) * r, zz);
    float dist = 0.66 + 0.30 * h11(k + 0.25);
    dist *= mix(1.0, 0.72, abs(pn.y)) * mix(1.0, 1.06, abs(pn.x));
    float along = dist - dot(pn.xy, q);
    if (abs(pn.z) < 0.02) { if (along < 0.0) front = -9.0; continue; }
    float z = along / pn.z;
    if (pn.z > 0.0) { if (z < front) { front = z; n = pn; } }
    else backz = max(backz, z);
  }
  float gap = front - backz;
  // It sits in the ground: cut off flat at the bottom.
  float a = smoothstep(0.0, 0.05, gap) * smoothstep(0.64, 0.58, q.y);
  if (a <= 0.0) { fragColor = vec4(0.0); return; }
  float g1 = vn(q * 7.0 + uSeed * 9.0), g2 = vn(q * 26.0), g3 = vn(q * 70.0);
  n = normalize(n + vec3(g1 - 0.5, vn(q * 7.0 + 30.0) - 0.5, 0.0) * 0.55 + vec3(g2 - 0.5, vn(q * 26.0 + 9.0) - 0.5, 0.0) * 0.45);
  float ndl = max(0.0, dot(n, normalize(uL)));
  float light = 0.20 + 0.92 * ndl + 0.16 * max(0.0, -n.y);
  float tone = 0.72 + 0.26 * g1 + 0.24 * (g2 - 0.5) + 0.22 * (g3 - 0.5);
  float crackle = smoothstep(0.03, 0.0, abs(vn(q * 3.0 + uSeed) - 0.5)) * 0.35;
  light *= mix(1.0, 0.42, smoothstep(0.15, 0.62, q.y));
  float v = sqrt(clamp(light * tone * tone * (1.0 - crackle) * 0.72, 0.0, 1.0));
  fragColor = vec4(vec3(v) * a, a);
}
