// Temporal accumulation for the SSAO pass, based on N8AO's accumulation quad.
// Called from `src/SSAO.lua`.
// Ported from N8AO js (CC0)
//
// The result is alpha-blended into a history canvas that is never cleared while
// the camera is static, producing a running average that converges to a very
// smooth occlusion term.

extern Image aoTex;
extern float alpha;

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 pixcoord) {
    return vec4(Texel(aoTex, uv).rgb, alpha);
}
