#version 440
// The lock's moving effects, drawn over the wallpaper in the theme's colors.
// After an edit, run compile-effects.sh.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float aspect;
    int kind;
    vec4 ink;
    vec4 accent;
};

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 71.7)); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float cloud(vec2 p) {
    float sum = 0.0, size = 0.5;
    for (int i = 0; i < 5; i++) { sum += size * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1; size *= 0.5; }
    return sum;
}
// Color with its strength; layers add up.
vec4 glow(vec3 color, float a) { a = clamp(a, 0.0, 1.0); return vec4(color * a, a); }
// The same, but it brightens what is behind it, as light does.
vec4 shine(vec3 color, float a) { a = clamp(a, 0.0, 1.0); return vec4(color * a, a * 0.35); }

vec4 snow(vec2 p) {
    float a = 0.0;
    for (int i = 0; i < 6; i++) {
        float n = float(i), scale = mix(5.0, 20.0, n / 5.0);
        vec2 q = p * scale;
        q.y -= time * mix(0.75, 1.5, n / 5.0);
        q.x += sin(time * 0.35 + n * 1.7) * 0.5 + sin(q.y * 0.5 + n) * 0.25 + n * 7.3;
        vec2 cell = floor(q), r = hash2(cell + n * 19.0);
        float size = 0.05 + 0.09 * hash(cell + 5.0 + n);
        a += smoothstep(size, size * 0.15, length(fract(q) - 0.5 - (r - 0.5) * 0.7)) * mix(0.85, 0.35, n / 5.0) * step(0.35, r.x);
    }
    return glow(ink.rgb, a);
}

vec4 fireflies(vec2 p) {
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 34; i++) {
        float n = float(i);
        vec2 r = hash2(vec2(n, 3.0)), s = hash2(vec2(n, 9.0));
        vec2 at = vec2(r.x * aspect, 0.25 + r.y * 0.72);
        at += vec2(sin(time * (0.12 + s.x * 0.2) + n) * 0.13 + sin(time * 0.47 + n * 2.0) * 0.025, cos(time * (0.1 + s.y * 0.2) + n * 1.3) * 0.08);
        float d = length(p - at), beat = pow(0.5 + 0.5 * sin(time * (0.6 + s.x) + n * 4.0), 2.0);
        float size = 0.0028 + 0.0026 * s.y;
        sum += shine(mix(accent.rgb, vec3(1.0, 0.85, 0.35), 0.88), (smoothstep(size * 1.4, size * 0.4, d) + 0.6 * exp(-d * d / (size * size * 34.0))) * beat);
    }
    return sum;
}

vec4 embers(vec2 p) {
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 5; i++) {
        float n = float(i), scale = mix(4.5, 14.0, n / 4.0);
        vec2 q = p * scale;
        q.y += time * mix(0.55, 1.5, n / 4.0);
        q.x += sin(q.y * 0.7 + n * 2.0) * 0.4 + sin(time * 0.3 + n) * 0.4 + n * 11.0;
        vec2 cell = floor(q), r = hash2(cell + n * 31.0);
        float size = 0.035 + 0.05 * hash(cell + 2.0), d = length((fract(q) - 0.5 - (r - 0.5) * 0.6) * vec2(1.0, 0.75));
        float flicker = 0.55 + 0.45 * sin(time * (3.0 + r.x * 5.0) + r.y * 40.0);
        float a = (smoothstep(size, size * 0.2, d) + 0.3 * exp(-d * d / (size * size * 7.0))) * flicker * step(0.55, r.y);
        sum += shine(mix(accent.rgb, vec3(1.0, 0.52, 0.16), 0.88), 1.5 * a * smoothstep(-0.1, 0.8, p.y));
    }
    return sum;
}

vec4 aurora(vec2 p) {
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 4; i++) {
        float n = float(i), x = p.x * (0.9 + n * 0.22);
        float line = 0.36 + n * 0.055 + 0.11 * sin(x * 1.7 + time * 0.13 + n * 1.9) + 0.09 * (noise(vec2(x * 1.6 - time * 0.09, n * 9.0)) - 0.5);
        float up = line - p.y;
        float rays = 0.45 + 0.55 * noise(vec2(x * 16.0 + time * 0.35 + n * 5.0, time * 0.16 + n));
        float a = smoothstep(-0.025, 0.02, up) * exp(-max(up, 0.0) * 6.5) * rays * (0.45 + 0.55 * noise(vec2(x * 1.3 + time * 0.07, n * 3.0 + 8.0)));
        vec3 color = mix(accent.rgb, mix(vec3(0.25, 0.95, 0.65), vec3(0.6, 0.35, 0.95), clamp(up * 3.5, 0.0, 1.0)), 0.5);
        sum += shine(color, a * 0.95);
    }
    return sum;
}

vec4 fog(vec2 p) {
    float a = cloud(p * vec2(1.5, 2.8) + vec2(-time * 0.055, time * 0.012));
    a += cloud(p * vec2(2.4, 4.2) + vec2(-time * 0.1, 7.0)) * 0.6;
    return glow(mix(ink.rgb, vec3(0.8), 0.4), smoothstep(0.48, 1.05, a) * mix(0.25, 0.85, smoothstep(0.1, 0.9, p.y)));
}

vec4 waves(vec2 p) {
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 9; i++) {
        float n = float(i);
        float y = 0.68 + (n - 4.0) * 0.022 + sin(p.x * (1.5 + n * 0.07) + time * (0.22 + n * 0.018) + n * 0.45) * (0.055 + n * 0.007)
                + sin(p.x * 3.4 - time * 0.17 + n * 0.8) * 0.018;
        float d = abs(p.y - y);
        sum += shine(mix(accent.rgb, ink.rgb, 0.2 + n / 13.0), 0.75 * smoothstep(0.0032, 0.0008, d) + 0.2 * exp(-d * 45.0));
    }
    return sum;
}

vec4 warp(vec2 p) {
    vec2 c = p - vec2(aspect * 0.5, 0.5);
    float a = 0.0, r = length(c), angle = atan(c.y, c.x) / 6.2831853 + 0.5;
    for (int i = 0; i < 4; i++) {
        float n = float(i), lanes = 70.0 + n * 34.0, lane = floor(angle * lanes);
        vec2 h = hash2(vec2(lane, n * 13.0));
        float z = fract(h.x + time * (0.07 + 0.1 * h.y)), at = z * z * 1.25;
        float width = abs(fract(angle * lanes) - 0.5) / lanes * 6.2831853 * r;
        float tail = smoothstep(at - 0.015 - 0.17 * z * z, at, r) * step(r, at);
        a += tail * smoothstep(0.0012 + 0.003 * z, 0.0003, width) * smoothstep(0.02, 0.2, r) * step(0.45, hash(vec2(lane, n + 40.0)));
    }
    return shine(mix(ink.rgb, accent.rgb, 0.2), a * 1.3);
}

vec4 bokeh(vec2 p) {
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 20; i++) {
        float n = float(i);
        vec2 r = hash2(vec2(n, 21.0)), s = hash2(vec2(n, 33.0));
        float size = 0.028 + 0.075 * s.x * s.x;
        vec2 at = vec2(fract(r.x + time * (s.y - 0.5) * 0.009) * (aspect + 0.3) - 0.15, fract(r.y - time * (0.004 + 0.007 * s.x)) * 1.3 - 0.15);
        float d = length(p - at) / size;
        float a = smoothstep(1.0, 0.86, d) * (0.5 + 0.5 * smoothstep(0.55, 0.97, d));
        sum += shine(mix(accent.rgb, ink.rgb, 0.15 + s.y * 0.6), a * (0.2 + 0.34 * (0.5 + 0.5 * sin(time * (0.25 + s.y * 0.4) + n * 2.0))));
    }
    return sum;
}

// A forked bolt from the top edge; "seed" picks its shape. x: the bolt, y: its glow.
vec2 bolt(vec2 p, float seed, float foot) {
    float start = aspect * (0.15 + 0.7 * hash(vec2(seed, 1.0)));
    float x = start + (noise(vec2(p.y * 5.0, seed)) - 0.5) * 0.34 * p.y + (noise(vec2(p.y * 21.0, seed + 9.0)) - 0.5) * 0.06
            + (noise(vec2(p.y * 70.0, seed + 5.0)) - 0.5) * 0.014 + (hash(vec2(seed, 4.0)) - 0.5) * 0.3 * p.y;
    float fork = 0.18 + 0.25 * hash(vec2(seed, 2.0)), side = hash(vec2(seed, 3.0)) > 0.5 ? 1.0 : -1.0;
    float branch = x + side * (p.y - fork) * 0.7 + (noise(vec2(p.y * 26.0, seed + 30.0)) - 0.5) * 0.06;
    float d = abs(p.x - x), e = p.y > fork && p.y < fork + 0.24 ? abs(p.x - branch) : 1.0;
    float inside = smoothstep(foot, foot - 0.12, p.y);
    float core = smoothstep(0.0036 * (1.2 - p.y), 0.0006, d) + 0.7 * smoothstep(0.002, 0.0004, e) * smoothstep(fork + 0.24, fork, p.y);
    return vec2(core, 0.4 * exp(-d * 30.0) + 0.15 * exp(-e * 45.0)) * inside;
}

// Heavy rain under dark clouds, with lightning every several seconds. A strike
// brightens twice at most, well under the rate that can trouble people.
vec4 storm(vec2 p) {
    float slot = floor(time / 7.0), at = 1.0 + 4.5 * hash(vec2(slot, 6.0)), since = time - slot * 7.0 - at;
    float strike = since < 0.0 ? 0.0 : exp(-since * 5.0) + 0.6 * step(0.28, since) * exp(-max(since - 0.28, 0.0) * 4.0);
    float clouds = cloud(p * vec2(1.5, 3.2) + vec2(time * 0.05, time * 0.01));
    float cover = clamp(0.34 + smoothstep(0.62, 0.0, p.y) * (0.2 + 0.75 * clouds), 0.0, 0.93);
    vec3 sky = mix(vec3(0.02, 0.03, 0.055), vec3(0.23, 0.26, 0.33), clouds * clouds * smoothstep(0.7, 0.0, p.y));
    vec4 c = vec4(sky * cover, cover * (1.0 - 0.45 * strike));
    c.rgb += vec3(0.62, 0.7, 0.95) * strike * (0.13 + 0.5 * clouds * smoothstep(0.75, 0.0, p.y));
    vec2 b = bolt(p, slot + 3.0, 0.5 + 0.35 * hash(vec2(slot, 8.0)));
    c += shine(vec3(0.86, 0.91, 1.0), b.x * smoothstep(0.0, 0.35, strike)) + shine(vec3(0.55, 0.65, 1.0), b.y * strike);
    for (int i = 0; i < 4; i++) {
        float n = float(i), columns = mix(34.0, 95.0, n / 3.0);
        vec2 q = vec2((p.x + p.y * 0.17) * columns + n * 13.0, p.y);
        float column = floor(q.x), h = hash(vec2(column, n + 2.0));
        float y = fract(q.y * (0.9 + n * 0.35) - time * (1.75 - n * 0.18) * (0.85 + 0.3 * h) + h * 17.0);
        float streak = smoothstep(0.80, 0.985, y) * step(y, 0.985) * smoothstep(0.075 + n * 0.02, 0.01, abs(fract(q.x) - 0.5));
        c += shine(mix(ink.rgb, vec3(0.72, 0.8, 0.95), 0.7), streak * step(0.35, h) * mix(0.62, 0.26, n / 3.0) * (1.0 + strike));
    }
    return c;
}

// One strike as the lock opens: time runs from 0 to 1.
vec4 unlockStrike(vec2 p) {
    float flash = exp(-time * 7.0) * 0.6 + 0.35 * step(0.3, time) * exp(-max(time - 0.3, 0.0) * 9.0);
    vec2 b = bolt(p, floor(ink.a * 97.0) + 2.0, 1.15);
    float fade = 1.0 - smoothstep(0.45, 0.95, time);
    return shine(vec3(0.8, 0.87, 1.0), flash * fade) + shine(vec3(0.95, 0.97, 1.0), b.x * fade) + shine(vec3(0.6, 0.7, 1.0), b.y * 1.6 * fade);
}

void main() {
    vec2 p = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y);
    vec4 c = kind == 1 ? snow(p) : kind == 2 ? fireflies(p) : kind == 3 ? embers(p) : kind == 4 ? aurora(p)
           : kind == 5 ? fog(p) : kind == 6 ? waves(p) : kind == 7 ? warp(p) : kind == 8 ? bokeh(p)
           : kind == 9 ? storm(p) : kind == 10 ? unlockStrike(p) : vec4(0.0);
    c.a = min(c.a, 1.0);
    c.rgb = min(c.rgb, vec3(1.0));
    // A little grain hides the steps in soft gradients.
    c.rgb += (hash(gl_FragCoord.xy + fract(time)) - 0.5) / 255.0 * step(0.002, c.a);
    fragColor = clamp(c, 0.0, 1.0) * qt_Opacity;
}
