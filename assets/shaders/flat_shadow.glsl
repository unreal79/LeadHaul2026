// Low-cost radial alpha for batched world-space floor ellipses.

uniform mat4 projectionMatrix;
uniform mat4 viewMatrix;
uniform bool isCanvasEnabled;

varying vec2 shadowUv;
varying float shadowOpacity;

#ifdef VERTEX
    attribute float ShadowOpacity;

    vec4 position(mat4 transformProjection, vec4 vertexPosition) {
        shadowUv = VertexTexCoord.xy;
        shadowOpacity = ShadowOpacity;

        vec4 projected = projectionMatrix * viewMatrix * vertexPosition;
        if (isCanvasEnabled) {
            projected.y *= -1.0;
        }

        return projected;
    }
#endif

#ifdef PIXEL
    vec4 effect(vec4 color, Image texture, vec2 texcoord, vec2 pixel) {
        vec2 centeredUv = shadowUv * 2.0 - 1.0;
        float radius = length(centeredUv);
        float opacity = shadowOpacity * (1.0 - smoothstep(0.15, 1.0, radius));

        if (opacity < 0.001) {
            discard;
        }

        return vec4(0.0, 0.0, 0.0, opacity);
    }
#endif
