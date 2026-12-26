#version 330
in vec2 maskUV;
in vec2 worldPos;
flat in vec3 ground;
uniform sampler2D texture0;
out vec4 finalColor;

void main() {
  vec4 mask = texture(texture0, maskUV);
  // the 256x256 ground textures sit side by side at y = 32
  ivec2 pixel = ivec2(vec2(ground.xy) + mod(floor(worldPos), ground.z));
  vec4 color = texelFetch(texture0, pixel, 0);
  bool isHighlight = mask.r == 0.0 && mask.g == 0.0 && mask.b > 0.0;

  if (isHighlight) {
    finalColor = vec4(1.0, 1.0, 1.0, mask.b * mask.a);
  } else {
    finalColor = vec4(color.rgb * mask.rgb, mask.a);
  }
}