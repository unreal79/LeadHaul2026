// Post-processing shader for the HUD and screen effects.
// Currently this shader just passes through the texture without any effects.

extern float time;
extern float health;
extern float maxHealth;

vec4 effect(vec4 color, Image texture, vec2 tc, vec2 sc){
    vec4 pixel = Texel(texture, tc);
    return pixel;
}
