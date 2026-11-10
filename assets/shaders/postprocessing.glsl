// Post-processing shader for the HUD and screen effects.
//
// Called from `src\Hud.lua` via `Hud.drawScreen` function.

extern float time;
extern float health;
extern float maxHealth;
extern vec2 resolution = vec2(1280.0, 720.0);

// Screen-space ambient occlusion input (see `src/SSAO.lua`).
extern Image aoTex;
extern float aoEnabled = 0.0;
extern float aoIntensity = 5.0;
extern vec3 aoColor = vec3(0.0, 0.0, 0.0);
extern float aoColorMultiply = 1.0;

const float BLOOM_THRESHOLD = 0.5;
const float BLOOM_SOFTNESS = 0.75;
const float BLOOM_STRENGTH = 1.8;
const int BLOOM_RADIUS = 6;

float luminance(vec3 rgb) {
    return dot(rgb, vec3(0.299, 0.587, 0.114));
}

// N8AO-style composite: occluded pixels are pulled towards `aoColor` (black by default).
vec3 applyAmbientOcclusion(vec3 sceneColor, vec2 uv) {
    if (aoEnabled < 0.5) {
        return sceneColor;
    }

    float occlusion = clamp(Texel(aoTex, uv).r, 0.0, 1.0);
    float finalAo = pow(occlusion, max(aoIntensity, 0.0001));
    vec3 occludedColor = aoColor * mix(vec3(1.0), sceneColor, aoColorMultiply);

    return mix(sceneColor, occludedColor, 1.0 - finalAo);
}

vec4 effect(vec4 color, Image texture, vec2 tc, vec2 sc) {
    vec2 texel = 1.0 / max(resolution, vec2(1.0));
    vec4 pixel = Texel(texture, tc);

    float baseLuma = luminance(pixel.rgb);
    float bloomMask = smoothstep(
        BLOOM_THRESHOLD - BLOOM_SOFTNESS,
        BLOOM_THRESHOLD + BLOOM_SOFTNESS,
        baseLuma
    );

    vec3 bloom = vec3(0.0);
    float totalWeight = 0.0;

    for (int x = -BLOOM_RADIUS; x <= BLOOM_RADIUS; x++) {
        for (int y = -BLOOM_RADIUS; y <= BLOOM_RADIUS; y++) {
            vec2 offset = vec2(float(x), float(y)) * texel;
            float dist = length(vec2(float(x), float(y)));
            float weight = exp(-(dist * dist) / (2.0 * float(BLOOM_RADIUS) * float(BLOOM_RADIUS) + 0.0001));

            vec3 sampleColor = Texel(texture, tc + offset).rgb;
            vec3 glow = max(sampleColor - vec3(BLOOM_THRESHOLD), vec3(0.0));
            bloom += glow * weight;
            totalWeight += weight;
        }
    }

    bloom /= max(totalWeight, 0.0001);

    vec3 finalColor = pixel.rgb + bloom * BLOOM_STRENGTH * (0.35 + bloomMask);
    finalColor = min(finalColor, vec3(1.0));
    finalColor = applyAmbientOcclusion(finalColor, tc);

    return vec4(finalColor, pixel.a);
}
