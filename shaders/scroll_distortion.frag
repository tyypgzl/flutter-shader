#include <flutter/runtime_effect.glsl>

// Uniforms
uniform vec2 iResolution;       // viewport size
uniform float iScrollOffset;    // normalised scroll (0..1)
uniform float iDistortionZone;  // height ratio of the distortion band
uniform sampler2D iTexture;     // child snapshot

out vec4 fragColor;

mat2 rot(float a) {
  float s = sin(a), c = cos(a);
  return mat2(c, -s, s, c);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / iResolution;

  // Zone start (top of band)
  float zoneStart = 1.0 - iDistortionZone;

  // Base color outside zone
  if (uv.y <= zoneStart) {
    fragColor = texture(iTexture, uv);
    return;
  }

  // 0 at zoneStart -> 1 at bottom
  float t = (uv.y - zoneStart) / max(iDistortionZone, 1e-4);
  t = clamp(t, 0.0, 1.0);

  // Smooth band progress
  float band = smoothstep(0.0, 1.0, t);

  // Scroll-driven intensity (starts subtle, ramps up)
  float scroll = smoothstep(0.10, 1.0, clamp(iScrollOffset, 0.0, 1.0));

  // Overall strength
  float strength = band * band * (0.35 + 1.10 * scroll);

  // Sink point slightly below the screen bottom for nicer pull
  vec2 sink = vec2(0.5, 1.02);

  // Vector from sink
  vec2 v = uv - sink;
  float r = length(v);

  // Center emphasis: strong near sink center line, weaker at edges
  float centerMask = smoothstep(1.2, 0.2, r); // inverse-ish
  centerMask *= smoothstep(0.0, 1.0, 1.0 - abs(uv.x - 0.5) * 2.0);

  float k = strength * (0.45 + 0.55 * centerMask);

  // --- SUCK (inverse mapping): sample from further out so output looks pulled inward
  float scale = 1.0 + k * 0.85;                // bigger => stronger "into" feel
  vec2 sampleV = v * scale;

  // --- SWIRL (optional): subtle twist near sink
  float swirlAmt = k * 1.20 * centerMask;      // increase for more swirl
  sampleV = rot(swirlAmt) * sampleV;

  // Extra downward stretch (helps "being swallowed")
  sampleV.y *= (1.0 + k * 0.35);

  vec2 distortedUV = sink + sampleV;
  distortedUV = clamp(distortedUV, vec2(0.0), vec2(1.0));

  // Soft blur (moderate for perf)
  float blurRadius = (k * k) * (6.0 / iResolution.y);
  vec4 blurred = vec4(0.0);
  float total = 0.0;

  const int SAMPLES = 3; // 7x7 = 49 samples (lighter than 11x11)
  for (int x = -SAMPLES; x <= SAMPLES; x++) {
    for (int y = -SAMPLES; y <= SAMPLES; y++) {
      vec2 o = vec2(float(x), float(y)) * blurRadius;
      vec2 suv = clamp(distortedUV + o, vec2(0.0), vec2(1.0));

      float w = 1.0 - length(vec2(float(x), float(y))) / float(SAMPLES);
      w = max(w, 0.0);
      w *= w;

      blurred += texture(iTexture, suv) * w;
      total += w;
    }
  }
  blurred /= max(total, 1e-4);

  // Vignette + fade to sell the "inside" illusion
  float vign = 1.0 - smoothstep(0.05, 0.80, r);          // darker near sink
  float fade = 1.0 - k * (0.55 + 0.35 * centerMask);     // fade as it gets sucked
  fade = clamp(fade, 0.0, 1.0);

  // Slight darkening near sink (optional but helps depth)
  float darken = 1.0 - (k * 0.25) * (0.4 + 0.6 * vign);

  vec3 rgb = blurred.rgb * fade * darken;

  fragColor = vec4(rgb, blurred.a);
}
