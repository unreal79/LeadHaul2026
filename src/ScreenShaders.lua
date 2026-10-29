-- Screen post-process shader setup; currently a pass-through with hooks for per-frame uniforms.
local file = {priority = -1}

shader_screen = lg.newShader[[
    vec4 effect(vec4 color, Image texture, vec2 tc, vec2 sc){
      vec4 pixel = Texel(texture, tc);
      return pixel;
 }
]]


--- Sends per-frame uniform updates to the screen shader (hooks currently inactive).
local function sendToShaderEveryFrame()
    -- shader_screen:send( "time", time )
    -- shader_screen:send( "health", Player.health )
    -- shader_screen:send( "maxHealth", Player.maxHealth )
end


--- Calls the per-frame shader uniform sender.
function file:update()
  sendToShaderEveryFrame()
end
-- [[ RETURN ]] --


return file
