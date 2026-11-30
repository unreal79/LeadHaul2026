// Screen-space ambient occlusion (hemisphere sampling) based on N8AO's EffectShader.
// Called from `src/SSAO.lua`.
// Ported from N8AO js (CC0)
//
// Output: r = occlusion, gb = octahedral view-space normal, a = positive view depth.

#define AO_SAMPLES __AO_SAMPLES__
#define HARMONIC_NUMBERS vec2(1.618033988749895, 1.324717957244746)

extern Image posTex;      // rgb = view-space position, a = geometry mask
extern Image blueNoise;   // rgba = four decorrelated blue-noise channels
extern mat4 projectionMatrix;
extern vec2 resolution;   // size of the AO buffer
extern vec3 samples[AO_SAMPLES];
extern vec2 biasAdjustment;
extern float radius;              // world-space sampling radius
extern float distanceFalloff;     // how quickly occlusion fades with depth difference
extern float frame;               // temporal jitter frame
extern float noiseSize;           // edge length of the blue-noise texture

const float PI2 = 6.28318530718;


vec2 signNotZero(vec2 value) {
    return mix(vec2(-1.0), vec2(1.0), step(vec2(0.0), value));
}


vec2 encodeOctahedral(vec3 normal) {
    normal /= max(abs(normal.x) + abs(normal.y) + abs(normal.z), 0.000001);
    vec2 encoded = normal.xy;

    if (normal.z < 0.0) {
        encoded = (vec2(1.0) - abs(encoded.yx)) * signNotZero(encoded);
    }

    return encoded * 0.5 + 0.5;
}


mat3 rotationZ(float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat3(c, -s, 0.0,
                s,  c, 0.0,
                0.0, 0.0, 1.0);
}


// Rebuilds a camera-facing view-space normal from neighbouring positions.
vec3 reconstructNormal(vec3 center, vec2 uv) {
    vec2 texel = 1.0 / resolution;

    vec4 leftSample  = Texel(posTex, uv - vec2(texel.x, 0.0));
    vec4 rightSample = Texel(posTex, uv + vec2(texel.x, 0.0));
    vec4 downSample  = Texel(posTex, uv - vec2(0.0, texel.y));
    vec4 upSample    = Texel(posTex, uv + vec2(0.0, texel.y));

    // fall back to the centre position whenever a neighbour has no geometry
    vec3 left  = leftSample.a  > 0.0 ? leftSample.xyz  : center;
    vec3 right = rightSample.a > 0.0 ? rightSample.xyz : center;
    vec3 down  = downSample.a  > 0.0 ? downSample.xyz  : center;
    vec3 up    = upSample.a    > 0.0 ? upSample.xyz    : center;

    vec3 normal = cross(right - left, up - down);
    float normalLength = length(normal);

    if (normalLength < 0.000001) {
        // degenerate pixel (single texel of geometry): use the view vector
        return normalize(-center);
    }

    normal /= normalLength;

    // geometry is single sided, so the normal always has to face the camera (view-space origin)
    if (dot(normal, center) > 0.0) {
        normal = -normal;
    }

    return normal;
}


vec4 effect(vec4 color, Image tex, vec2 uv, vec2 pixcoord) {
    vec4 center = Texel(posTex, uv);

    vec4 noise = Texel(blueNoise, pixcoord / noiseSize);
    noise.rg = fract(noise.rg + HARMONIC_NUMBERS * frame);

    if (center.a < 0.001) {
        // background: no geometry, so nothing can be occluded
        return vec4(1.0, 0.5, 0.5, 0.0);
    }

    vec3 viewPos = center.xyz;
    vec3 normal = reconstructNormal(viewPos, uv);

    // build a tangent frame around the normal and rotate it by the blue noise.
    // abs() is required: a ceiling normal of (0, -1, 0) has dot() == -1, which would
    // otherwise fall through to cross(helper, normal) == 0 and produce a NaN tangent.
    vec3 helper = abs(normal.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
    vec3 tangent = normalize(cross(helper, normal));
    vec3 bitangent = cross(normal, tangent);
    mat3 tbn = mat3(tangent, bitangent, normal) * rotationZ(noise.r * PI2);

    float radiusToUse = radius;
    float distanceFalloffToUse = radiusToUse * distanceFalloff * 0.2;
    float bias = biasAdjustment.x + biasAdjustment.y * (distanceFalloffToUse * 0.1 / max(radiusToUse, 0.00001));

    // per-pixel offset into the sample pattern removes banding while keeping the pattern coverage
    float offsetMove = noise.g;
    float offsetMoveInv = 1.0 / float(AO_SAMPLES);

    float occluded = 0.0;
    float totalWeight = 0.0;

    for (int i = 0; i < AO_SAMPLES; i++) {
        vec3 sampleDirection = tbn * samples[i];

        float moveAmount = fract(offsetMove);
        offsetMove += offsetMoveInv;

        vec3 samplePos = viewPos + radiusToUse * moveAmount * sampleDirection;

        // never project positions behind the camera
        if (samplePos.z > -0.00001) {
            continue;
        }

        vec4 offset = projectionMatrix * vec4(samplePos, 1.0);
        offset.xyz /= offset.w;
        offset.xy = offset.xy * 0.5 + 0.5;
        offset.y = 1.0 - offset.y; // canvas textures are stored vertically flipped
        offset.z = offset.z * 0.5 + 0.5;

        // reject projections outside of the screen / depth range
        if (all(greaterThan(offset.xyz * (1.0 - offset.xyz), vec3(0.0)))) {
            vec4 sampleAtOffset = Texel(posTex, offset.xy);

            float distSample = -sampleAtOffset.z;
            float distWorld = -samplePos.z;
            float rangeCheck = smoothstep(0.0, 1.0,
                distanceFalloffToUse / max(abs(distSample - distWorld), 0.00001));

            // occluded when geometry at this pixel is closer to the camera than the sample position
            occluded += rangeCheck
                * step(0.001, sampleAtOffset.a)
                * step(distSample + bias, distWorld);
            totalWeight += 1.0;
        }
    }

    float occlusion = clamp(1.0 - occluded / max(totalWeight, 1.0), 0.0, 1.0);

    // Fade AO on surfaces very close to the camera. At wall-contact distances,
    // the screen-space sampling footprint can cover most of the view and create
    // an unnaturally broad shadow across the wall.
    float cameraDistance = length(viewPos);
    float nearFade = smoothstep(radiusToUse * 0.25, radiusToUse, cameraDistance);
    occlusion = mix(1.0, occlusion, nearFade);

    vec2 packedNormal = encodeOctahedral(normal);
    return vec4(occlusion, packedNormal.x, packedNormal.y, -viewPos.z);
}
