// written by groverbuger for g3d
// MIT license

// this vertex shader is what projects 3d vertices in models onto your 2d screen

uniform mat4 projectionMatrix; // handled by the camera
uniform mat4 viewMatrix;       // handled by the camera
uniform mat4 modelMatrix;      // models send their own model matrices when drawn
uniform bool isCanvasEnabled;  // detect when this model is being rendered to a canvas

extern vec4 fillColor; // rgba; a=0 means no fill, a>0 overlays the color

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
    vec4 effect(vec4 color, Image tex, vec2 texcoord, vec2 pixcoord) {
        vec4 texcolor = Texel(tex, texcoord);

        // discard fully transparent pixels
        if (texcolor.a < 0.001) { discard; }

        // overlay fill color (used for hit flash, tinting, etc.)
        if (fillColor.a > 0.0) {
            vec3 fCol = vec3(fillColor.r, fillColor.g, fillColor.b) * fillColor.a;
            return vec4(fCol.r + texcolor.r, fCol.g + texcolor.g, fCol.b + texcolor.b, texcolor.a);
        }

        return texcolor;
    }
#endif
