#include <flutter/runtime_effect.glsl>
precision highp float;

// The mountainside underfoot: a worn track running up to the ridge, rubble
// and thin grass either side, passing beneath as you climb.
uniform vec2 uSize;    // 0
uniform float uHor;    // 2  the horizon's y
uniform float uFoot;   // 3  y where z = 1
uniform float uUnit;   // 4  pixels per world unit at z = 1
uniform float uRidge;  // 5  z of the ridge
uniform float uWalk;   // 6
uniform vec3 uL;       // 7
uniform vec3 uEarth;   // 10
uniform vec3 uTrack;   // 13
uniform vec3 uGrass;   // 16
uniform vec3 uSunC;    // 19
uniform vec3 uSkyC;    // 22
uniform vec3 uHazeC;   // 25
uniform vec4 uShadow;  // 28 the stone's: x, y, half width, half height
uniform float uT;      // 32
uniform float uWet;    // 33
uniform vec3 uHide;    // 34 nothing shows in here (the stone stands before it)
uniform sampler2D uNoise;
out vec4 fragColor;

vec3 nz(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return texture(uNoise, (mod(i, 256.0) + f + 1.5) / 258.0).rgb;
}
// Whatever would come to nothing is left out all through this program: it
// runs for most of the screen, every frame.
float track(vec2 w) {
  float off = abs(w.x);
  if (off > 2.25) return 0.0;
  if (off < 0.45) return 1.0;
  float bend = (nz(vec2(w.y * 0.055, 3.0)).x - 0.5) * 0.5;
  float half_ = 1.25 + (nz(vec2(w.y * 0.23, 9.0)).y - 0.5) * 0.35 + (nz(w * 3.1).z - 0.5) * 0.35;
  return smoothstep(half_ + 0.35, half_ - 0.15, abs(w.x - bend));
}
// Pebbles: x their height, y a tint.
vec2 stones(vec2 p, float dens) {
  vec2 i = floor(p), f = p - i;
  vec3 r = texture(uNoise, (mod(i, 256.0) + 1.5) / 258.0).rgb;
  float on = step(1.0 - dens, r.z);
  vec2 c = 0.3 + 0.4 * r.xy;
  float R = 0.07 + 0.19 * pow(fract(r.z * 29.0), 1.6);
  vec2 d = f - c;
  d = vec2(d.x * (0.85 + 0.5 * r.y) + d.y * (r.x - 0.5) * 0.7, d.y * (1.35 + r.x * 0.5));
  return vec2(on * sqrt(max(0.0, R * R - dot(d, d))), r.x);
}
float height(vec2 w, float fine, float tr) {
  float v = nz(w * 1.3).x * 0.30 + nz(w * 3.3 + 5.0).y * 0.16;
  float d = nz(w * 9.0).z * 0.09;
  if (fine > 0.0) d += (nz(w * 23.0 + 3.0).x * 0.05 + nz(w.yx * 57.0).y * 0.022) * fine;
  v += d * mix(1.4, 0.7, tr);
  // Two shallow ruts where the stone has always rolled.
  if (tr > 0.0) v -= tr * 0.10 * exp(-w.x * w.x * 2.25);
  return v;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 hid = p - uHide.xy;
  if (dot(hid, hid) < uHide.z * uHide.z) { fragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
  float dy = max(p.y - uHor, 0.6);
  float z = (uFoot - uHor) / dy;
  vec2 w = vec2((p.x - uSize.x * 0.5) / uUnit * z, (z + uWalk) * 3.0);
  // The ground's edge against the sky is a rough one.
  if (z > uRidge * 0.98) {
    float lip = z + (nz(vec2(p.x / uUnit * 7.0, 2.0)).x - 0.5) * uRidge * 0.16;
    if (lip > uRidge * 1.07) { fragColor = vec4(0.0); return; }
  }
  float fine = smoothstep(9.0, 2.0, z), mid = smoothstep(20.0, 6.0, z);
  float tr = track(w);
  float e = 0.012 + 0.010 * z;
  float h0 = height(w, fine, tr);
  float gx = (height(w + vec2(e, 0.0), fine, tr) - h0) / e, gz = (height(w + vec2(0.0, e), fine, tr) - h0) / e;
  vec2 s1 = vec2(0.0), s2 = vec2(0.0);
  if (fine > 0.0) s2 = stones(w * 15.0 + 7.0, 0.45);
  float peb = 0.0;
  if (mid > 0.0) {
    float dens = mix(0.30, 0.13, tr);
    s1 = stones(w * 6.0, dens);
    vec2 s1x = stones((w + vec2(e, 0.0)) * 6.0, dens), s1z = stones((w + vec2(0.0, e)) * 6.0, dens);
    peb = smoothstep(0.0, 0.05, s1.x) * mid;
    gx += (s1x.x - s1.x) / e * 0.55 * mid;
    gz += (s1z.x - s1.x) / e * 0.55 * mid;
  }
  // x right, y toward the viewer's down, z out of the slope.
  vec3 n = normalize(vec3(-gx * 0.85, gz * 0.85, 1.25));
  vec3 L = normalize(vec3(uL.x, uL.y * 0.9, abs(uL.z) * 0.6 + 0.35));

  float blot = nz(w * 0.8 + 20.0).x, grit = nz(w * 31.0).y * 0.6 + nz(w.yx * 83.0).z * 0.4;
  vec3 col = mix(uEarth, uTrack, tr);
  col *= 0.80 + 0.34 * blot + 0.22 * (grit - 0.5) * (0.4 + fine);
  // Thin grass on the untrodden ground.
  if (tr < 1.0) {
    float gr = (1.0 - tr) * smoothstep(0.40, 0.66, nz(w * 1.1 + 40.0).y * 0.7 + nz(w * 6.0).x * 0.3);
    if (gr > 0.0) {
      float blade = nz(vec2(w.x * 46.0, w.y * 11.0)).x;
      col = mix(col, uGrass * (0.62 + 0.75 * blade), gr * 0.8);
    }
  }
  col = mix(col, mix(uTrack, vec3(0.62), 0.35) * (0.65 + 0.6 * s1.y), peb * 0.85);
  col *= 1.0 - 0.18 * smoothstep(0.0, 0.06, s2.x) * fine + 0.10 * s2.y * fine * step(0.001, s2.x);
  col *= col;

  float ndl = max(0.0, dot(n, L));
  // Cloud shadows sliding over the hillside.
  float cloud = smoothstep(0.35, 0.62, nz(vec2(w.x * 0.10 + uT * 0.03, w.y * 0.05)).x);
  vec3 light = uSunC * ndl * mix(0.62, 1.0, cloud) + uSkyC * (0.42 + 0.35 * h0);
  // The stone's shadow: dark where it touches, soft further out.
  vec2 sd = (p - uShadow.xy) / uShadow.zw;
  float cast_ = exp(-dot(sd, sd) * 1.15);
  float touch = exp(-dot(sd * vec2(1.7, 2.1), sd * vec2(1.7, 2.1)) * 1.3);
  light *= 1.0 - 0.66 * cast_;
  light *= 1.0 - 0.75 * touch;
  vec3 outc = col * light;
  // Rain on the track.
  if (uWet > 0.0) {
    float gl = pow(max(0.0, dot(reflect(vec3(0.0, 0.0, -1.0), n), L)), 18.0);
    outc += uWet * (uSkyC * 0.12 * smoothstep(0.50, 0.85, nz(w * 1.1 + 8.0).x) + uSunC * gl * 0.07) * (1.0 - cast_);
  }
  outc = sqrt(clamp(outc, 0.0, 1.3));
  float hz = smoothstep(2.2, 30.0, z);
  outc = mix(outc, uHazeC, hz * 0.62);
  fragColor = vec4(clamp(outc, 0.0, 1.0), 1.0);
}
