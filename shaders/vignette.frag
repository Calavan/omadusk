#version 440
// Darker toward the corners.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float much;
  float aspect;
};
void main() {
  vec2 p = (qt_TexCoord0 - 0.5) * vec2(min(aspect, 1.9) / 1.4, 1.15);
  float a = smoothstep(0.25, 0.95, length(p)) * much;
  // Fine noise, so the slope shows no steps.
  a += (fract(sin(dot(qt_TexCoord0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 200.0;
  fragColor = vec4(0.0, 0.0, 0.0, clamp(a, 0.0, 1.0)) * qt_Opacity;
}
