#include <flutter/runtime_effect.glsl>
precision highp float;

// The valley floor: grass with the wind running through it, flowers, cloud
// shadows, and a stream carrying the sky.
uniform vec2 uSize;    // 0
uniform float uHor;    // 2
uniform float uT;      // 3
uniform vec3 uFar;     // 4
uniform vec3 uNear;    // 7
uniform vec3 uSunC;    // 10
uniform vec3 uSkyC;    // 13
uniform vec3 uWater;   // 16
uniform vec3 uHazeC;   // 19
uniform float uSunX;   // 22
uniform float uNight;  // 23
uniform vec4 uFire;    // 24 x, y, reach, strength
uniform sampler2D uNoise;
out vec4 fragColor;

vec3 nz(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return texture(uNoise, (mod(i, 256.0) + f + 1.5) / 258.0).rgb;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float w = uSize.x, h = uSize.y;
  float v = clamp((p.y - uHor) / (h - uHor), 0.0, 1.0);
  float z = 1.0 / (v * 1.15 + 0.045);
  vec2 g = vec2((p.x - w * 0.5) / (h * 0.5) * z, z * 1.6);
  // Rolling ground.
  float roll = nz(g * vec2(0.34, 0.5) + 3.0).x * 0.65 + nz(g * vec2(0.9, 1.3)).y * 0.35;
  float rx = nz((g + vec2(0.25, 0.0)) * vec2(0.34, 0.5) + 3.0).x * 0.65 + nz((g + vec2(0.25, 0.0)) * vec2(0.9, 1.3)).y * 0.35;
  float side = (rx - roll) * 4.0 * sign(uSunX - 0.5 + 0.0001);
  // Blades: long upright strokes, bigger the nearer.
  float bs = h * (0.0016 + 0.0075 * v);
  float lean = (nz(vec2(p.x / (h * 0.09) - uT * 0.55, p.y / (h * 0.16))).x - 0.5);
  vec2 bp = vec2((p.x + lean * bs * 4.0) / bs, p.y / (bs * 5.5));
  float blades = nz(bp).x * 0.6 + nz(bp * 2.1 + 17.0).y * 0.4;
  float clump = nz(p / (h * (0.012 + 0.04 * v)) + 5.0).z;
  float wave = smoothstep(0.52, 0.80, nz(vec2(g.x * 0.9 - uT * 0.42, g.y * 1.1 + uT * 0.05)).x);
  float shade = smoothstep(0.30, 0.62, nz(vec2(g.x * 0.22 + uT * 0.02, g.y * 0.22)).y);

  vec3 col = mix(uFar, uNear, smoothstep(0.0, 0.85, v));
  col *= 0.74 + 0.30 * roll + 0.40 * (blades - 0.5) * (0.35 + 0.9 * v) + 0.22 * (clump - 0.5);
  col = mix(col, col * vec3(1.18, 1.12, 0.82), wave * 0.55);
  // Dry patches and flowers.
  col = mix(col, col * vec3(1.20, 1.02, 0.72), smoothstep(0.55, 0.8, nz(g * 1.4 + 30.0).x) * 0.5);
  vec2 fp = p / (h * (0.0040 + 0.0072 * v));
  vec2 fi = floor(fp);
  vec3 fr = texture(uNoise, (mod(fi, 256.0) + 1.5) / 258.0).rgb;
  float field = smoothstep(0.52, 0.72, nz(g * 0.9 + 50.0).z);
  float fd = length(fp - fi - 0.25 - 0.5 * fr.xy);
  float fl = step(0.90 - 0.07 * field, fr.z) * (1.0 - smoothstep(0.16, 0.30, fd));
  vec3 fc = fr.x < 0.4 ? vec3(0.86, 0.26, 0.16) : (fr.x < 0.75 ? vec3(0.97, 0.94, 0.86) : vec3(0.95, 0.76, 0.28));
  col = mix(col, fc, fl * smoothstep(0.02, 0.12, v) * 0.9);
  col *= col;
  vec3 light = uSunC * (0.62 + side * 0.9) * mix(0.55, 1.0, shade) * (0.85 + 0.35 * wave) + uSkyC * 0.55;
  vec3 outc = col * light;

  // The stream.
  float u = pow(clamp((p.y - uHor - h * 0.012) / (h * 0.90 - uHor), 0.0, 1.0), 0.8);
  float cx = w * (0.50 + 0.55 * u) + sin(u * 7.2) * w * 0.07 * (u + 0.25);
  float hw = 1.4 + min(w, h * 0.55) * 0.062 * pow(u, 1.5);
  float wob = (nz(vec2(p.y / (h * 0.012), 4.0)).x - 0.5) * hw * 0.5;
  float sd = abs(p.x - cx + wob) - hw;
  float bank = smoothstep(hw * 0.55 + 2.0, 0.0, sd);
  outc = mix(outc, uFar * uFar * vec3(0.55, 0.42, 0.30) * light, bank * 0.75 * step(0.001, u));
  float inn = smoothstep(1.2, -1.2, sd) * step(0.001, u);
  if (inn > 0.0) {
    float ws = 0.35 + 2.2 * u;
    float r1 = nz(vec2(p.x / (5.0 * ws), p.y / (2.1 * ws) - uT * 1.9)).x;
    float r2 = nz(vec2(p.x / (11.0 * ws) + 4.0, p.y / (3.4 * ws) - uT * 1.2)).y;
    float rip = r1 * 0.55 + r2 * 0.45;
    vec3 wc = mix(uWater * 0.62, mix(uWater, uHazeC, 0.6), smoothstep(0.30, 0.72, rip));
    wc *= mix(0.62, 1.0, smoothstep(0.0, -hw * 0.55, sd));
    wc *= wc;
    float glint = smoothstep(0.70, 0.84, rip) * (0.5 + 0.5 * sin(uT * 2.0 + p.x * 0.2));
    wc += (uSunC * 0.55 + uSkyC * 0.3) * glint;
    float foam = smoothstep(-2.5 - hw * 0.12, 0.0, sd) * smoothstep(0.42, 0.62, r1);
    wc = mix(wc, vec3(0.75) * (uSunC * 0.7 + uSkyC * 0.6), foam * 0.45);
    outc = mix(outc, wc, inn);
  }
  // Firelight on the grass.
  if (uFire.w > 0.0) {
    vec2 fdv = (p - uFire.xy) * vec2(1.0, 2.3) / uFire.z;
    outc += col * vec3(2.6, 1.15, 0.36) * uFire.w * exp(-dot(fdv, fdv) * 2.2);
  }
  outc = sqrt(clamp(outc, 0.0, 1.3));
  outc = mix(outc, uHazeC, (1.0 - smoothstep(0.0, 0.26, v)) * 0.46);
  outc *= 1.0 - 0.34 * smoothstep(0.62, 1.0, v);
  fragColor = vec4(clamp(outc, 0.0, 1.0), 1.0);
}
