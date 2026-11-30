// Depth-aware poisson denoise for the SSAO pass, based on N8AO's PoissonBlur.
// Called from `src/SSAO.lua`.
// Ported from N8AO js (CC0)
//
// Reads an occlusion/normal buffer (r = occlusion, gba = packed normal) and
// averages neighbouring samples that lie on the same surface.

#define DENOISE_SAMPLES __DENOISE_SAMPLES__

extern Image aoTex;
extern Image posTex;
extern Image blueNoise;
extern vec2 resolution;
extern vec2 poissonDisk[DENOISE_SAMPLES];
extern float denoiseRadius;       // blur radius in AO-buffer pixels
extern float worldRadius;         // world-space AO radius
extern float distanceFalloff;
extern float index;               // denoise iteration (selects a blue-noise channel)
extern float noiseSize;
extern float accumulationAlpha = -1.0;

const float PI2 = 6.28318530718;


vec4 effect(vec4 color, Image tex, vec2 uv, vec2 pixcoord) {
    vec4 data = Texel(aoTex, uv);
    vec4 centerPos = Texel(posTex, uv);

    if (centerPos.a < 0.001) {
        if (accumulationAlpha >= 0.0) {
            data.a = accumulationAlpha;
        }
        return data;
    }

    float occlusion = data.r;
    vec3 normal = data.gba * 2.0 - 1.0;
    vec3 viewPos = centerPos.xyz;

    vec4 noise = Texel(blueNoise, pixcoord / noiseSize);

    // rotate the disk per iteration so consecutive passes do not overlap
    float angle;
    if (index == 0.0) {
        angle = noise.w * PI2;
    } else if (index == 1.0) {
        angle = noise.z * PI2;
    } else if (index == 2.0) {
        angle = noise.y * PI2;
    } else {
        angle = noise.x * PI2;
    }

    mat2 rotation = mat2(cos(angle), -sin(angle),
                         sin(angle),  cos(angle));

    vec2 texelSize = 1.0 / resolution;
    float distanceFalloffToUse = worldRadius * distanceFalloff * 0.2;
    float invDistance = 1.0 / max(distanceFalloffToUse, 0.00001);

    float count = 1.0;

    for (int i = 0; i < DENOISE_SAMPLES; i++) {
        vec2 offset = (rotation * poissonDisk[i]) * texelSize * denoiseRadius;

        vec4 sampleData = Texel(aoTex, uv + offset);
        vec4 samplePos = Texel(posTex, uv + offset);

        vec3 sampleNormal = sampleData.gba * 2.0 - 1.0;

        // only average samples that sit on the same surface normal and depth plane
        float tangentPlaneDist = abs(dot(samplePos.xyz - viewPos, normal));
        float rangeCheck = step(0.001, samplePos.a)
            * exp(-tangentPlaneDist * invDistance)
            * max(dot(normal, sampleNormal), 0.0);

        occlusion += sampleData.r * rangeCheck;
        count += rangeCheck;
    }

    occlusion = clamp(occlusion / count, 0.0, 1.0);

    vec4 result = vec4(occlusion, 0.5 + 0.5 * normal);
    if (accumulationAlpha >= 0.0) {
        result.a = accumulationAlpha;
    }

    return result;
}
