#include <flutter/runtime_effect.glsl>

// Uniforms
uniform vec2 iResolution;       // 0,1 — viewport size
uniform float iScrollOffset;    // 2   — normalised scroll position (0..1)
uniform float iDistortionZone;  // 3   — height ratio of the distortion band (e.g. 0.25)
uniform sampler2D iTexture;     // 4   — the child snapshot

out vec4 fragColor;

void main() {
    vec2 fragCoord = FlutterFragCoord().xy;
    vec2 uv = fragCoord / iResolution;

    // ── Distortion zone: bottom portion of the screen ──
    // zoneStart is where the effect begins (e.g. 0.75 means bottom 25%)
    float zoneStart = 1.0 - iDistortionZone;

    if (uv.y > zoneStart) {
        // How far into the zone we are (0 at top edge → 1 at very bottom)
        float progress = (uv.y - zoneStart) / iDistortionZone;

        // ── 1. Vertical stretch: pull UVs upward (smears the image down) ──
        float stretchAmount = progress * progress * 0.15 * (1.0 + iScrollOffset * 0.5);
        float stretchedY = uv.y - stretchAmount;

        // ── 2. Subtle horizontal wobble for organic feel ──
        float wobble = sin(uv.y * 30.0 + iScrollOffset * 6.28) * 0.003 * progress;
        float stretchedX = uv.x + wobble;

        vec2 distortedUV = vec2(clamp(stretchedX, 0.0, 1.0),
                                 clamp(stretchedY, 0.0, 1.0));

        // ── 3. Progressive blur via multi-sample box ──
        // More samples = heavier blur, scaled by progress
        float blurRadius = progress * progress * 12.0 / iResolution.y;
        vec4 blurred = vec4(0.0);
        float total  = 0.0;

        const int SAMPLES = 9;  // 9×9 kernel
        for (int x = -SAMPLES; x <= SAMPLES; x++) {
            for (int y = -SAMPLES; y <= SAMPLES; y++) {
                vec2 offset = vec2(float(x), float(y)) * blurRadius;
                vec2 sampleUV = distortedUV + offset;
                sampleUV = clamp(sampleUV, vec2(0.0), vec2(1.0));

                float weight = 1.0 - length(vec2(float(x), float(y))) / float(SAMPLES);
                weight = max(weight, 0.0);
                weight *= weight; // quadratic falloff

                blurred += texture(iTexture, sampleUV) * weight;
                total += weight;
            }
        }
        blurred /= total;

        // ── 4. Slight fade to black at the very bottom ──
        float fade = 1.0 - progress * progress * 0.6;

        fragColor = blurred * fade;
    } else {
        // Above the distortion zone → pass through unchanged
        fragColor = texture(iTexture, uv);
    }
}
