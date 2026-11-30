// Composites preblurred bloom and screen-space ambient occlusion over the scene.
//
// Called from `src\Hud.lua` via `Hud.drawScreen` function.

extern Image bloomTex;
extern Image aoTex;
extern float bloomEnabled = 0.0;
extern float bloomThreshold = 0.5;
extern float bloomSoftness = 0.75;
extern float bloomStrength = 1.8;
extern float ssaoEnabled = 0.0;
extern float aoIntensity = 2.5;
extern vec3 aoColor = vec3(0.0, 0.0, 0.0);
extern float aoColorMultiply = 1.0;

float luminance(vec3 rgb) {
    return dot(rgb, vec3(0.299, 0.587, 0.114));
}

vec4 effect(vec4 color, Image texture, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(texture, tc);
    vec3 finalColor = pixel.rgb;

    if (bloomEnabled > 0.5) {
        float baseLuma = luminance(pixel.rgb);
        float bloomMask = smoothstep(
            bloomThreshold - bloomSoftness,
            bloomThreshold + bloomSoftness,
            baseLuma
        );
        vec3 bloom = Texel(bloomTex, tc).rgb;
        finalColor = min(
            pixel.rgb + bloom * bloomStrength * (0.35 + bloomMask),
            vec3(1.0)
        );
    }

    if (ssaoEnabled > 0.5) {
        float occlusion = clamp(Texel(aoTex, tc).r, 0.0, 1.0);
        float finalAo = pow(occlusion, max(aoIntensity, 0.0001));
        vec3 occludedColor = aoColor * mix(vec3(1.0), finalColor, aoColorMultiply);
        finalColor = mix(finalColor, occludedColor, 1.0 - finalAo);
    }

    return vec4(finalColor, pixel.a);
}
