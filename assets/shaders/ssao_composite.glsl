// Standalone screen-space ambient occlusion composite shader.
// Called from `src/SSAO.lua` and independent from the bloom post-processing pass.

extern Image aoTex;
extern float aoIntensity = 2.5;
extern vec3 aoColor = vec3(0.0, 0.0, 0.0);
extern float aoColorMultiply = 1.0;

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 sc) {
    vec4 pixel = Texel(texture, uv);
    float occlusion = clamp(Texel(aoTex, uv).r, 0.0, 1.0);
    float finalAo = pow(occlusion, max(aoIntensity, 0.0001));
    vec3 occludedColor = aoColor * mix(vec3(1.0), pixel.rgb, aoColorMultiply);
    vec3 finalColor = mix(pixel.rgb, occludedColor, 1.0 - finalAo);

    return vec4(finalColor, pixel.a);
}
