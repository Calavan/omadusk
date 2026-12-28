#version 440
// Drawn scenes in the theme's colors: 0 hills under the sun and moon, 1 a city
// at night across the water, 2 a warm glow in a dark room, 3 a ringed planet,
// 4 a striped sun over a grid, 5 waves, 6 graph paper, 7 nothing but a soft light.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float time;
  float aspect;
  float px;     // the height of one pixel
  float hour;
  int kind;
  vec4 base;
  vec4 ink;
  vec4 accent;
};

float dot2(vec2 v) { return dot(v, v); }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float noise(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash1(i), hash1(i + 1.0), f); }
float noise2(vec2 x) {
  vec2 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float clouds(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; ++i) { v += a * noise2(p); p = p * 2.03 + 7.1; a *= 0.5; } return v; }
vec3 deepen(vec3 c, float most) { float l = max(c.r, max(c.g, c.b)); return l > most ? c * most / l : c; }

vec3 stars(vec2 p, float much) {
  vec2 g = p * 70.0, c = floor(g);
  float h = hash(c);
  vec2 at = vec2(hash(c + 3.1), hash(c + 7.7)) * 0.7 + 0.15;
  float d = length(fract(g) - at);
  float twinkle = 0.65 + 0.35 * sin(time * (0.5 + h * 1.5) + h * 40.0);
  return vec3(0.9, 0.95, 1.0) * step(0.9, h) * smoothstep(0.09, 0.0, d) * (0.3 + fract(h * 91.0)) * twinkle * much;
}

vec3 hills(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, 1.0 - uv.y);
  // 0 at night, 1 by day, and warm in between.
  float day = smoothstep(5.0, 8.0, hour) * (1.0 - smoothstep(17.0, 20.0, hour));
  float dusk = exp(-pow((hour - 6.6) / 1.2, 2.0)) + exp(-pow((hour - 18.4) / 1.4, 2.0));
  vec3 night = deepen(base.rgb, 0.16) + accent.rgb * 0.07;
  vec3 top = mix(night * 0.75, mix(accent.rgb, base.rgb, 0.55) * 0.75, day);
  vec3 low = mix(night + accent.rgb * 0.42, mix(accent.rgb, vec3(1.0), 0.45) * 0.86, day);
  low = mix(low, mix(accent.rgb, vec3(1.0, 0.56, 0.32), 0.65), clamp(dusk, 0.0, 1.0) * 0.8);
  float up = smoothstep(0.22, 1.0, p.y);
  vec3 sky = mix(low, top, pow(up, 0.7));
  sky += stars(p + vec2(time * 0.0006, 0.0), (1.0 - day) * smoothstep(0.3, 0.7, p.y));

  // The sun crosses by day and the moon by night, from side to side.
  bool sun = hour >= 6.0 && hour < 19.0;
  float t = sun ? (hour - 6.0) / 13.0 : (hour < 6.0 ? hour + 5.0 : hour - 19.0) / 11.0;
  vec2 o = vec2(mix(-0.36, 0.36, t) * aspect, 0.30 + 0.52 * sin(t * 3.14159));
  float d = length(p - o);
  vec3 lamp = sun ? mix(vec3(1.0, 0.93, 0.8), accent.rgb, 0.12) : mix(vec3(0.93, 0.95, 1.0), accent.rgb, 0.15);
  float size = sun ? 0.052 : 0.042;
  float disc = smoothstep(size + px * 1.5, size, d);
  if (!sun) disc *= 1.0 - 0.14 * smoothstep(0.35, 0.7, clouds(p * 26.0 + 3.0));
  sky += lamp * (exp(-d * 7.0) * 0.30 + exp(-d * 24.0) * 0.35);
  sky = mix(sky, lamp, disc);
  float c = smoothstep(0.52, 0.85, clouds(vec2(p.x * 1.3 + time * 0.006, p.y * 5.0)));
  sky = mix(sky, mix(low, lamp, 0.4), c * 0.24 * smoothstep(0.25, 0.5, p.y));

  // Ridges, far to near. The far ones are nearly sky; nearer ones slide by faster.
  vec3 color = sky;
  vec3 ground = mix(deepen(base.rgb, 0.10) * 0.7, mix(accent.rgb * 0.30, base.rgb, 0.35) * 0.8, day * 0.6);
  for (int i = 0; i < 6; ++i) {
    float k = float(i) / 5.0;
    float x = p.x * mix(1.5, 0.75, k) + time * mix(0.0012, 0.011, k * k) + float(i) * 17.3;
    float ridge = noise(x * 1.7) * 0.6 + noise(x * 4.1 + 5.0) * 0.27 + noise(x * 10.3) * 0.10 * (1.0 - k * 0.4) + noise(x * 27.0) * 0.035;
    float h = mix(0.33, -0.035, k) + ridge * mix(0.17, 0.21, k);
    float in_ = smoothstep(h + px * 1.2, h - px * 1.2, p.y);
    vec3 far = mix(low, ground, pow(k, 0.65) * 0.94 + 0.10);
    // Mist gathers at the foot of each ridge, and the lamp catches its crest.
    far = mix(far, low, (1.0 - k) * 0.55 * smoothstep(0.0, 0.17, h - p.y));
    far += lamp * exp(-abs(p.x - o.x) * 2.4) * smoothstep(0.02, 0.0, h - p.y) * 0.10 * (1.0 - k * 0.6);
    color = mix(color, far, in_);
  }
  return color;
}

// One row of buildings, near = 0..1. Returns their color, and coverage in a.
vec4 row(vec2 p, float near, float seed) {
  float wide = mix(0.050, 0.125, near), x = p.x + seed * 3.7;
  float id = floor(x / wide), f = fract(x / wide);
  float a = hash(vec2(id, seed)), b = hash(vec2(id, seed + 9.0));
  float gap = mix(0.0, 0.10, step(0.6, b));
  float tall = mix(0.15, 0.08, near) + mix(0.21, 0.27, near) * a * a;
  // A few have a stepped top, and a mast.
  float mid = step(0.2, f) * step(f, 0.8);
  tall += mid * step(0.55, b) * 0.03;
  float mast = step(0.75, a) * step(abs(f - 0.5), 0.016) * 0.07;
  float in_ = step(gap * 0.5, f) * step(f, 1.0 - gap * 0.5) * smoothstep(tall + px, tall - px, p.y);
  in_ = max(in_, step(p.y, tall + mast) * step(0.0, mast - 0.001));
  vec3 wall = mix(deepen(base.rgb, 0.15) + accent.rgb * mix(0.11, 0.015, near), deepen(base.rgb, 0.07), near * 0.8);
  // Windows.
  vec2 cell = vec2(mix(0.0085, 0.0125, near), mix(0.0125, 0.0185, near));
  vec2 g = vec2((f - gap * 0.5) * wide, p.y) / cell, w = floor(g), q = fract(g);
  float who = hash(w + vec2(id * 7.0, seed * 13.0));
  float shift = floor(time / 30.0 + who * 9.0);
  float on = step(mix(0.80, 0.66, near) - b * 0.18, hash(vec2(who * 57.0, shift)));
  float soft = px / cell.x * 0.7;
  float pane = smoothstep(0.24 - soft, 0.24 + soft, q.x) * smoothstep(0.80 + soft, 0.80 - soft, q.x)
             * smoothstep(0.28 - soft, 0.28 + soft, q.y) * smoothstep(0.74 + soft, 0.74 - soft, q.y);
  pane *= step((w.y + 1.0) * cell.y, tall - 0.006) * step(gap * 0.5 + 0.04, f) * step(f, 0.96 - gap * 0.5) * step(0.012, p.y);
  vec3 lamp = mix(vec3(1.0, 0.76, 0.42), mix(accent.rgb, vec3(1.0), 0.35), step(0.72, hash(w * 1.7 + id)));
  vec3 color = wall + lamp * pane * on * mix(0.38, 0.95, near) * (0.55 + 0.45 * who);
  // A red light on the masts.
  float beat = smoothstep(0.4, 1.0, sin(time * 1.6 + id * 2.0));
  vec2 tip = vec2((f - 0.5) * wide, p.y - tall - 0.07);
  color += vec3(1.0, 0.15, 0.1) * step(0.75, a) * exp(-dot2(tip * 210.0)) * beat;
  return vec4(color, clamp(in_ + step(0.75, a) * exp(-dot2(tip * 260.0)) * beat, 0.0, 1.0));
}

vec3 skyline(vec2 p) {
  vec3 low = deepen(base.rgb, 0.17) + accent.rgb * 0.30, top = deepen(base.rgb, 0.09);
  vec3 color = mix(low, top, pow(smoothstep(0.0, 0.72, p.y), 0.6));
  color += stars(p, 0.8 * smoothstep(0.25, 0.6, p.y));
  vec2 o = vec2(aspect * 0.30, 0.50);
  float d = length(p - o);
  vec3 moon = mix(vec3(1.0, 0.96, 0.88), accent.rgb, 0.12);
  color += moon * exp(-d * 9.0) * 0.24;
  color = mix(color, moon * (0.94 - 0.16 * smoothstep(0.35, 0.7, clouds(p * 24.0))), smoothstep(0.062 + px, 0.062 - px, d));
  color = mix(color, low * 1.1, 0.30 * smoothstep(0.5, 0.85, clouds(vec2(p.x * 1.4 + time * 0.005, p.y * 6.0))));
  for (int i = 0; i < 4; ++i) {
    float k = float(i) / 3.0;
    vec4 r = row(p, k, float(i) + 2.0);
    color = mix(color, r.rgb, r.a);
    color = mix(color, low, 0.13 * (1.0 - k) * smoothstep(0.24, 0.0, p.y));
  }
  return color;
}

vec3 city(vec2 uv) {
  float shore = 0.23;
  vec2 p = vec2((uv.x - 0.5) * aspect, 1.0 - uv.y - shore);
  if (p.y >= 0.0) return skyline(p);
  // The water: the same again upside down, drawn out and broken by small waves.
  float deep = -p.y / shore;
  float wave = noise2(vec2(p.x * 7.0, p.y * 190.0 / (0.35 + deep) + time * 0.9)) - 0.5;
  float fine = noise2(vec2(p.x * 26.0 + time * 0.2, p.y * 420.0 - time * 1.3)) - 0.5;
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 4; ++i) {
    float s = (float(i) - 1.5) * 0.024 * (0.25 + deep);
    sum += skyline(vec2(p.x + wave * 0.013 * (0.3 + deep) + fine * 0.003, -p.y * 1.9 + s + wave * 0.016));
  }
  vec3 color = sum / 4.0 * mix(1.0, 0.5, deep) + accent.rgb * 0.014;
  color += fine * 0.022;
  return mix(color, deepen(base.rgb, 0.05), smoothstep(0.012, 0.0, -p.y) * 0.7);
}

vec3 room(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.44);
  vec3 dark = deepen(base.rgb, 0.075);
  float breath = 1.0 + 0.04 * sin(time * 0.5) + 0.02 * sin(time * 1.9);
  float glow = exp(-dot2(p * vec2(1.15, 1.9)) * 2.4) * breath;
  vec3 color = dark * 0.55 + accent.rgb * glow * 0.20;
  // A table top that catches some of the light.
  float t = uv.y - 0.60;
  if (t > 0.0) {
    float grain = noise2(vec2(p.x * 2.2, t * 130.0)) * 0.6 + noise2(vec2(p.x * 9.0, t * 420.0)) * 0.4;
    vec3 wood = dark * 0.8 + accent.rgb * (0.09 + 0.15 * grain) * exp(-dot2(vec2(p.x * 1.0, t * 3.6)) * 2.2) * breath;
    color = mix(color, wood, smoothstep(0.0, 0.004, t));
  }
  return color;
}

vec3 planet(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, 0.5 - uv.y);
  vec3 dark = deepen(base.rgb, 0.045);
  vec2 q = p + vec2(time * 0.0012, time * 0.0004);
  float dust = clouds(q * 2.2 + clouds(q * 3.0) * 1.2);
  vec3 color = dark + accent.rgb * 0.20 * smoothstep(0.45, 0.95, dust) + ink.rgb * 0.03 * smoothstep(0.55, 0.9, clouds(q * 5.0 + 9.0));
  color += stars(q, 1.0) + stars(q * 0.55 + 4.0, 0.9);
  vec2 o = vec2(aspect * 0.24, 0.02), d = p - o;
  float R = 0.27, r = length(d);
  // The ring lies tilted: squash across it to turn its ellipse into a circle.
  float a = -0.38; mat2 turn = mat2(cos(a), -sin(a), sin(a), cos(a));
  vec2 e = turn * d; float k = length(vec2(e.x, e.y / 0.24));
  float t = (k - R * 1.28) / (R * 0.98);
  float band = smoothstep(0.0, 0.03, t) * smoothstep(1.0, 0.94, t) * (0.35 + 0.65 * noise(t * 34.0)) * (1.0 - 0.85 * smoothstep(0.02, 0.0, abs(t - 0.62)));
  vec3 light = normalize(vec3(-0.75, 0.45, 0.42));
  vec3 ringed = mix(accent.rgb, ink.rgb, 0.45) * band;
  // The planet's shadow falls on the ring behind it.
  float shade = smoothstep(R * 0.8, R * 1.05, length(d - light.xy * dot(d, light.xy) / dot(light.xy, light.xy))) ;
  shade = dot(d, light.xy) < 0.0 ? shade : 1.0;
  float front = step(e.y, 0.0);
  color += ringed * 0.75 * shade * (1.0 - front);
  float ball = smoothstep(R + px, R - px, r);
  if (r < R + 0.01) {
    vec3 n = vec3(d / R, sqrt(max(0.0, 1.0 - dot2(d / R))));
    vec2 s = turn * d / R;
    float swirl = clouds(vec2(s.x * 1.3 / (0.35 + n.z) + time * 0.012, s.y * 7.0));
    float belts = 0.5 + 0.5 * sin(s.y * 17.0 + swirl * 5.0);
    vec3 skin = mix(accent.rgb * 0.62, mix(accent.rgb, ink.rgb, 0.55), belts * 0.65 + swirl * 0.35);
    float lit = pow(clamp(dot(n, light) * 1.15 + 0.06, 0.0, 1.0), 0.85);
    vec3 globe = skin * (lit + 0.015);
    // The ring's shadow, a thin dark band across the lit side.
    globe *= 1.0 - 0.5 * exp(-dot2(vec2((s.y - 0.10) * 13.0, 0.0)));
    globe += accent.rgb * pow(1.0 - n.z, 3.0) * lit * 0.8;
    color = mix(color, globe, ball);
  }
  color += accent.rgb * exp(-max(r - R, 0.0) * 22.0) * 0.16 * (1.0 - ball) * smoothstep(-0.3, 0.3, dot(normalize(d), normalize(light.xy)));
  color = mix(color, ringed * 0.95, band * front * 0.86);
  return color;
}

vec3 drive(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, 0.42 - uv.y + 0.18);   // the horizon at 60% down
  // A pale or greenish accent makes a sad sunset; it is only a hint then.
  float lively = max(accent.r, max(accent.g, accent.b)) - min(accent.r, min(accent.g, accent.b));
  vec3 hot = mix(accent.rgb, vec3(1.0, 0.25, 0.55), mix(0.85, 0.35, clamp(lively * 1.6 - 0.2, 0.0, 1.0) * step(accent.g, accent.r))), gold = mix(accent.rgb, vec3(1.0, 0.78, 0.35), 0.7);
  vec3 dark = deepen(base.rgb, 0.07);
  if (p.y > 0.0) {
    vec3 color = mix(mix(dark, hot, 0.55), dark, pow(smoothstep(0.0, 0.5, p.y), 0.55));
    color += stars(p, 0.8 * smoothstep(0.15, 0.45, p.y));
    vec2 d = p - vec2(0.0, 0.13);
    float r = length(d), R = 0.21;
    color += hot * exp(-max(r - R, 0.0) * 8.0) * 0.35;
    // Stripes that grow toward the bottom.
    float h = (d.y + R) / (2.0 * R), cut = fract(h * 11.0 - time * 0.05);
    float gap = mix(0.55, 0.0, smoothstep(0.0, 0.62, h));
    float body = smoothstep(R + px, R - px, r) * smoothstep(gap - 0.04, gap + 0.04, cut);
    color = mix(color, mix(hot, gold, smoothstep(0.1, 0.9, h)) * 1.05, body);
    // Far hills.
    float x = p.x * 3.0, hill = (noise(x + 8.0) * 0.5 + noise(x * 2.7) * 0.3 + noise(x * 7.0) * 0.1) * 0.10 * smoothstep(0.10, 0.75, abs(p.x));
    float in_ = smoothstep(hill + px, hill - px, p.y);
    color = mix(color, dark * 0.8 + hot * 0.05, in_);
    color += hot * smoothstep(px * 2.5, 0.0, abs(p.y - hill)) * 0.5 * step(0.004, hill);
    return color;
  }
  float deep = 0.09 / (-p.y + 0.004);
  vec2 g = vec2(p.x * deep * 5.5, deep * 3.2 + time * 0.35);
  vec2 w = vec2(px * deep * 5.5, px * deep * deep * 36.0) * 1.2 + 0.018;
  vec2 q = abs(fract(g - 0.5) - 0.5);
  float line = max(smoothstep(w.x, 0.0, q.x) , smoothstep(w.y, 0.0, q.y));
  line *= exp(-deep * 0.17);
  float halo = max(exp(-q.x * 9.0), exp(-q.y * 9.0)) * exp(-deep * 0.3) * 0.12;
  vec3 color = dark * 0.7 + hot * exp(p.y * 16.0) * 0.42;
  color += gold * exp(-abs(p.x) * 5.0) * exp(p.y * 7.0) * 0.12;
  return color + mix(hot, accent.rgb, 0.25) * (line * 0.85 + halo);
}

vec3 waves(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, 1.0 - uv.y);
  bool light = dot(base.rgb, vec3(0.33)) > 0.5;
  vec3 color = mix(base.rgb, mix(base.rgb, accent.rgb, 0.22), smoothstep(1.0, 0.2, p.y));
  color += accent.rgb * exp(-dot2((p - vec2(0.0, 0.62)) * vec2(1.0, 1.8)) * 3.0) * 0.07;
  for (int i = 0; i < 6; ++i) {
    float k = float(i) / 5.0, s = time * mix(0.05, 0.16, k);
    float h = mix(0.50, 0.07, k) + 0.030 * sin(p.x * mix(3.4, 2.0, k) + s + float(i) * 1.9) + 0.016 * sin(p.x * mix(7.0, 4.6, k) - s * 1.4 + float(i) * 4.1);
    float in_ = smoothstep(h + px, h - px, p.y);
    vec3 sea = mix(mix(base.rgb, accent.rgb, 0.50 - 0.05 * k), light ? mix(base.rgb, accent.rgb, 0.85) : base.rgb * 0.55 + accent.rgb * 0.08, k * 0.85);
    sea += (ink.rgb - sea) * 0.16 * exp(-(h - p.y) * 70.0) * (1.0 - 0.4 * k);
    color = mix(color, sea, in_ * 0.92);
  }
  return color;
}

vec3 paper(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);
  vec3 color = mix(base.rgb, accent.rgb, 0.13) - 0.03 * dot2(p);
  vec2 q = abs(fract(p * 40.0) - 0.5), b = abs(fract(p * 8.0) - 0.5);
  float w = px * 40.0, v = px * 8.0;
  color = mix(color, accent.rgb, 0.10 * max(smoothstep(0.5 - w, 0.5, q.x), smoothstep(0.5 - w, 0.5, q.y)));
  color = mix(color, accent.rgb, 0.24 * max(smoothstep(0.5 - v * 1.4, 0.5, b.x), smoothstep(0.5 - v * 1.4, 0.5, b.y)));
  // A drawing in the corner that turns as slowly as a watch.
  vec2 o = p - vec2(aspect * 0.24, 0.02); float r = length(o), a = atan(o.y, o.x), t = time * 0.02, line = 0.0;
  for (int i = 0; i < 4; ++i) line = max(line, smoothstep(px * 1.3, 0.0, abs(r - (0.09 + 0.085 * float(i)))) * (i == 2 ? step(0.5, fract((a + t) * 12.0 / 3.14159)) : 1.0));
  float teeth = 0.305 + 0.012 * smoothstep(-0.25, 0.25, sin((a - t) * 36.0));
  line = max(line, smoothstep(px * 1.6, 0.0, abs(r - teeth)));
  line = max(line, 0.7 * smoothstep(px * 1.2, 0.0, min(abs(o.x), abs(o.y))) * step(r, 0.42) * step(0.35, fract((abs(o.x) + abs(o.y)) * 22.0)));
  float spoke = abs(mod(a - t, 1.0472) - 0.5236) * r;
  line = max(line, smoothstep(px * 1.3, 0.0, spoke) * step(0.09, r) * step(r, 0.26));
  return mix(color, mix(accent.rgb, ink.rgb, 0.35), line * 0.55);
}

vec3 calm(vec2 uv) {
  vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.42);
  bool light = dot(base.rgb, vec3(0.33)) > 0.5;
  vec3 color = base.rgb * (light ? 1.0 : 0.82);
  float glow = exp(-dot2(p * vec2(0.9, 1.5)) * 2.6) * (1.0 + 0.10 * sin(time * 0.35));
  return mix(color, accent.rgb, glow * (light ? 0.10 : 0.09));
}

void main() {
  vec2 uv = qt_TexCoord0;
  vec3 color = kind == 0 ? hills(uv) : kind == 1 ? city(uv) : kind == 2 ? room(uv) : kind == 3 ? planet(uv) : kind == 4 ? drive(uv)
    : kind == 5 ? waves(uv) : kind == 6 ? paper(uv) : calm(uv);
  // A little grain, so that dark slopes of color do not show steps.
  color += (hash(qt_TexCoord0 * 917.0 + fract(time) * 0.0) - 0.5) / 160.0;
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0) * qt_Opacity;
}
