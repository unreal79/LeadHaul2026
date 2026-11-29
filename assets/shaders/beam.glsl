// Emissive color for collision-free fading energy beams.

uniform mat4 projectionMatrix;
uniform mat4 viewMatrix;
uniform mat4 modelMatrix;
uniform bool isCanvasEnabled;

extern vec3 beamColor = vec3(1.0, 0.18, 0.015);
extern float beamOpacity = 1.0;

#ifdef VERTEX
    vec4 position(mat4 transformProjection, vec4 vertexPosition) {
        vec4 projected = projectionMatrix * viewMatrix * modelMatrix * vertexPosition;
        if (isCanvasEnabled) {
            projected.y *= -1.0;
        }

        return projected;
    }
#endif

#ifdef PIXEL
    vec4 effect(vec4 color, Image texture, vec2 texcoord, vec2 pixel) {
        if (beamOpacity < 0.001) {
            discard;
        }

        return vec4(beamColor, beamOpacity);
    }
#endif
