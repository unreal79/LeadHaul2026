// this vertex shader is what projects 3d vertices in models onto your 2d screen
// written by groverbuger for g3d
// MIT license

#ifndef G3D_SPRITE_BATCH_ENABLED
#define G3D_SPRITE_BATCH_ENABLED 0
#endif

#ifndef G3D_NORMAL_MAPPING_ENABLED
#define G3D_NORMAL_MAPPING_ENABLED 0
#endif

uniform mat4 projectionMatrix; // handled by the camera
uniform mat4 viewMatrix;       // handled by the camera
uniform mat4 modelMatrix;      // models send their own model matrices when drawn
uniform bool isCanvasEnabled;  // detect when this model is being rendered to a canvas

extern vec3 cameraPosition = vec3(0.0, 0.0, 0.0);
extern vec4 fillColor; // texture overlay color in rgba; a=0 means no fill, a>0 overlays the color

// --- fog ---
extern vec3 fogColor = vec3(0.68, 0.81, 0.91);
extern float fogNear = 2.0;
extern float fogFar = 32.0;
extern float fogDensity = 0.85;

// --- dynamic point lighting ---
#define MAX_LIGHTS 32
extern vec3 lightPositions[MAX_LIGHTS]; // world-space XYZ of each light
extern vec3 lightColors[MAX_LIGHTS];    // RGB intensity (values > 1 allowed)
extern float lightRadii[MAX_LIGHTS];    // effective radius in world units (0 = slot unused)
extern int activeLightCount = 0;       // only the contiguous prefix is evaluated per fragment
extern vec3 ambientLight;               // scene-wide minimum brightness

// optional normal mapping is compiled into the world-only shader variant
extern Image normalMap;
extern float normalMapStrength = 1.0;

// define some varying vectors that are useful for writing custom fragment shaders
varying vec4 worldPosition;
varying vec4 viewPosition;
varying vec4 screenPosition;
varying vec3 vertexNormal;
varying vec4 vertexColor;
varying vec4 vertexFillColor;

#ifdef VERTEX
    // the vertex normal attribute must be defined, as it is custom unlike the other attributes
    attribute vec3 VertexNormal;
    attribute vec4 VertexFillColor;

    vec4 position(mat4 transformProjection, vec4 vertexPosition) {
#if G3D_SPRITE_BATCH_ENABLED
        worldPosition = vertexPosition;
#else
        worldPosition = modelMatrix * vertexPosition;
#endif
        viewPosition = viewMatrix * worldPosition;
        screenPosition = projectionMatrix * viewPosition;

        vertexNormal = VertexNormal;
        vertexColor = VertexColor;
#if G3D_SPRITE_BATCH_ENABLED
        vertexFillColor = VertexFillColor;
#endif

        // for some reason models are flipped vertically when rendering to a canvas
        // so we need to detect when this is being rendered to a canvas, and flip it back
        if (isCanvasEnabled) {
            screenPosition.y *= -1.0;
        }

        return screenPosition;
    }
#endif

#ifdef PIXEL
    vec3 applyFog(vec3 color) {
        float distanceToCamera = length(viewPosition.xyz);
        float fogRange = max(fogFar - fogNear, 0.0001);
        float fogFactor = clamp((distanceToCamera - fogNear) / fogRange, 0.0, 1.0);
        float fogAmount = fogFactor * fogDensity;
        return mix(color, fogColor, fogAmount);
    }

    vec3 decodeWorldNormal(vec2 texcoord, vec3 faceNormal) {
        vec3 tangentNormal = Texel(normalMap, texcoord).rgb * 2.0 - 1.0;
        vec3 tangent;
        vec3 bitangent;

        if (abs(faceNormal.y) > 0.5) {
            tangent = vec3(1.0, 0.0, 0.0);
            bitangent = vec3(0.0, 0.0, 1.0);
        } else if (abs(faceNormal.x) > 0.5) {
            tangent = vec3(0.0, 0.0, faceNormal.x);
            bitangent = vec3(0.0, 1.0, 0.0);
        } else {
            tangent = vec3(-faceNormal.z, 0.0, 0.0);
            bitangent = vec3(0.0, 1.0, 0.0);
        }

        tangentNormal.xy *= normalMapStrength;
        tangentNormal = normalize(tangentNormal);
        return tangent * tangentNormal.x
            + bitangent * tangentNormal.y
            + faceNormal * tangentNormal.z;
    }

    vec4 effect(vec4 color, Image tex, vec2 texcoord, vec2 pixcoord) {
        vec4 texcolor = Texel(tex, texcoord);

        // discard fully transparent pixels
        if (texcolor.a < 0.001) {
            discard;
        }

#if G3D_NORMAL_MAPPING_ENABLED
        vec3 mappedNormal = decodeWorldNormal(texcoord, vertexNormal);
#else
        vec3 mappedNormal = vertexNormal;
#endif

        // accumulate point lights using smooth quadratic falloff
        // loop bound is a compile-time constant so the GPU can unroll it
        vec3 lighting = ambientLight;
        for (int i = 0; i < MAX_LIGHTS; i++) {
            if (i >= activeLightCount) {
                break;
            }

            if (lightRadii[i] > 0.0) {
                vec3 delta = lightPositions[i] - worldPosition.xyz;
                float dist2 = dot(delta, delta);
                float r2 = lightRadii[i] * lightRadii[i] + 0.0001;
                float atten = max(0.0, 1.0 - dist2 / r2);
                if (atten <= 0.0) {
                    continue;
                }

                float lightFactor = 1.0;

#if G3D_NORMAL_MAPPING_ENABLED
                float invDistance = inversesqrt(max(dist2, 0.0001));
                vec3 lightDirection = delta * invDistance;
                float faceDiffuse = max(dot(vertexNormal, lightDirection), 0.0);
                float mappedDiffuse = max(dot(mappedNormal, lightDirection), 0.0);
                lightFactor = (0.25 + mappedDiffuse * 0.75)
                    / (0.25 + faceDiffuse * 0.75);
#endif

                lighting += lightColors[i] * (atten * atten) * lightFactor;
            }
        }
        texcolor.rgb = min(texcolor.rgb * lighting, vec3(2.0));

        // fillColor overlay (hit flash, tinting) is applied on top of lit result
#if G3D_SPRITE_BATCH_ENABLED
        vec4 appliedFillColor = vertexFillColor;
#else
        vec4 appliedFillColor = fillColor;
#endif
        if (appliedFillColor.a > 0.0) {
            texcolor.rgb += appliedFillColor.rgb * appliedFillColor.a;
        }

        if (fogDensity > 0.0) {
            texcolor.rgb = applyFog(texcolor.rgb);
        }

        return texcolor;
    }
#endif
