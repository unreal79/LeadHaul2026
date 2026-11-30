// Renders static world geometry into a view-space position buffer for the SSAO pass.
// Called from `src/SSAO.lua` via `World.model:draw(SSAO.depthShader)`.
// Ported from N8AO js (CC0)

#define SSAO_PRETRANSFORMED __SSAO_PRETRANSFORMED__

uniform mat4 projectionMatrix;
uniform mat4 viewMatrix;
uniform mat4 modelMatrix;
uniform bool isCanvasEnabled;

varying vec3 viewPosition;

#ifdef VERTEX
    vec4 position(mat4 transformProjection, vec4 vertexPosition) {
#if SSAO_PRETRANSFORMED
        viewPosition = (viewMatrix * vertexPosition).xyz;
#else
        viewPosition = (viewMatrix * (modelMatrix * vertexPosition)).xyz;
#endif

        vec4 clipPosition = projectionMatrix * vec4(viewPosition, 1.0);

        // same vertical flip as the main g3d shader when drawing into a canvas
        if (isCanvasEnabled) {
            clipPosition.y *= -1.0;
        }

        return clipPosition;
    }
#endif

#ifdef PIXEL
    vec4 effect(vec4 color, Image tex, vec2 texcoord, vec2 pixcoord) {
        // keep the buffer in sync with the g3d shader, which drops transparent atlas texels
        if (Texel(tex, texcoord).a < 0.001) {
            discard;
        }

        return vec4(viewPosition, 1.0);
    }
#endif
