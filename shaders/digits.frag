#version 440
// Digits made of glass (kind 0), cut out of a sheet that covers the screen (kind 1),
// or a lit neon tube in the sheet's color (kind 2).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float kind;
  float u;       // a hundredth of the screen's height
  vec2 screen;
  vec4 spot;     // where this is on the screen: x, y, width, height
  vec4 digits;   // where the mask is, the same way
  vec4 sheet;
  float smoke;   // how dark the glass is, for pale pictures
  vec4 pose;     // the picture's zoom, and how far it has moved in shares of the screen
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D mask;
layout(binding = 3) uniform sampler2D haze;   // the same digits, blurred

float shape(vec2 at) {
  vec2 p = (at - digits.xy) / digits.zw;
  if (p.x <= 0.0 || p.y <= 0.0 || p.x >= 1.0 || p.y >= 1.0) return 0.0;
  return texture(mask, p).a;
}
// The digits' soft shadow at a place.
float shadowAt(vec2 at) {
  vec2 p = (at - digits.xy) / digits.zw;
  if (p.x <= 0.0 || p.y <= 0.0 || p.x >= 1.0 || p.y >= 1.0) return 0.0;
  return texture(haze, p).a;
}
// How much of a small disc around here is digit.
float soft(vec2 at, float r) {
  float sum = 0.0;
  for (int i = 0; i < 24; i++) {
    float a = float(i) * 2.3999632, d = r * sqrt((float(i) + 0.5) / 24.0);
    sum += shape(at + vec2(cos(a), sin(a)) * d);
  }
  return sum / 24.0;
}
// Finer than one step of the screen's colors, so that slopes show no bands.
float grain(vec2 at) { return (fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0; }

void main() {
  vec2 at = spot.xy + qt_TexCoord0 * spot.zw;
  float in_ = shape(at);
  if (kind > 0.5 && kind < 1.5) {
    // The sheet throws a shadow on the picture below it, from the top left.
    float shade = 0.0;
    if (in_ > 0.0) shade = smoothstep(0.0, 0.75, 1.0 - shadowAt(at - vec2(0.5, 0.8) * u)) * 0.62;
    float a = mix(sheet.a, shade, in_);
    fragColor = vec4(sheet.rgb / max(sheet.a, 0.001) * a * (1.0 - in_), a) * qt_Opacity;
    return;
  }
  if (kind > 1.5) {
    // Hottest along the middle of the tube, and colored towards its wall.
    if (in_ <= 0.0) { fragColor = vec4(0.0); return; }
    float deep = smoothstep(0.56, 0.80, shadowAt(at));
    vec3 lamp = mix(sheet.rgb, vec3(1.0), 0.92 * deep);
    fragColor = vec4(lamp * in_, in_) * qt_Opacity;
    return;
  }
  float shadow = shadowAt(at - vec2(0.0, 0.7) * u) * 0.42 * (1.0 - in_);
  if (in_ <= 0.0) { fragColor = vec4(0.0, 0.0, 0.0, max(0.0, shadow + grain(at) * step(0.004, shadow))) * qt_Opacity; return; }
  // Two slopes: a broad one that bends the picture, and a hairline that catches light.
  float s = 0.42 * u, fine = max(0.75, 0.085 * u);
  vec2 slope = vec2(0.0), rim = vec2(0.0);
  if (soft(at, 2.2 * s) < 0.999) slope = vec2(soft(at + vec2(s, 0.0), s) - soft(at - vec2(s, 0.0), s), soft(at + vec2(0.0, s), s) - soft(at - vec2(0.0, s), s));
  if (soft(at, 2.4 * fine) < 0.999) rim = vec2(soft(at + vec2(fine, 0.0), fine) - soft(at - vec2(fine, 0.0), fine), soft(at + vec2(0.0, fine), fine) - soft(at - vec2(0.0, fine), fine));
  vec2 seen = (at + slope * 9.0 * u) / screen;
  seen = (seen - 0.5 - pose.yz) / pose.x + 0.5;
  vec3 color = texture(source, clamp(seen, 0.0, 1.0)).rgb;
  // Clear glass lets the colors through and only lifts them; no milk.
  float gray = dot(color, vec3(0.2126, 0.7152, 0.0722));
  vec3 clear_ = mix(vec3(gray), color, 1.25) * 0.78 + 0.27;
  // Stained glass keeps the lights and darks of what is behind it.
  vec3 stain = sheet.rgb / max(sheet.a, 0.001) * (0.72 + 0.5 * gray);
  color = mix(mix(clear_, color * 0.24, smoke), stain, sheet.a);
  // Light runs along the edge from the top left, and leaves again at the far corner.
  float lit = dot(rim, normalize(vec2(0.6, 0.8)));
  color += (pow(max(lit, 0.0), 1.2) * 0.75 + pow(max(-lit, 0.0), 1.6) * 0.45) * mix(1.0, 0.7, smoke);
  // A breath of shade just inside the wall gives it thickness.
  color *= 1.0 - 0.16 * smoothstep(0.1, 0.9, length(slope)) * (1.0 - min(1.0, length(rim) * 1.5));
  color += grain(at) * 1.5;
  fragColor = vec4(clamp(color, 0.0, 1.0) * in_, max(in_ * 0.97, shadow)) * qt_Opacity;
}
