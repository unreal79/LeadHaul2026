// Composites preblurred bloom over the scene.
//
// Called from `src\Hud.lua` via `Hud.drawScreen` function.

extern Image bloomTex;
extern float bloomThreshold = 0.5;
extern float bloomSoftness = 0.75;
extern float bloomStrength = 1.8;

float luminance(vec3 rgb) {
    return dot(rgb, vec3(0.299, 0.587, 0.114));
}

vec4 effect(vec4 color, Image texture, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(texture, tc);
    float baseLuma = luminance(pixel.rgb);
    float bloomMask = smoothstep(
        bloomThreshold - bloomSoftness,
        bloomThreshold + bloomSoftness,
        baseLuma
    );
    vec3 bloom = Texel(bloomTex, tc).rgb;
    vec3 finalColor = pixel.rgb + bloom * bloomStrength * (0.35 + bloomMask);

    return vec4(min(finalColor, vec3(1.0)), pixel.a);
}
