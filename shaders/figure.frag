#include <flutter/runtime_effect.glsl>
precision highp float;

// Sisyphus from the side, posed by his joints and lit. Baked once a pose.
// Units: about 1.8 from sole to crown; x right, y up, z to the viewer.
uniform vec2 uSize;    // 0
uniform vec4 uView;    // 2  left, top, width, height in those units
uniform vec3 uL;       // 6
uniform vec3 uPelvis;  // 9
uniform vec3 uChest;   // 12
uniform vec3 uHead;    // 15
uniform vec3 uElbowN;  // 18
uniform vec3 uHandN;   // 21
uniform vec3 uElbowF;  // 24
uniform vec3 uHandF;   // 27
uniform vec3 uKneeN;   // 30
uniform vec3 uAnkleN;  // 33
uniform vec3 uKneeF;   // 36
uniform vec3 uAnkleF;  // 39
uniform vec2 uFace;    // 42 the way his face points
uniform vec2 uToeN;    // 44
uniform vec2 uToeF;    // 46
uniform vec3 uSunC;    // 48
uniform vec3 uSkyC;    // 51
uniform vec3 uRimC;    // 54 light from behind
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
float cone(vec3 p, vec3 a, vec3 b, float ra, float rb) {
  vec3 pa = p - a, ba = b - a;
  float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * t) - mix(ra, rb, t);
}
vec3 upBody() { return normalize(uChest - uPelvis); }
vec3 shoulder(float s) { return uChest + upBody() * 0.075 + vec3(0.0, 0.0, 0.165 * s); }
vec3 hip(float s) { return uPelvis + vec3(0.0, 0.0, 0.085 * s); }

float arm(vec3 p, vec3 s, vec3 e, vec3 h) {
  float d = length(p - s) - 0.082;
  d = smin(d, cone(p, s, mix(s, e, 0.45), 0.062, 0.062), 0.05);
  d = smin(d, cone(p, mix(s, e, 0.4), e, 0.060, 0.043), 0.04);
  d = smin(d, cone(p, e, mix(e, h, 0.35), 0.046, 0.050), 0.03);
  d = smin(d, cone(p, mix(e, h, 0.3), h, 0.050, 0.029), 0.03);
  vec3 dir = normalize(h - e);
  d = smin(d, cone(p, h, h + dir * 0.075, 0.034, 0.024), 0.03);
  return d;
}
float leg(vec3 p, vec3 h, vec3 k, vec3 a, vec2 toe) {
  float d = cone(p, h, mix(h, k, 0.5), 0.098, 0.088);
  d = smin(d, cone(p, mix(h, k, 0.45), k, 0.088, 0.058), 0.05);
  d = smin(d, length(p - k) - 0.060, 0.04);
  vec3 sh = normalize(a - k);
  // The calf, on the side away from the toes.
  vec3 calf = mix(k, a, 0.30) - vec3(toe * 0.024, 0.0);
  d = smin(d, cone(p, k, calf, 0.054, 0.062), 0.05);
  d = smin(d, cone(p, calf, a, 0.062, 0.034), 0.05);
  vec3 heel = a + sh * 0.035 - vec3(toe * 0.030, 0.0), ball = a + sh * 0.050 + vec3(toe * 0.150, 0.0);
  d = smin(d, cone(p, heel, ball, 0.036, 0.030), 0.04);
  d = smin(d, cone(p, ball, ball + vec3(toe * 0.055, 0.0), 0.028, 0.019), 0.02);
  return d;
}
float torso(vec3 p) {
  vec3 u = upBody(), mid = mix(uPelvis, uChest, 0.48);
  vec3 q = p * vec3(1.0, 1.0, 0.72);
  vec3 a = uPelvis * vec3(1, 1, 0.72), m = mid * vec3(1, 1, 0.72), b = uChest * vec3(1, 1, 0.72);
  float d = cone(q, a, m, 0.112, 0.100);
  d = smin(d, cone(q, m, b + u * 0.01, 0.104, 0.142), 0.08);
  d = smin(d, cone(p, shoulder(-0.8), shoulder(0.8), 0.072, 0.072), 0.09);
  d = smin(d, cone(p, uChest + u * 0.12, uHead - vec3(uFace * 0.02, 0.0) - u * 0.05, 0.064, 0.052), 0.05);
  return d;
}
float skull(vec3 p) {
  vec3 f = vec3(uFace, 0.0), up = vec3(-uFace.y, uFace.x, 0.0);
  if (up.y < 0.0) up = -up;
  vec3 q = p - uHead;
  vec3 l = vec3(dot(q, f), dot(q, up), q.z);
  float d = length((l - vec3(-0.008, 0.018, 0.0)) * vec3(0.92, 0.95, 1.12)) - 0.092;
  d = smin(d, length((l - vec3(0.040, -0.048, 0.0)) * vec3(1.0, 1.0, 1.15)) - 0.058, 0.05);
  // Brow and nose.
  d = smin(d, cone(l, vec3(0.080, 0.022, 0.0), vec3(0.112, -0.020, 0.0), 0.012, 0.017), 0.022);
  d = smin(d, cone(l, vec3(0.076, 0.032, -0.03), vec3(0.076, 0.032, 0.03), 0.016, 0.016), 0.025);
  // Ear.
  d = smin(d, length((vec3(l.xy, abs(l.z)) - vec3(-0.008, -0.004, 0.084)) * vec3(1.0, 0.7, 1.4)) - 0.018, 0.012);
  return d;
}
float hair(vec3 p) {
  vec3 f = vec3(uFace, 0.0), up = vec3(-uFace.y, uFace.x, 0.0);
  if (up.y < 0.0) up = -up;
  vec3 q = p - uHead;
  vec3 l = vec3(dot(q, f), dot(q, up), q.z);
  float curl = (vn(p * 34.0) - 0.5) * 0.034 + (vn(p * 70.0) - 0.5) * 0.012;
  float d = length((l - vec3(-0.030, 0.036, 0.0)) * vec3(0.90, 0.92, 1.0)) - 0.102 + curl;
  // Cut away the face.
  d = max(d, dot(l - vec3(0.046, 0.030, 0.0), normalize(vec3(1.0, -0.62, 0.0))));
  float beard = cone(l, vec3(0.012, -0.058, 0.0), vec3(0.060, -0.106, 0.0), 0.066, 0.040) + curl * 0.9;
  beard = max(beard, l.y + 0.040 - max(0.0, 0.045 - l.x) * 1.5);
  return min(d, beard);
}
// The tunic: over one shoulder, belted, falling to the thighs in folds.
float tunic(vec3 p) {
  vec3 u = upBody(), mid = mix(uPelvis, uChest, 0.42);
  vec3 q = p * vec3(1.0, 1.0, 0.70), S = vec3(1.0, 1.0, 0.70);
  float t = dot(p - uPelvis, u) / length(uChest - uPelvis);
  float ang = atan(p.z - uPelvis.z, dot(p - uPelvis, vec3(u.y, -u.x, 0.0)));
  float fold = sin(ang * 11.0 + p.y * 9.0) * 0.5 + 0.5;
  float d = cone(q, uPelvis * S, mid * S, 0.128, 0.106);
  d = smin(d, cone(q, mid * S, uChest * S, 0.114, 0.154), 0.06);
  float cut = dot(p - uChest, normalize(vec3(-u.x * 0.2, 1.0, 0.75))) - 0.045;
  d = max(d, cut);
  float skirt = cone(p, hip(1.0) , mix(hip(1.0), uKneeN, 0.60), 0.116, 0.124);
  skirt = smin(skirt, cone(p, hip(-1.0), mix(hip(-1.0), uKneeF, 0.60), 0.116, 0.124), 0.14);
  float reachN = dot(p - hip(1.0), normalize(uKneeN - hip(1.0))) / length(uKneeN - hip(1.0));
  float reachF = dot(p - hip(-1.0), normalize(uKneeF - hip(-1.0))) / length(uKneeF - hip(-1.0));
  skirt = max(skirt, (min(reachN, reachF) - 0.60) * 0.3);
  d = smin(d, skirt, 0.06);
  return d - fold * 0.014 * smoothstep(0.75, 0.1, t) + 0.004;
}
float skin(vec3 p) {
  float d = torso(p);
  d = smin(d, arm(p, shoulder(1.0), uElbowN, uHandN), 0.05);
  d = smin(d, arm(p, shoulder(-1.0), uElbowF, uHandF), 0.05);
  d = smin(d, leg(p, hip(1.0), uKneeN, uAnkleN, uToeN), 0.04);
  d = smin(d, leg(p, hip(-1.0), uKneeF, uAnkleF, uToeF), 0.04);
  return smin(d, skull(p), 0.02);
}
float map(vec3 p) { return min(min(skin(p), tunic(p)), hair(p)); }
vec3 normal(vec3 p) {
  const vec2 e = vec2(0.003, -0.003);
  return normalize(e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy) + e.xxx * map(p + e.xxx));
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec3 ro = vec3(uView.x + uv.x * uView.z, uView.y - uv.y * uView.w, 0.9);
  float t = 0.0, near_ = 9.0, tn = 0.0;
  bool hit = false;
  for (int i = 0; i < 64; i++) {
    float d = map(ro - vec3(0.0, 0.0, t));
    if (d < near_) { near_ = d; tn = t; }
    if (d < 0.002) { hit = true; break; }
    t += d * 0.80;
    if (t > 1.8) break;
  }
  float px = uView.z / uSize.x;
  float alpha = hit ? 1.0 : 1.0 - smoothstep(0.0, px * 1.3, near_);
  if (alpha <= 0.0) { fragColor = vec4(0.0); return; }
  vec3 p = ro - vec3(0.0, 0.0, hit ? t : tn);
  vec3 n = normal(p), L = normalize(vec3(uL.x, -uL.y, uL.z));
  float ds = skin(p), dt = tunic(p), dh = hair(p);
  float ao = 1.0, s = 1.0;
  for (int i = 1; i <= 3; i++) {
    float d = 0.045 * float(i);
    ao -= max(0.0, d - map(p + n * d)) * 3.6 * s;
    s *= 0.7;
  }
  ao = clamp(ao, 0.12, 1.0);
  float sh = 1.0, tt = 0.03;
  for (int i = 0; i < 14; i++) {
    float d = map(p + L * tt + n * 0.01);
    sh = min(sh, 9.0 * d / tt);
    tt += clamp(d, 0.02, 0.10);
    if (sh < 0.02 || tt > 0.9) break;
  }
  sh = clamp(sh, 0.0, 1.0);

  vec3 col;
  if (dh < min(ds, dt)) {
    col = mix(vec3(0.13, 0.085, 0.060), vec3(0.31, 0.21, 0.145), vn(p * 50.0));
  } else if (dt < ds) {
    vec3 u = upBody();
    float along = dot(p - uPelvis, u);
    col = mix(vec3(0.80, 0.72, 0.58), vec3(0.93, 0.87, 0.74), vn(p * 24.0));
    // The belt, and a painted border at the hem.
    float belt = smoothstep(0.018, 0.012, abs(along - 0.165));
    col = mix(col, vec3(0.36, 0.20, 0.11), belt);
    float reachN = dot(p - hip(1.0), normalize(uKneeN - hip(1.0))) / length(uKneeN - hip(1.0));
    float hem = smoothstep(0.50, 0.53, reachN) * smoothstep(0.62, 0.60, reachN);
    col = mix(col, vec3(0.70, 0.28, 0.16), hem * 0.85);
  } else {
    col = mix(vec3(0.60, 0.385, 0.265), vec3(0.76, 0.525, 0.380), vn(p * 14.0));
    // The eye, in shadow under the brow.
    vec3 f = vec3(uFace, 0.0), up = vec3(-uFace.y, uFace.x, 0.0);
    if (up.y < 0.0) up = -up;
    vec3 q = p - uHead;
    float eye = length((vec2(dot(q, f), dot(q, up)) - vec2(0.070, 0.012)) * vec2(1.0, 1.7));
    col = mix(col, vec3(0.12, 0.07, 0.05), smoothstep(0.015, 0.009, eye));
    // Sandals' straps.
    float sn = min(length(p - uAnkleN), length(p - uAnkleF));
    col = mix(col, vec3(0.30, 0.17, 0.09), smoothstep(0.012, 0.008, abs(sn - 0.050)));
  }
  col *= col;
  float ndl = dot(n, L);
  vec3 light = uSunC * max(0.0, ndl) * sh;
  light += uSkyC * (0.55 + 0.45 * n.y) * ao;
  light += uSkyC * vec3(0.9, 0.62, 0.42) * max(0.0, 0.25 - 0.55 * n.y) * ao;
  light += uSunC * vec3(0.9, 0.25, 0.10) * exp(-pow(ndl * 3.5 - 0.2, 2.0)) * 0.12;
  vec3 outc = col * light * mix(0.5, 1.0, ao);
  float fres = pow(1.0 - max(0.0, n.z), 2.6);
  outc += uRimC * fres * smoothstep(-0.2, 0.7, dot(normalize(n.xy + 0.0001), normalize(vec2(uL.x, -uL.y)))) * 0.9;
  vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
  outc += uSunC * pow(max(0.0, dot(n, H)), 22.0) * 0.07 * sh;
  outc = sqrt(clamp(outc / (1.0 + max(outc.r, max(outc.g, outc.b)) * 0.18), 0.0, 1.0));
  fragColor = vec4(outc * alpha, alpha);
}
