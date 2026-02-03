#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;      // Görselin boyutları (Width, Height)
uniform float uCount;    // Mozaik yoğunluğu (kare sayısı)
uniform sampler2D uTexture; // Görselin kendisi

out vec4 fragColor;

void main() {
    vec2 pos = FlutterFragCoord().xy;
    vec2 uv = pos / uSize;

    // Kare boyutunu hesapla
    float dx = uCount * (uSize.x / uSize.y);
    float dy = uCount;
    vec2 coord = vec2(dx, dy);

    // UV koordinatlarını "basamakla" (floor)
    vec2 newUV = floor(uv * coord) / coord;

    fragColor = texture(uTexture, newUV);
}