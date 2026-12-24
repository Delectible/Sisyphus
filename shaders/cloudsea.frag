#include <flutter/runtime_effect.glsl>
precision highp float;

// A sea of cloud seen from above, lit by a low sun beyond it.
uniform vec2 uSize;    // 0
uniform float uHor;    // 2
uniform float uT;      // 3
uniform float uFocal;  // 4
uniform vec2 uSun;     // 5
uniform vec3 uSunC;    // 7
uniform vec3 uTop;     // 10 sky overhead
uniform vec3 uHazeC;   // 13
uniform vec3 uShade;   // 16
uniform sampler2D uNoise;
out vec4 fragColor;

vec3 nz(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return texture(uNoise, (mod(i, 256.0) + f + 1.5) / 258.0).rgb;
}
const mat2 turn = mat2(0.80, 0.60, -0.60, 0.80);
const float tall = 0.60;

// Heaps: round on top, creased where they meet.
float heap(float n) { return min(abs(2.0 * n - 1.0) * 1.5, 1.0); }
float swell(vec2 p) {
  p += vec2(uT * 0.025, uT * 0.040);
  float a = nz(p * 0.55).x, b = heap(nz(turn * p * 1.10 + 7.0).y), c = heap(nz(turn * p * 2.7 + 11.0).z);
  return a * a * (3.0 - 2.0 * a) * 0.50 + b * 0.32 + c * 0.18;
}
float puffs(vec2 p) {
  p += vec2(uT * 0.025, uT * 0.040);
  vec2 q = turn * p * 5.2 + uT * 0.015;
  return heap(nz(q).z) * 0.50 + heap(nz(turn * q * 2.1 + 3.0).x) * 0.31 + heap(nz(q * 4.6).y) * 0.19;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float dy = p.y - uHor;
  vec3 far = uHazeC;
  if (dy < 0.5) { fragColor = vec4(0.0); return; }
  vec3 rd = vec3((p.x - uSun.x) / uFocal, -dy / uFocal, 1.0);
  float t0 = (1.0 - tall) / -rd.y, t1 = 1.0 / -rd.y;
  t1 = min(t1, t0 + 9.0);
  float dt = (t1 - t0) / 15.0, t = t0, last = t0;
  for (int i = 0; i < 15; i++) {
    vec3 s = rd * t;
    if (1.0 + s.y < tall * swell(s.xz)) break;
    last = t;
    t += dt;
  }
  for (int i = 0; i < 4; i++) {
    float m = (last + t) * 0.5;
    vec3 s = rd * m;
    if (1.0 + s.y < tall * swell(s.xz)) t = m; else last = m;
  }
  vec3 s = rd * t;
  float near_ = exp(-t * 0.16);
  float e = 0.035 + t * 0.012;
  float h = swell(s.xz) + puffs(s.xz) * 0.36 * near_;
  float hx = swell(s.xz + vec2(e, 0.0)) + puffs(s.xz + vec2(e, 0.0)) * 0.36 * near_;
  float hz = swell(s.xz + vec2(0.0, e)) + puffs(s.xz + vec2(0.0, e)) * 0.36 * near_;
  vec3 n = normalize(vec3(-(hx - h) / e * tall, 1.0, -(hz - h) / e * tall));
  vec3 L = normalize(vec3(0.0, 0.34, 1.0));
  float ndl = clamp(dot(n, L) * 0.75 + 0.25, 0.0, 1.0);
  float crest = smoothstep(0.30, 0.95, h);
  vec3 col = mix(uShade * 0.62, uShade, crest);
  col += uTop * 0.35 * n.y * crest;
  float path = exp(-abs(p.x - uSun.x) / uFocal * 1.7);
  col += uSunC * ndl * ndl * (0.16 + 0.84 * crest) * (0.42 + 0.72 * path);
  // Light coming through the thin crests.
  col += uSunC * vec3(1.0, 0.62, 0.42) * smoothstep(0.62, 1.05, h) * path * 0.34;
  col = mix(col, far, 1.0 - exp(-max(t - 1.2, 0.0) * 0.17));
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * smoothstep(0.5, 2.5, dy);
}
