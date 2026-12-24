#include <flutter/runtime_effect.glsl>
precision highp float;

// Baked once: the boulder's surface, unrolled (longitude across, latitude
// up, the poles at its left and right ends). uMode 0: R tone, G lichen or
// vein, B height. uMode 1: the slope of the surface, along and across.
uniform vec2 uSize;
uniform float uMode;
out vec4 fragColor;

float h31(vec3 p) {
  p = fract(p * vec3(0.1031, 0.1030, 0.0973));
  p += dot(p, p.yzx + 33.33);
  return fract((p.x + p.y) * p.z);
}
vec3 h33(vec3 p) {
  p = fract(p * vec3(0.1031, 0.1030, 0.0973));
  p += dot(p, p.yxz + 33.33);
  return fract((p.xxy + p.yxx) * p.zyx);
}
float vn(vec3 p) {
  vec3 i = floor(p), f = p - i;
  f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  i += 57.0;
  return mix(
    mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
    mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x),
        mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y),
    f.z);
}
float fbm(vec3 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 5; i++) {
    v += a * vn(p);
    p = p * 2.03 + vec3(1.7, 9.2, 4.1);
    a *= 0.5;
  }
  return v / 0.96875;
}
// Broken faces: each cell of rock is cut at its own angle.
vec2 facets(vec3 p) {
  vec3 i = floor(p), f = p - i;
  float best = 9.0, second = 9.0, tilt = 0.0;
  for (int x = -1; x <= 1; x++)
    for (int y = -1; y <= 1; y++)
      for (int z = -1; z <= 1; z++) {
        vec3 g = vec3(float(x), float(y), float(z));
        vec3 r = h33(i + g + 31.0);
        vec3 d = g + r - f;
        float l = dot(d, d);
        if (l < best) {
          second = best;
          best = l;
          tilt = dot(d, r * 2.0 - 1.0) + r.x * 0.35;
        } else if (l < second) second = l;
      }
  return vec2(tilt, sqrt(second) - sqrt(best));
}
// Splits in the rock: a few long, angular ones along the cells' seams.
float crack(vec3 p) {
  vec3 w = p + (vec3(vn(p * 6.0), vn(p * 6.0 + 9.0), vn(p * 6.0 + 21.0)) - 0.5) * 0.11;
  float seam = facets(w * 1.25 + 11.0).y;
  float where = smoothstep(0.52, 0.62, vn(p * 1.7 + 40.0));
  float fine = facets(w * 3.7 + 11.0).y;
  float where2 = smoothstep(0.62, 0.72, vn(p * 2.3 + 80.0));
  return max((1.0 - smoothstep(0.002, 0.026, seam)) * where, (1.0 - smoothstep(0.003, 0.034, fine)) * where2 * 0.5);
}
// A ball cut down by random planes: broad flat faces meeting in edges, as
// a real boulder has. 1 is the uncut ball.
float cut(vec3 d) {
  vec3 w = normalize(d + (vec3(fbm(d * 2.6), fbm(d * 2.6 + 9.0), fbm(d * 2.6 + 17.0)) - 0.5) * 0.20);
  float r = 1.0;
  for (int i = 0; i < 34; i++) {
    vec3 q = h33(vec3(float(i) * 1.7 + 0.3, 5.1, 2.9));
    float z = q.x * 2.0 - 1.0, a = q.y * 6.2831853, s = sqrt(1.0 - z * z);
    float c = dot(w, vec3(z, s * cos(a), s * sin(a)));
    if (c > 0.3) r = min(r, (0.885 + 0.085 * q.z) / c);
  }
  return r;
}
float height(vec3 d) {
  float v = (cut(d) - 0.86) * 4.6;
  // Layers and lumps, then weathering, then grain.
  float lay = vn(vec3(d.x * 2.0, d.y * 2.0, d.z * 2.0) + dot(d, vec3(0.3, 0.9, 0.2)) * 5.0);
  v += (lay - 0.5) * 0.12;
  v += (fbm(d * 4.6 + 3.0) - 0.5) * 0.30;
  float chip = 1.0 - abs(2.0 * vn(d * 11.0 + 8.0) - 1.0);
  v -= chip * chip * chip * 0.012;
  v += (vn(d * 27.0) - 0.5) * 0.045 + (vn(d * 58.0) - 0.5) * 0.030;
  v += (fbm(d * 19.0 + 60.0) - 0.5) * 0.13;
  v -= crack(d) * 0.20;
  return v * 0.9 + 0.02;
}
vec3 dirOf(vec2 uv) {
  float lon = (uv.x * 1.02 - 0.01) * 6.2831853, lat = (uv.y - 0.5) * 3.1415927;
  return vec3(sin(lat), cos(lat) * sin(lon), cos(lat) * cos(lon));
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec3 d = dirOf(uv);
  if (uMode < 0.5) {
    float hh = height(d);
    float tone = 0.5 + (fbm(d * 2.4 + 20.0) - 0.5) * 1.0 + (vn(d * 34.0) - 0.5) * 0.34 + (hh - 0.5) * 0.35;
    tone -= crack(d) * 0.55;
    // Mineral flecks.
    float fleck = h31(floor(d * 78.0 + (vn(d * 60.0) - 0.5) * 2.0) + 7.0);
    tone += step(0.93, fleck) * 0.20 - step(fleck, 0.09) * 0.24;
    float lich = smoothstep(0.53, 0.66, fbm(d * 3.0 + 60.0) + (vn(d * 24.0) - 0.5) * 0.20);
    fragColor = vec4(clamp(tone, 0.0, 1.0), lich, clamp(hh, 0.0, 1.0), 1.0);
  } else {
    float lon = (uv.x * 1.02 - 0.01) * 6.2831853, lat = (uv.y - 0.5) * 3.1415927;
    vec3 along = vec3(0.0, cos(lon), -sin(lon));
    vec3 up = vec3(cos(lat), -sin(lat) * sin(lon), -sin(lat) * cos(lon));
    const float e = 0.006;
    float h0 = height(d);
    float a = (height(normalize(d + along * e)) - h0) / e;
    float b = (height(normalize(d + up * e)) - h0) / e;
    // Marble's veins: long warped threads.
    vec3 w = d * 1.5 + (vec3(fbm(d * 2.0), fbm(d * 2.0 + 9.0), fbm(d * 2.0 + 17.0)) - 0.5) * 1.9;
    float vein = pow(1.0 - abs(sin(w.x * 4.2 + w.y * 2.6)), 9.0) * 0.8 + pow(1.0 - abs(sin(w.z * 5.0 - w.x * 3.0)), 22.0) * 0.6;
    fragColor = vec4(clamp(a * 0.10 + 0.5, 0.0, 1.0), clamp(b * 0.10 + 0.5, 0.0, 1.0), clamp(vein, 0.0, 1.0), 1.0);
  }
}
