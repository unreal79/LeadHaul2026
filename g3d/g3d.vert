// written by groverbuger for g3d
// MIT license

// this vertex shader is what projects 3d vertices in models onto your 2d screen

uniform mat4 projectionMatrix; // handled by the camera
uniform mat4 viewMatrix;       // handled by the camera
uniform mat4 modelMatrix;      // models send their own model matrices when drawn
uniform bool isCanvasEnabled;  // detect when this model is being rendered to a canvas

extern vec3 cameraPosition = vec3(0.0, 0.0, 0.0);
extern vec3 fogColor = vec3(0.68, 0.81, 0.91);
extern float fogNear = 2.0;
extern float fogFar = 32.0;
extern float fogDensity = 0.85;
extern vec4 fillColor; // rgba; a=0 means no fill, a>0 overlays the color

// --- dynamic point lighting ---
#define MAX_LIGHTS 32
extern vec3 lightPositions[MAX_LIGHTS]; // world-space XYZ of each light
extern vec3 lightColors[MAX_LIGHTS];    // RGB intensity (values > 1 allowed)
extern float lightRadii[MAX_LIGHTS];    // effective radius in world units (0 = slot unused)
extern vec3 ambientLight;               // scene-wide minimum brightness

// define some varying vectors that are useful for writing custom fragment shaders
varying vec4 worldPosition;
varying vec4 viewPosition;
varying vec4 screenPosition;
varying vec3 vertexNormal;
varying vec4 vertexColor;

#ifdef VERTEX
    // the vertex normal attribute must be defined, as it is custom unlike the other attributes
    attribute vec3 VertexNormal;

    vec4 position(mat4 transformProjection, vec4 vertexPosition) {
        worldPosition = modelMatrix * vertexPosition;
        viewPosition = viewMatrix * worldPosition;
        screenPosition = projectionMatrix * viewPosition;

        vertexNormal = VertexNormal;
        vertexColor = VertexColor;

        // for some reason models are flipped vertically when rendering to a canvas
        // so we need to detect when this is being rendered to a canvas, and flip it back
        if (isCanvasEnabled) {
            screenPosition.y *= -1.0;
        }

        return screenPosition;
    }
#endif

#ifdef PIXEL
    vec3 applyFog(vec3 color, vec3 worldPos) {
        float distanceToCamera = length(worldPos - cameraPosition);
        float fogRange = max(fogFar - fogNear, 0.0001);
        float fogFactor = clamp((distanceToCamera - fogNear) / fogRange, 0.0, 1.0);
        float fogAmount = fogFactor * fogDensity;
        return mix(color, fogColor, fogAmount);
    }

    vec4 effect(vec4 color, Image tex, vec2 texcoord, vec2 pixcoord) {
        vec4 texcolor = Texel(tex, texcoord);

        // discard fully transparent pixels
        if (texcolor.a < 0.001) {
            discard;
        }

        // accumulate point lights using smooth quadratic falloff
        // loop bound is a compile-time constant so the GPU can unroll it
        vec3 lighting = ambientLight;
        vec3 wp = worldPosition.xyz;
        for (int i = 0; i < MAX_LIGHTS; i++) {
            vec3  delta = wp - lightPositions[i];
            float dist2 = dot(delta, delta);
            float r2    = lightRadii[i] * lightRadii[i] + 0.0001;
            float atten = max(0.0, 1.0 - dist2 / r2);
            lighting   += lightColors[i] * (atten * atten);
        }
        texcolor.rgb = min(texcolor.rgb * lighting, vec3(2.0));

        // fillColor overlay (hit flash, tinting) is applied on top of lit result
        if (fillColor.a > 0.0) {
            texcolor.rgb += fillColor.rgb * fillColor.a;
        }

        // fog in world-space: near is clear, far gets denser and blue
        texcolor.rgb = applyFog(texcolor.rgb, wp);

        return texcolor;
    }
#endif
