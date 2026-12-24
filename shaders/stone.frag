#include <flutter/runtime_effect.glsl>
precision highp float;

// The boulder: a ball wearing the baked surface, turned by the roll, lit
// by the sun, the sky above and the ground below.
uniform vec2 uC;       // 0
uniform float uR;      // 2
uniform float uRoll;   // 3
uniform float uSpin;   // 4
uniform vec3 uL;       // 5  toward the light (y down, z to the viewer)
uniform vec3 uLightC;  // 8
uniform vec3 uSkyC;    // 11
uniform vec3 uEarthC;  // 14
uniform vec3 uBase;    // 17
uniform vec3 uLit;     // 20
uniform vec3 uShade;   // 23
uniform float uMetal;  // 26
uniform float uVein;   // 27
uniform float uLichen; // 28
uniform float uGrain;  // 29 how fine the close-up grain is (0 when small)
uniform sampler2D uMap;
uniform sampler2D uSlope;
uniform sampler2D uNoise;
out vec4 fragColor;

vec3 nz(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return texture(uNoise, (mod(i, 256.0) + f + 1.5) / 258.0).rgb;
}
vec3 turn(vec3 n) {
  float cs = cos(uSpin), ss = sin(uSpin), cr = cos(uRoll), sr = sin(uRoll);
  n = vec3(cs * n.x + ss * n.y, -ss * n.x + cs * n.y, n.z);
  return vec3(n.x, cr * n.y + sr * n.z, -sr * n.y + cr * n.z);
}
vec3 back(vec3 n) {
  float cs = cos(uSpin), ss = sin(uSpin), cr = cos(uRoll), sr = sin(uRoll);
  n = vec3(n.x, cr * n.y - sr * n.z, sr * n.y + cr * n.z);
  return vec3(cs * n.x - ss * n.y, ss * n.x + cs * n.y, n.z);
}
vec2 uvOf(vec3 d) {
  float lon = atan(d.y, d.z);
  if (lon < 0.0) lon += 6.2831853;
  return vec2((lon / 6.2831853 + 0.01) / 1.02, asin(clamp(d.x, -1.0, 1.0)) / 3.1415927 + 0.5);
}

void main() {
  vec2 q = (FlutterFragCoord().xy - uC) / uR;
  float r = length(q);
  if (r > 1.03) { fragColor = vec4(0.0); return; }
  // The outline is the rock's own: chipped where the surface dips.
  vec3 rim = turn(vec3(q / max(r, 0.001), 0.0));
  float edge = 0.915 + texture(uMap, uvOf(rim)).b * 0.115;
  float px = 1.1 / uR;
  float alpha = 1.0 - smoothstep(edge - px, edge + px, r);
  if (alpha <= 0.0) { fragColor = vec4(0.0); return; }
  vec2 s = q / edge;
  float z = sqrt(max(0.0, 1.0 - dot(s, s)));
  vec3 N = vec3(s, z);
  vec3 d = turn(N);
  vec2 uv = uvOf(d);
  vec4 m = texture(uMap, uv), g = texture(uSlope, uv);
  float lon = atan(d.y, d.z), clat = sqrt(max(0.0001, 1.0 - d.x * d.x));
  vec3 along = vec3(0.0, d.z, -d.y) / clat;
  vec3 up = vec3(clat, -d.x * d.y / clat, -d.x * d.z / clat);
  float bump = mix(0.80, 0.34, uMetal) * mix(1.0, 0.50, uVein) * smoothstep(0.02, 0.50, N.z) * mix(0.55, 1.0, uGrain);
  vec3 grad = along * (g.r - 0.5) + up * (g.g - 0.5);
  // Close-up grain, from the noise tile.
  vec3 gr = nz(vec2(lon * 60.0, d.x * 60.0)) - 0.5;
  vec3 gr2 = nz(vec2(lon * 23.0, d.x * 23.0)) - 0.5;
  grad += (along * (gr.x + gr2.x) + up * (gr.y + gr2.y)) * 0.075 * uGrain * (1.0 - uMetal * 0.7);
  vec3 n = normalize(d - grad * 4.6 * bump);
  n = back(n);
  if (dot(n, vec3(0.0, 0.0, 1.0)) < 0.0) n = normalize(n + vec3(0.0, 0.0, 0.3));

  float tone = clamp(m.r + gr.z * 0.16 * uGrain, 0.0, 1.0);
  vec3 col = mix(mix(uShade, uBase, smoothstep(0.02, 0.45, tone)), uLit, smoothstep(0.5, 1.0, tone));
  col = mix(col, mix(uShade, uBase, 0.25), g.b * uVein * 0.75);
  vec3 lichen = mix(vec3(0.47, 0.50, 0.30), vec3(0.72, 0.68, 0.42), gr2.z + 0.5);
  col = mix(col, lichen, m.g * uLichen);
  col *= col; // to light

  float cavity = smoothstep(0.12, 0.60, m.b);
  float low = smoothstep(-0.35, 1.0, s.y);
  float ao = mix(0.45, 1.0, cavity) * (1.0 - 0.62 * low * low);
  float ndl = dot(n, uL);
  float shape = smoothstep(-0.12, 0.35, dot(N, uL));
  float diff = max(0.0, ndl) * shape;
  // Warm where the light runs out.
  vec3 light = uLightC * diff + uLightC * vec3(1.0, 0.45, 0.25) * 0.10 * exp(-pow(dot(N, uL) * 4.0, 2.0));
  light += uSkyC * (0.55 - 0.45 * n.y) * ao;
  light += uEarthC * max(0.0, 0.25 + 0.75 * n.y) * (1.0 - 0.7 * low) * ao;
  vec3 V = vec3(0.0, 0.0, 1.0), H = normalize(uL + V);
  float fres = pow(1.0 - max(0.0, N.z), 4.0);
  float nh = max(0.0, dot(n, H));
  vec3 outc = col * light;
  outc += uLightC * shape * pow(nh, 26.0) * 0.05 * (1.0 - uMetal) * (1.0 + uVein * 3.0);
  if (uMetal > 0.0) {
    vec3 rf = reflect(-V, n);
    float sky = smoothstep(0.15, -0.35, rf.y);
    vec3 env = mix(uEarthC * 0.5, uSkyC * 1.3, sky);
    env += uLightC * smoothstep(0.55, 0.98, dot(rf, uL)) * 1.5;
    env += uSkyC * exp(-rf.y * rf.y * 60.0) * 1.2;
    vec3 tint = mix(uLit * uLit, vec3(1.0), 0.35 * fres + 0.12);
    outc = mix(outc, col * light * 0.45 + tint * env * (0.45 + 0.8 * fres) * ao, uMetal);
  }
  // Light from behind catching the edge.
  outc += (uSkyC * 0.85 + uLightC * 0.25 * smoothstep(-0.3, 0.9, dot(N, uL))) * fres * (1.0 - low) * mix(0.55, 0.18, uMetal);
  outc = outc / (1.0 + max(max(outc.r, outc.g), outc.b) * 0.22);
  outc = sqrt(max(outc, 0.0));
  fragColor = vec4(clamp(outc, 0.0, 1.0) * alpha, alpha);
}
