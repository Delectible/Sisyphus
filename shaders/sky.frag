#include <flutter/runtime_effect.glsl>
precision highp float;

// The sky: air, sun or moon with their glow, clouds lit from the sun's
// side, stars with the Milky Way, now and then a shooting star.
uniform vec2 uSize;    // 0  the sky's own box (its foot is the horizon)
uniform float uT;      // 2
uniform vec3 uTop;     // 3
uniform vec3 uMid;     // 6
uniform vec3 uLow;     // 9
uniform vec2 uSun;     // 12
uniform float uSunR;   // 14
uniform vec3 uSunCol;  // 15
uniform float uStars;  // 18
uniform float uMoon;   // 19
uniform float uCloud;  // 20
uniform float uFlash;  // 21
uniform vec4 uClear;   // 22 no stars in here (text)
uniform vec4 uClear2;  // 26
uniform float uUnit;   // 30 pixels to a "phone width"
uniform sampler2D uNoise;
out vec4 fragColor;

vec3 nz(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return texture(uNoise, (mod(i, 256.0) + f + 1.5) / 258.0).rgb;
}
float fbm(vec2 p) {
  float v = nz(p).x * 0.5;
  p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1;
  v += nz(p).y * 0.25;
  p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.7;
  v += nz(p).z * 0.125;
  p = mat2(1.6, 1.2, -1.2, 1.6) * p + 1.3;
  v += nz(p).x * 0.0625;
  p = mat2(1.6, 1.2, -1.2, 1.6) * p + 5.9;
  v += nz(p).y * 0.03125;
  return v / 0.96875;
}
float outside(vec2 p, vec4 r) {
  if (r.z <= 0.0) return 1.0;
  vec2 d = abs(p - r.xy - r.zw * 0.5) - r.zw * 0.5;
  return smoothstep(-uUnit * 0.10, uUnit * 0.10, max(d.x, d.y));
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float v = clamp(p.y / uSize.y, 0.0, 1.0);
  vec2 q = p / uUnit;
  vec2 sq = uSun / uUnit;
  vec3 col = mix(uTop, uMid, smoothstep(0.0, 0.62, v));
  col = mix(col, uLow, smoothstep(0.42, 1.0, v));

  vec2 ds = q - sq;
  float d = length(ds);
  float R = uSunR / uUnit;
  float day = 1.0 - uMoon;

  // Stars, under everything else.
  if (uStars > 0.01) {
    float keep = uStars * outside(p, uClear) * outside(p, uClear2) * (1.0 - smoothstep(0.55, 1.0, v));
    // The Milky Way: a soft band on the slant.
    float band = (q.x * 0.55 + q.y - 0.62) * 2.3;
    float milk = exp(-band * band * 3.0);
    float dust = fbm(q * 5.0 + 11.0);
    col += keep * milk * (dust * dust * 0.55) * vec3(0.42, 0.45, 0.62);
    for (int k = 0; k < 2; k++) {
      float sc = k == 0 ? 17.0 : 38.0;
      vec2 g = q * sc + float(k) * 40.0;
      vec2 id = floor(g);
      vec3 r = texture(uNoise, (mod(id, 256.0) + 1.5) / 258.0).rgb;
      vec2 at = id + 0.2 + 0.6 * r.xy;
      float sd = length(g - at) / sc * uUnit;
      float on = step(k == 0 ? 0.72 : 0.7 - milk * 0.35, r.z);
      float big = pow(fract(r.z * 17.0), 5.0);
      float tw = 0.72 + 0.28 * sin(uT * (0.8 + 2.0 * r.x) + r.y * 40.0);
      float size = k == 0 ? 0.75 + big * 1.1 : 0.55;
      float s = exp(-sd * sd / (size * size)) + big * 0.18 * exp(-sd * 0.5) * float(k == 0);
      col += keep * on * tw * s * mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.88, 0.7), r.x) * (k == 0 ? 1.0 : 0.6);
    }
    // A shooting star, every 17 seconds or so.
    float w = floor(uT / 17.0), ft = uT - w * 17.0 - 6.0;
    if (ft > 0.0 && ft < 1.1) {
      vec3 r = texture(uNoise, (mod(vec2(w, w * 3.0), 256.0) + 1.5) / 258.0).rgb;
      vec2 a = vec2(0.15 + 0.6 * r.x, 0.12 + 0.35 * r.y), dir = normalize(vec2(r.z > 0.5 ? 1.0 : -1.0, 0.42));
      vec2 e = a + dir * ft * 0.55;
      vec2 b = q - e;
      float along = dot(b, -dir), across = abs(dot(b, vec2(-dir.y, dir.x)));
      float tail = step(0.0, along) * exp(-along * 11.0) * exp(-across * uUnit * 1.1);
      col += keep * tail * sin(ft / 1.1 * 3.1416) * vec3(1.0, 0.95, 0.85);
    }
  }

  // Air glowing round the sun, and faint shafts of light fanning from it.
  float a = atan(ds.y, ds.x);
  float rays = nz(vec2(a * 3.2 + 20.0, uT * 0.05)).x * 0.65 + nz(vec2(a * 8.0 + 60.0, uT * 0.07)).y * 0.35;
  float halo = exp(-d * 2.2) * 0.34 + exp(-d * 7.0) * 0.36 + exp(-max(d - R, 0.0) * 22.0) * 0.42;
  vec3 add = uSunCol * halo * mix(0.30, 1.0, day);
  add += uSunCol * day * smoothstep(0.42, 0.95, rays) * exp(-d * 2.4) * 0.26 * smoothstep(R, R * 3.0, d);
  col = 1.0 - (1.0 - min(col, 1.0)) * (1.0 - min(add, 0.96));

  // The sun's disc, or the moon with its seas.
  float px = 1.2 / uUnit;
  float disc = 1.0 - smoothstep(R - px, R + px, d);
  if (uMoon < 0.5) {
    disc = 1.0 - smoothstep(R * 0.80, R * 1.06, d);
    col = mix(col, mix(vec3(1.0, 0.99, 0.94), uSunCol, 0.10), disc);
  } else if (d < R * 1.1) {
    vec2 m = ds / R;
    float z = sqrt(max(0.0, 1.0 - dot(m, m)));
    float seas = fbm(m * 2.1 + 4.0 + z * 0.4);
    float pits = nz(m * 9.0 + 30.0).x;
    float lit = clamp(dot(normalize(vec3(m, z)), normalize(vec3(-0.72, -0.18, 0.42))) * 2.4, 0.0, 1.0);
    vec3 face = mix(vec3(0.97, 0.94, 0.86), vec3(0.70, 0.70, 0.70), smoothstep(0.42, 0.66, seas));
    face *= 0.92 + 0.12 * pits;
    col = mix(col, mix(col * 1.03 + 0.004, face, lit), disc);
  }

  if (uCloud > 0.01) {
    vec2 toSun = normalize(vec2(sq.x - q.x, sq.y - q.y) + 0.0001);
    // High wisps, combed by the wind.
    vec2 hp = vec2(q.x * 1.5 + q.y * 1.1 + uT * 0.006, q.y * 6.5 - q.x * 1.3);
    hp += (vec2(fbm(q * 2.2 + 30.0), fbm(q * 2.2 + 70.0)) - 0.5) * vec2(1.0, 2.6);
    float wisp = smoothstep(0.50, 0.86, fbm(hp)) * (1.0 - smoothstep(0.45, 0.75, v)) * uCloud;
    vec3 wc = mix(mix(uMid, vec3(1.0), 0.45), uSunCol, 0.35 + 0.4 * exp(-d * 1.5));
    col = mix(col, mix(uMid * 1.25, wc, day), wisp * 0.50);

    // Heaped banks in two rows, small and flat far off, tall and near above.
    for (int k = 0; k < 2; k++) {
      float far = float(1 - k);
      float sc = mix(2.7, 4.0, far);
      vec2 cp = vec2(q.x * sc + uT * mix(0.017, 0.008, far) + far * 31.0, q.y * sc * mix(2.1, 3.4, far) + far * 17.0);
      vec2 wv = vec2(nz(cp * 1.3 + uT * 0.02).x, nz(cp * 1.3 + 40.0).y) - 0.5;
      vec2 at = mat2(0.94, 0.34, -0.34, 0.94) * cp + wv * 0.42;
      float n = fbm(at) + (nz(at * 9.0 + 5.0).z - 0.5) * 0.07 + (nz(at * 19.0).x - 0.5) * 0.04;
      // Where the sky is thick with them: in belts.
      float belt = far > 0.5 ? smoothstep(0.42, 0.72, v) * (1.0 - smoothstep(0.90, 1.0, v))
                             : smoothstep(0.02, 0.22, v) * (1.0 - smoothstep(0.42, 0.72, v));
      float cover = mix(0.70, 0.43, uCloud) + 0.16 * (1.0 - belt);
      float dens = smoothstep(cover, cover + 0.17, n);
      if (dens > 0.001) {
        float n2 = fbm(at + toSun * vec2(0.20, 0.34));
        float edge = clamp(0.52 + (n - n2) * 4.2, 0.0, 1.0);
        vec3 shade = mix(mix(uTop, uMid, 0.62), uLow, 0.30 * v);
        vec3 bright = mix(mix(uLow, uSunCol, 0.6), vec3(1.0, 0.99, 0.97), 0.42);
        shade = mix(mix(uTop, uMid, 0.8) * 1.10, shade, day);
        bright = mix(uMid * 1.55 + 0.05, bright, day);
        vec3 cl = mix(shade, bright, edge * (0.50 + 0.50 * exp(-d * 0.9)));
        // The burning rim where the sun is just behind.
        cl += uSunCol * exp(-d * 4.5) * (1.0 - dens) * mix(0.25, 0.9, day);
        col = mix(col, cl, dens * mix(0.90, 0.80, far) * smoothstep(0.0, 0.08, v + 0.05));
      }
    }
  }

  // Haze settling on the horizon.
  col = mix(col, mix(uLow, uSunCol, 0.25 * day), smoothstep(0.8, 1.0, v) * 0.5);
  col += uFlash * vec3(0.55, 0.6, 0.8) * (0.4 + 0.6 * v);
  // A grain too fine to see, so slow gradients never band.
  col += (fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
