#version 440
// The wallpaper as seen in gently moving water, calmer toward the top.
// After an edit, run compile-effects.sh.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float aspect;
};
layout(binding = 1) uniform sampler2D source;

float height(vec2 p) {
    return sin(p.y * 34.0 + time * 1.15 + 1.6 * sin(p.x * 3.1 + time * 0.31)) * 0.5
         + sin(p.y * 61.0 - time * 1.6 + 2.1 * sin(p.x * 5.3 - time * 0.23)) * 0.28
         + sin((p.x * 0.8 + p.y) * 23.0 + time * 0.9) * 0.3;
}

void main() {
    vec2 uv = qt_TexCoord0, p = vec2(uv.x * aspect, uv.y);
    float e = 0.004, h = height(p);
    vec2 slope = vec2(height(p + vec2(e, 0.0)) - h, height(p + vec2(0.0, e)) - h) / e;
    float strength = mix(0.35, 1.0, smoothstep(0.0, 1.0, uv.y));
    vec2 bend = vec2(slope.x * 0.00035 + h * 0.0028, slope.y * 0.00019) * strength;
    // Fades out at the edges, so nothing from outside the picture shows.
    vec2 edge = smoothstep(vec2(0.0), vec2(0.03), uv) * smoothstep(vec2(0.0), vec2(0.03), 1.0 - uv);
    vec4 c = texture(source, uv + bend * edge.x * edge.y);
    c.rgb += c.a * max(0.0, slope.y * 0.0011 - 0.012) * strength * edge.y;
    fragColor = c * qt_Opacity;
}
