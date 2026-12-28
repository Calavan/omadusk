#version 440
// A pane of frosted glass: the soft wallpaper behind it, tinted, with a light edge.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float radius;
  vec2 screen;
  vec4 spot;    // x, y, width, height on the screen
  vec4 tint;
  vec4 edge;
  vec4 pose;    // the picture's zoom, and how far it has moved in shares of the screen
};
layout(binding = 1) uniform sampler2D source;

void main() {
  vec2 size = spot.zw, p = qt_TexCoord0 * size - size * 0.5;
  vec2 d = abs(p) - size * 0.5 + radius;
  float away = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - radius;
  float inside = clamp(0.5 - away, 0.0, 1.0);
  // Glass bends what is behind it a little near its rim.
  float rim = smoothstep(-radius * 0.9, 0.0, away);
  vec2 at = (spot.xy + qt_TexCoord0 * size - normalize(p + 0.001) * rim * rim * radius * 0.9) / screen;
  at = (at - 0.5 - pose.yz) / pose.x + 0.5;
  vec3 color = texture(source, at).rgb;
  float a = tint.a > 0.0 ? tint.a : 1.0;
  color = mix(color, tint.rgb / a, a);
  // Lit from above.
  float line = smoothstep(-1.6, -0.6, away) * (0.55 + 0.9 * (1.0 - qt_TexCoord0.y));
  color += (1.0 - qt_TexCoord0.y) * 0.025;
  color = mix(color, edge.rgb / max(edge.a, 0.001), clamp(edge.a * line, 0.0, 1.0));
  // Finer than one step of the screen's colors, so that the soft picture shows no bands.
  color += (fract(sin(dot(floor(spot.xy + qt_TexCoord0 * size), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 170.0;
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0) * inside * qt_Opacity;
}
