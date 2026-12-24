#include <flutter/runtime_effect.glsl>
precision highp float;

// Rock for a mountain whose outline the canvas cuts out: spurs and gullies
// falling from the summit, a sunlit face and a shaded one, snow on top,
// scrub at the foot, thinning into the haze with distance.
uniform vec2 uSummit;  // 0
uniform float uBase;   // 2
uniform float uFoot;   // 3
uniform float uBack;   // 4
uniform vec3 uL;       // 5  toward the light
uniform vec3 uRock;    // 8
uniform vec3 uSunC;    // 11
uniform vec3 uSkyC;    // 14
uniform vec3 uHazeC;   // 17
uniform float uHaze;   // 20
uniform float uSnow;   // 21
uniform float uGreen;  // 22
uniform float uSeed;   // 23
uniform vec3 uGreenC;  // 24
uniform sampler2D uNoise;
out vec4 fragColor;

vec3 nz(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return texture(uNoise, (mod(i, 256.0) + f + 1.5) / 258.0).rgb;
}
float ridge(float n) { return 1.0 - abs(2.0 * n - 1.0); }

const mat2 turn = mat2(0.80, 0.60, -0.60, 0.80);

// Height of the rock toward us, x and y in mountain heights from the top.
float relief(vec2 p) {
  float down = max(p.y, 0.0);
  vec2 w = nz(p * 4.0 + uSeed).xy - 0.5;
  w += (nz(p * 11.0 + uSeed + 9.0).xy - 0.5) * 0.45;
  // Spurs fan out from the summit and break up on the way down.
  float fan = p.x / (down * 0.70 + 0.16);
  float a = ridge(nz(vec2(fan * 1.9 + w.x * 1.5 + uSeed * 1.7, down * 3.4 + w.y * 1.6)).x);
  float v = a * a * 0.20 * (0.30 + down);
  // Then ever finer rock, each scale sharpest on the ridges of the last.
  vec2 t = p * 6.5 + w * 0.9 + uSeed;
  float amp = 0.074, keep = 0.55 + 0.45 * a;
  for (int i = 0; i < 6; i++) {
    float r = ridge(nz(t).x);
    r *= r;
    v += r * amp * keep;
    keep = clamp(r * 1.5, 0.25, 1.0);
    t = turn * t * 2.07 + 5.3;
    amp *= 0.50;
  }
  return v - abs(p.x) * 0.34;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float H = max(uBase - uSummit.y, 1.0);
  vec2 q = (p - uSummit) / H;
  const float e = 0.0024;
  float h0 = relief(q);
  float hx = relief(q + vec2(e, 0.0)), hy = relief(q + vec2(0.0, e));
  vec3 n = normalize(vec3(-(hx - h0) / e * 0.85, -(hy - h0) / e * 0.85 - 0.32, 1.0));
  float up = 1.0 - q.y; // 1 at the summit, 0 at the foot
  float grain = nz(turn * q * 150.0).z * 0.6 + nz(turn * turn * q * 330.0).x * 0.4;
  float strata = nz(vec2(q.x * 2.4 + 5.0, q.y * 34.0 + q.x * 9.0 + nz(q * 5.0).x * 6.0)).x;
  float stain = nz(q * 6.0 + 3.0).y;
  vec3 col = uRock * (0.74 + 0.24 * strata + 0.18 * stain + 0.30 * (grain - 0.5));
  col = mix(col, col * vec3(1.10, 0.95, 0.80), smoothstep(0.45, 0.75, nz(q * 3.0 + 60.0).z) * 0.6);
  // Pasture and scrub on the gentler, lower ground, thinning as it climbs.
  vec2 gq = turn * q;
  float patchy = nz(gq * 9.0 + 9.0 + uSeed).x * 0.45 + nz(gq * 23.0).y * 0.30 + nz(gq * 61.0).z * 0.25;
  float green = uGreen * smoothstep(0.66, 0.10, up) * smoothstep(0.40, 0.56, patchy + (0.34 - up) * 0.55 + n.y * -0.10);
  float bush = smoothstep(0.56, 0.72, nz(turn * gq * 74.0 + 3.0).x);
  col = mix(col, uGreenC * (0.70 + 0.55 * grain) * mix(1.0, 0.52, bush), green * 0.86);
  // Snow lies where it isn't too steep.
  float line = 0.80 + (nz(q * 7.0 + 2.0 + uSeed).y - 0.5) * 0.24 + (0.75 - n.z) * 0.24;
  float snow = uSnow * smoothstep(line, line + 0.035, up);
  col = mix(col, vec3(0.93, 0.95, 0.99), snow);
  col *= col;

  float ndl = max(0.0, dot(n, uL));
  // Broad light and shade over the whole massif first, detail second.
  float mass = smoothstep(-0.55, 0.55, dot(normalize(vec3(q.x * 1.6 / (0.25 + max(q.y, 0.0)), -0.4, 0.7)), uL));
  float cav = smoothstep(0.02, 0.22, h0 + abs(q.x) * 0.34);
  vec3 light = uSunC * ndl * mix(0.45, 1.25, mass) + uSkyC * (0.42 + 0.35 * cav);
  vec3 outc = col * light * mix(0.62, 1.0, cav);
  outc = sqrt(clamp(outc, 0.0, 1.4));
  // Haze: thicker toward the foot.
  float hz = clamp(uHaze * (0.55 + 0.75 * smoothstep(0.75, 0.0, up)), 0.0, 1.0);
  outc = mix(outc, uHazeC, hz);
  fragColor = vec4(clamp(outc, 0.0, 1.0), 1.0);
}
