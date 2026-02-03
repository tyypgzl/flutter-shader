#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;        // Görselin boyutları
uniform float uRadius;     // Bulanıklık miktarı
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
    vec2 pos = FlutterFragCoord().xy;
    vec2 uv = pos / uSize;
    
    vec4 totalColor = vec4(0.0);
    
    // Basit Box Blur Döngüsü (9x9 kernel gibi davranır ama loop ile)
    // Performans için loop sayısını düşük tutuyoruz.
    // Daha kaliteli blur için loop artırılabilir ama FPS düşebilir.
    float range = uRadius; 
    float count = 0.0;

    for (float x = -2.0; x <= 2.0; x++) {
        for (float y = -2.0; y <= 2.0; y++) {
            vec2 offset = vec2(x, y) * (range / uSize);
            totalColor += texture(uTexture, uv + offset);
            count += 1.0;
        }
    }

    fragColor = totalColor / count;
}