#version 330
in vec3 vertexPosition;
in vec2 vertexTexCoord;
in vec4 vertexColor;
uniform mat4 mvp;

out vec2 maskUV;
out vec2 worldPos;
flat out vec3 ground;

void main() {
  maskUV = vertexTexCoord;
  worldPos = vertexPosition.xy;
  ground = floor(vertexColor.rgb * 255.0 + 0.5) * 16.0;
  gl_Position = mvp * vec4(vertexPosition, 1.0);
}