// Post-processing shader for the HUD and screen effects.
// Adds bloom and screen-space ambient occlusion to the scene.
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

extern float bloomThreshold = 0.5;
extern float bloomSoftness = 0.75;
extern float bloomStrength = 1.8;
extern float bloomRadius = 6.0;

const int BLOOM_RADIUS_LIMIT = 6;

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
        bloomThreshold - bloomSoftness,
        bloomThreshold + bloomSoftness,
        baseLuma
    );

    vec3 bloom = vec3(0.0);
    float totalWeight = 0.0;

    float radius = max(bloomRadius, 1.0);
    for (int x = -BLOOM_RADIUS_LIMIT; x <= BLOOM_RADIUS_LIMIT; x++) {
        for (int y = -BLOOM_RADIUS_LIMIT; y <= BLOOM_RADIUS_LIMIT; y++) {
            if (abs(float(x)) > radius || abs(float(y)) > radius) {
                continue;
            }

            vec2 offset = vec2(float(x), float(y)) * texel;
            float dist = length(vec2(float(x), float(y)));
            float weight = exp(-(dist * dist) / (2.0 * radius * radius + 0.0001));

            vec3 sampleColor = Texel(texture, tc + offset).rgb;
            vec3 glow = max(sampleColor - vec3(bloomThreshold), vec3(0.0));
            bloom += glow * weight;
            totalWeight += weight;
        }
    }

    bloom /= max(totalWeight, 0.0001);

    vec3 finalColor = pixel.rgb + bloom * bloomStrength * (0.35 + bloomMask);
    finalColor = min(finalColor, vec3(1.0));
    finalColor = applyAmbientOcclusion(finalColor, tc);

    return vec4(finalColor, pixel.a);
}
