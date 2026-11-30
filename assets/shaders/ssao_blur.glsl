// Fast depth-aware poisson denoise for the SSAO pass, based on N8AO's PoissonBlur.
// Called from `src/SSAO.lua`.
// Ported from N8AO js (CC0)
//
// Reads an occlusion buffer whose gb channels contain an octahedral normal and
// whose alpha channel contains positive view depth. Each tap needs one texture fetch.

#define DENOISE_SAMPLES __DENOISE_SAMPLES__

extern Image aoTex;
extern Image blueNoise;
extern vec2 projectionScale;
extern vec2 sampleScale;
extern vec2 poissonDisk[DENOISE_SAMPLES];
extern float inverseDistance;
extern float index;               // denoise iteration (selects a blue-noise channel)
extern float noiseSize;
extern float accumulationAlpha = -1.0;

const float PI2 = 6.28318530718;
const float DARK_CENTER_WEIGHT = 0.35; // Weight for dark AO center
const float LIT_CENTER_WEIGHT = 0.75; // Weight for lit AO center


vec2 signNotZero(vec2 value) {
    return mix(vec2(-1.0), vec2(1.0), step(vec2(0.0), value));
}


vec3 decodeOctahedral(vec2 encoded) {
    vec2 normalXY = encoded * 2.0 - 1.0;
    vec3 normal = vec3(normalXY, 1.0 - abs(normalXY.x) - abs(normalXY.y));

    if (normal.z < 0.0) {
        normal.xy = (vec2(1.0) - abs(normal.yx)) * signNotZero(normal.xy);
    }

    return normalize(normal);
}


vec3 reconstructViewPosition(vec2 uv, float depth) {
    vec2 ndc = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
    return vec3(ndc * projectionScale * depth, -depth);
}


vec4 effect(vec4 color, Image tex, vec2 uv, vec2 pixcoord) {
    vec4 data = Texel(aoTex, uv);

    if (data.a < 0.001) {
        if (accumulationAlpha >= 0.0) {
            data.a = accumulationAlpha;
        }
        return data;
    }

    vec3 normal = decodeOctahedral(data.gb);
    vec3 viewPos = reconstructViewPosition(uv, data.a);
    vec4 noise = Texel(blueNoise, pixcoord / noiseSize);

    // Rotate the disk per iteration so consecutive passes do not overlap.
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

    float centerWeight = mix(DARK_CENTER_WEIGHT, LIT_CENTER_WEIGHT, data.r);
    float occlusion = data.r * centerWeight;
    float count = centerWeight;

    for (int i = 0; i < DENOISE_SAMPLES; i++) {
        vec2 offset = (rotation * poissonDisk[i]) * sampleScale;
        vec2 sampleUV = uv + offset;
        vec4 sampleData = Texel(aoTex, sampleUV);
        vec3 samplePosition = reconstructViewPosition(sampleUV, sampleData.a);

        vec2 normalDelta = sampleData.gb - data.gb;
        float normalWeight = max(0.0, 1.0 - 4.0 * dot(normalDelta, normalDelta));
        normalWeight *= normalWeight;

        float tangentPlaneDist = abs(dot(samplePosition - viewPos, normal));
        float depthWeight = 1.0 - min(1.0, tangentPlaneDist * inverseDistance * 0.5);
        depthWeight *= depthWeight;

        float weight = step(0.001, sampleData.a) * depthWeight * normalWeight;
        occlusion += sampleData.r * weight;
        count += weight;
    }

    float outputAlpha = accumulationAlpha >= 0.0 ? accumulationAlpha : data.a;
    return vec4(clamp(occlusion / count, 0.0, 1.0), data.g, data.b, outputAlpha);
}
