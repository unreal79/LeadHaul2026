// Extracts bloom contribution while downsampling the scene to a quarter-resolution canvas.
// Called from `src/Hud.lua`.

extern vec2 sourceResolution = vec2(1920.0, 1080.0);
extern float bloomThreshold = 0.5;

const float BLOOM_SCALE = 0.25; // Matches the quarter-resolution bloom extraction scale.

vec3 extractGlow(Image texture, vec2 uv) {
    return max(Texel(texture, uv).rgb - vec3(bloomThreshold), vec3(0.0));
}

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 sc) {
    vec2 texel = 1.0 / max(sourceResolution, vec2(1.0));
    vec3 bloom = extractGlow(texture, uv + vec2(-1.0, -1.0) * texel);
    bloom += extractGlow(texture, uv + vec2(1.0, -1.0) * texel);
    bloom += extractGlow(texture, uv + vec2(-1.0, 1.0) * texel);
    bloom += extractGlow(texture, uv + vec2(1.0, 1.0) * texel);

    return vec4(bloom * BLOOM_SCALE, 1.0);
}
