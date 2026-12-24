#include <flutter/runtime_effect.glsl>
precision highp float;

// Sisyphus's right hand and forearm from behind, sculpted from simple
// solids melted together and lit. Baked once for each hand (uSide -1 is the
// left one: the same hand mirrored, under the same light).
uniform vec2 uSize;
uniform float uSide;
uniform vec3 uL;
out vec4 fragColor;

float h31(vec3 p) {
  p = fract(p * vec3(0.1031, 0.1030, 0.0973));
  p += dot(p, p.yzx + 33.33);
  return fract((p.x + p.y) * p.z);
}
float vn(vec3 p) {
  vec3 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  i += 57.0;
  return mix(
    mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
    mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x),
        mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float smin(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.0) / k;
  return min(a, b) - h * h * k * 0.25;
}
// A limb between two points, ra thick at a and rb at b.
float cone(vec3 p, vec3 a, vec3 b, float ra, float rb) {
  vec3 pa = p - a, ba = b - a;
  float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * t) - mix(ra, rb, t);
}
// One finger: three bones, bent over the stone, plumper at the pads.
float finger(vec3 p, vec3 a, float ang, float len, float r) {
  vec2 dir = vec2(sin(ang), cos(ang));
  vec3 b = a + vec3(dir * len * 0.44, 0.035);
  vec3 c = b + vec3(dir * len * 0.31, -0.035);
  vec3 e = c + vec3(dir * len * 0.24, -0.075);
  float d = cone(p, a, b, r * 1.13, r * 0.98);
  d = smin(d, cone(p, b, c, r * 0.99, r * 0.92), 0.03);
  d = smin(d, cone(p, c, e, r * 0.92, r * 0.80), 0.03);
  d = smin(d, length(p - b) - r * 1.015, 0.04);
  return d;
}
float hand(vec3 p) {
  // The back of the hand: broad at the knuckles, narrow at the wrist.
  float t = clamp((p.y + 0.02) / 0.50, 0.0, 1.0);
  vec3 b = p - vec3(mix(0.0, -0.005, t), 0.25, -0.01 + 0.03 * t);
  vec3 half_ = vec3(mix(0.095, 0.175, smoothstep(0.0, 0.8, t)), 0.225, 0.030);
  vec3 q = abs(b) - half_;
  float d = length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - 0.055;
  // Knuckles, and the tendons running up to them.
  float k = 0.055;
  d = smin(d, length((p - vec3(-0.162, 0.475, 0.052)) * vec3(1.0, 0.8, 1.2)) - 0.056, k);
  d = smin(d, length((p - vec3(-0.052, 0.510, 0.062)) * vec3(1.0, 0.8, 1.2)) - 0.060, k);
  d = smin(d, length((p - vec3(0.058, 0.490, 0.055)) * vec3(1.0, 0.8, 1.2)) - 0.056, k);
  d = smin(d, length((p - vec3(0.155, 0.435, 0.036)) * vec3(1.0, 0.8, 1.2)) - 0.050, k);
  d = smin(d, cone(p, vec3(-0.035, 0.08, 0.055), vec3(-0.160, 0.46, 0.070), 0.012, 0.018), 0.05);
  d = smin(d, cone(p, vec3(-0.012, 0.08, 0.060), vec3(-0.052, 0.49, 0.082), 0.012, 0.019), 0.05);
  d = smin(d, cone(p, vec3(0.012, 0.08, 0.060), vec3(0.058, 0.47, 0.074), 0.012, 0.018), 0.05);
  d = smin(d, cone(p, vec3(0.034, 0.08, 0.052), vec3(0.152, 0.42, 0.052), 0.012, 0.016), 0.05);
  // Thumb, with the web of skin that joins it.
  vec3 t0 = vec3(-0.085, 0.09, -0.005), t1 = vec3(-0.245, 0.255, 0.012), t2 = vec3(-0.335, 0.385, -0.005),
       t3 = vec3(-0.372, 0.500, -0.045);
  float th = cone(p, t0, t1, 0.074, 0.066);
  th = smin(th, cone(p, t1, t2, 0.062, 0.055), 0.04);
  th = smin(th, cone(p, t2, t3, 0.056, 0.044), 0.03);
  d = smin(d, th, 0.10);
  d = smin(d, cone(p, vec3(-0.12, 0.22, -0.01), vec3(-0.20, 0.32, -0.02), 0.035, 0.022), 0.10);
  // Fingers.
  float f = finger(p, vec3(-0.160, 0.475, 0.030), -0.17, 0.42, 0.0545);
  f = min(f, finger(p, vec3(-0.050, 0.510, 0.038), -0.045, 0.475, 0.0570));
  f = min(f, finger(p, vec3(0.060, 0.490, 0.032), 0.075, 0.435, 0.0540));
  f = min(f, finger(p, vec3(0.155, 0.430, 0.014), 0.215, 0.345, 0.0470));
  return smin(d, f, 0.050);
}
float forearm(vec3 p) {
  vec3 q = p * vec3(1.0, 1.0, 1.22);
  float d = cone(q, vec3(0.0, 0.10, 0.0), vec3(0.0, -0.32, 0.0), 0.108, 0.122);
  d = smin(d, cone(q, vec3(0.0, -0.30, 0.0), vec3(0.045, -1.25, 0.0), 0.122, 0.205), 0.10);
  d = smin(d, cone(q, vec3(0.045, -1.25, 0.0), vec3(0.075, -3.6, 0.0), 0.200, 0.330), 0.12);
  d = smin(d, cone(q, vec3(-0.055, -0.62, 0.02), vec3(-0.095, -3.6, 0.03), 0.085, 0.330), 0.10);
  d = smin(d, cone(q, vec3(0.075, -0.62, 0.02), vec3(0.130, -3.6, 0.02), 0.075, 0.330), 0.10);
  // The bones of the wrist.
  d = smin(d, length(p - vec3(0.082, -0.015, 0.045)) - 0.034, 0.06);
  return d;
}
const float b0 = -0.70, b1 = -0.16;
float bracer(vec3 p) {
  float t = clamp((p.y - b0) / (b1 - b0), 0.0, 1.0);
  vec3 q = p * vec3(1.0, 1.0, 1.16);
  float ends = min(p.y - b0, b1 - p.y);
  float r = mix(0.186, 0.140, t) + 0.007 * smoothstep(0.052, 0.046, ends);
  // A cord laced round the middle.
  r += 0.005 * smoothstep(0.010, 0.004, abs(abs(p.y - (b0 + b1) * 0.5) - 0.070));
  float d = length(q.xz - vec2(0.010 * (1.0 - t), 0.0)) - r;
  return max(d, max(b0 - p.y, p.y - b1)) - 0.008;
}
float map(vec3 p) {
  float d = smin(hand(p), forearm(p), 0.07);
  return min(d, bracer(p));
}
vec3 normal(vec3 p) {
  const vec2 e = vec2(0.0025, -0.0025);
  return normalize(e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy) + e.xxx * map(p + e.xxx));
}
// How much of a nail is at p, for the fingertip at e pointing along dir.
float nail(vec3 p, vec2 e, float ang, float r) {
  vec2 d = p.xy - e;
  vec2 dir = vec2(sin(ang), cos(ang));
  vec2 l = vec2(dot(d, vec2(dir.y, -dir.x)), dot(d, dir));
  vec2 k = abs(l) / vec2(r * 0.66, r * 0.80);
  return smoothstep(1.0, 0.86, pow(pow(k.x, 3.0) + pow(k.y, 3.0), 1.0 / 3.0));
}
float crease(vec3 p, vec2 at, float ang, float r) {
  vec2 d = p.xy - at;
  vec2 dir = vec2(sin(ang), cos(ang));
  vec2 l = vec2(dot(d, vec2(dir.y, -dir.x)), dot(d, dir));
  float fold = 0.0;
  for (int i = -1; i <= 1; i++) {
    float y = l.y - float(i) * r * 0.33 - l.x * l.x / r * 0.5 * float(i);
    fold += exp(-y * y / (r * r * 0.006));
  }
  return fold * smoothstep(r * 0.95, r * 0.2, abs(l.x));
}

void main() {
  // x -0.72 .. 0.72, y 1.12 (top) .. -3.30.
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec3 ro = vec3((uv.x - 0.5) * 1.44, 1.12 - uv.y * 4.42, 0.7);
  ro.x *= uSide;
  vec3 L = normalize(vec3(uL.x * uSide, -uL.y, uL.z));
  float t = 0.0, near_ = 9.0, tn = 0.0;
  bool hit = false;
  for (int i = 0; i < 84; i++) {
    float d = map(ro - vec3(0.0, 0.0, t));
    if (d < near_) { near_ = d; tn = t; }
    if (d < 0.0012) { hit = true; break; }
    t += d * 0.74;
    if (t > 1.3) break;
  }
  float px = 1.44 / uSize.x;
  float alpha = hit ? 1.0 : 1.0 - smoothstep(0.0, px * 1.3, near_);
  if (alpha <= 0.0) { fragColor = vec4(0.0); return; }
  vec3 p = ro - vec3(0.0, 0.0, hit ? t : tn);
  vec3 n = normal(p);
  bool leather = bracer(p) < min(hand(p), forearm(p)) - 0.001;

  float ao = 1.0, s = 1.0;
  for (int i = 1; i <= 4; i++) {
    float d = 0.028 * float(i);
    ao -= max(0.0, d - map(p + n * d)) * 5.0 * s;
    s *= 0.72;
  }
  ao = clamp(ao, 0.0, 1.0);
  float sh = 1.0, tt = 0.02;
  for (int i = 0; i < 18; i++) {
    float d = map(p + L * tt + n * 0.006);
    sh = min(sh, 12.0 * d / tt);
    tt += clamp(d, 0.012, 0.06);
    if (sh < 0.02 || tt > 0.6) break;
  }
  sh = clamp(sh, 0.0, 1.0);

  vec3 col;
  float gloss, sheen;
  if (leather) {
    float grain = vn(p * 60.0) * 0.5 + vn(p * 130.0) * 0.5;
    n = normalize(n + (vec3(vn(p * 60.0), vn(p * 60.0 + 9.0), 0.5) - 0.5) * 0.35);
    col = mix(vec3(0.225, 0.120, 0.068), vec3(0.34, 0.19, 0.105), grain);
    float edge = min(p.y - b0, b1 - p.y);
    // Bronze bands at both ends, a tooled key pattern between.
    float band = smoothstep(0.050, 0.044, edge) * smoothstep(0.004, 0.010, edge);
    // Studs, evenly round the middle.
    float a = atan(p.x, p.z * 1.16) * 3.6;
    vec2 k = vec2((fract(a) - 0.5) * 0.155, p.y - (b0 + b1) * 0.5);
    float stud = length(k);
    float key = smoothstep(0.024, 0.020, stud);
    n = normalize(n + vec3(k.x, k.y, 0.0) * 26.0 * key);
    float rail = smoothstep(0.010, 0.006, abs(abs(p.y - (b0 + b1) * 0.5) - 0.070));
    // Stitching by the bands.
    float st = smoothstep(0.005, 0.003, abs(edge - 0.066)) * step(0.4, fract(a * 5.0));
    col = mix(col, vec3(0.70, 0.56, 0.38), st * 0.7);
    vec3 bronze = mix(vec3(0.60, 0.38, 0.15), vec3(0.86, 0.62, 0.28), vn(p * 40.0));
    float metal = max(max(band, rail * 0.8), key);
    col = mix(col, bronze, metal);
    gloss = mix(0.10, 0.75, metal);
    sheen = mix(16.0, 38.0, metal);
  } else {
    float mott = vn(p * 11.0) * 0.6 + vn(p * 28.0) * 0.4;
    col = mix(vec3(0.60, 0.415, 0.310), vec3(0.775, 0.585, 0.455), 0.35 + 0.65 * mott);
    // Blood nearer the surface at the knuckles and fingertips.
    float red = smoothstep(0.62, 1.0, p.y) + exp(-pow((p.y - 0.49) * 9.0, 2.0)) * 0.55;
    col = mix(col, vec3(0.76, 0.44, 0.35), clamp(red, 0.0, 1.0) * 0.32);
    // Veins on the back of the hand and up the arm.
    float vein = exp(-pow((p.x + 0.045 + sin(p.y * 12.0) * 0.022) / 0.012, 2.0)) * smoothstep(0.42, 0.28, p.y) * smoothstep(-0.10, 0.08, p.y);
    vein += exp(-pow((p.x - 0.060 + sin(p.y * 9.0 + 1.0) * 0.026) / 0.012, 2.0)) * smoothstep(0.38, 0.24, p.y) * smoothstep(-0.08, 0.10, p.y);
    vein += exp(-pow((p.x + 0.02 + sin(p.y * 6.0) * 0.05) / 0.016, 2.0)) * step(p.y, -0.70) * 0.7;
    n = normalize(n + vec3(-vein * 0.10, 0.0, 0.0));
    col = mix(col, vec3(0.50, 0.36, 0.30), vein * 0.20);
    float cr = crease(p, vec2(-0.1913, 0.6572), -0.17, 0.0545) + crease(p, vec2(-0.0594, 0.7188), -0.045, 0.057)
             + crease(p, vec2(0.0743, 0.6809), 0.075, 0.054) + crease(p, vec2(0.1874, 0.5783), 0.215, 0.047);
    cr += (crease(p, vec2(-0.2133, 0.7855), -0.17, 0.048) + crease(p, vec2(-0.0660, 0.8659), -0.045, 0.050)
         + crease(p, vec2(0.0844, 0.8154), 0.075, 0.047) + crease(p, vec2(0.2102, 0.6828), 0.215, 0.041)) * 0.7;
    cr += crease(p, vec2(-0.325, 0.372), -0.45, 0.055) * 0.8;
    col *= 1.0 - 0.30 * clamp(cr, 0.0, 1.0);
    float nl = nail(p, vec2(-0.2262, 0.8620), -0.17, 0.045) + nail(p, vec2(-0.0706, 0.9560), -0.045, 0.047)
             + nail(p, vec2(0.0912, 0.8960), 0.075, 0.045) + nail(p, vec2(0.2258, 0.7480), 0.215, 0.039)
             + nail(p, vec2(-0.3640, 0.4720), -0.31, 0.046);
    nl = clamp(nl, 0.0, 1.0);
    col = mix(col, vec3(0.86, 0.64, 0.52), nl * 0.72);
    // Dust from the stone, and fine skin grain.
    col = mix(col, vec3(0.60, 0.55, 0.48), smoothstep(0.5, 0.8, vn(p * 9.0 + 30.0)) * 0.22);
    n = normalize(n + (vec3(vn(p * 75.0), vn(p * 75.0 + 9.0), 0.5) - 0.5) * 0.16 * (1.0 - nl));
    // Hair on the forearm.
    float hair = smoothstep(0.62, 0.90, vn(vec3(p.x * 150.0 + p.y * 34.0, p.y * 30.0, 3.0))) * smoothstep(-0.72, -0.90, p.y);
    col *= 1.0 - 0.16 * hair;
    gloss = 0.16 + 0.26 * nl;
    sheen = 20.0 + 30.0 * nl;
  }
  col *= col;
  float ndl = dot(n, L);
  float diff = max(0.0, ndl) * sh;
  vec3 light = vec3(1.42, 1.32, 1.18) * diff;
  if (!leather) light += vec3(0.62, 0.16, 0.07) * exp(-pow(ndl * 3.2 - 0.25, 2.0)) * 0.34 * (0.4 + 0.6 * sh);
  light += vec3(0.40, 0.44, 0.52) * (0.50 + 0.50 * n.y) * ao;
  light += vec3(0.34, 0.27, 0.21) * max(0.0, 0.4 - 0.6 * n.y) * ao * 0.7;
  vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
  float fres = pow(1.0 - max(0.0, n.z), 3.0);
  vec3 outc = col * light * mix(0.45, 1.0, ao);
  outc += vec3(1.0, 0.93, 0.82) * pow(max(0.0, dot(n, H)), sheen) * gloss * sh * 0.55;
  outc += vec3(0.42, 0.40, 0.42) * fres * 0.16 * ao * (0.5 + 0.5 * n.y);
  outc = sqrt(clamp(outc / (1.0 + max(outc.r, max(outc.g, outc.b)) * 0.15), 0.0, 1.0));
  fragColor = vec4(outc * alpha, alpha);
}
