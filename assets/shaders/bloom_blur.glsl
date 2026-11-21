// Separable 5-tap Gaussian blur used by the low-resolution bloom pass.
// Called from `src/Hud.lua`.

const float BLOOM_SCALE = 0.25; // Matches the quarter-resolution bloom extraction scale.

extern vec2 direction = vec2(1.0 / 480.0, 0.0);

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 sc) {
    vec3 bloom = Texel(texture, uv).rgb * 0.375;
    bloom += Texel(texture, uv - direction).rgb * BLOOM_SCALE;
    bloom += Texel(texture, uv + direction).rgb * BLOOM_SCALE;
    bloom += Texel(texture, uv - direction * 2.0).rgb * 0.0625;
    bloom += Texel(texture, uv + direction * 2.0).rgb * 0.0625;

    return vec4(bloom, 1.0);
}
