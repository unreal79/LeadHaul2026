-- Player HUD: crosshair, low-health blood overlay, status bars, key icons, boss health.
local file = {priority = 11, renderAfter = true}

Hud = {}

local shader_bloom_extract = lg.newShader("assets/shaders/bloom_extract.glsl")
local shader_bloom_blur = lg.newShader("assets/shaders/bloom_blur.glsl")
local shader_postprocessing = lg.newShader("assets/shaders/postprocessing.glsl")
local shader_fxaa = lg.newShader("assets/shaders/FXAA_311.glsl")
local bloom_canvas_a = nil
local bloom_canvas_b = nil
local postprocessing_canvas = nil
local fxaa_source_canvas = nil

local BLOOM_THRESHOLD = 0.5
local BLOOM_SOFTNESS = 0.75
local BLOOM_STRENGTH = 1.8
local BLOOM_RADIUS = 6
local BLOOM_RESOLUTION_SCALE = .25
local BLOOD_OVERLAY_HEALTH_THRESHOLD = .6

-- default FXAA settings
-- local FXAA_SUBPIX = 0.75 -- Higher values smooth more subpixel aliasing but can blur fine details.
-- local FXAA_EDGE_THRESHOLD = 0.166 -- Lower values detect more edges, smoothing more aliasing but potentially blurring fine details.
-- local FXAA_EDGE_THRESHOLD_MIN = 0.0833 -- Lower values detect more edges, smoothing more aliasing but potentially blurring fine details.

-- aggressive FXAA settings
local FXAA_SUBPIX = 1.0 -- Higher values smooth more subpixel aliasing but can blur fine details.
local FXAA_EDGE_THRESHOLD = 0.0833 -- Lower values detect more edges, smoothing more aliasing but potentially blurring fine details.
local FXAA_EDGE_THRESHOLD_MIN = 0.04167 -- Lower values detect more edges, smoothing more aliasing but potentially blurring fine details.

local WEAPON_SLOTS = {
    {name = "Pistol", icon = "⌐", ammoIndex = 1}, -- TODO: replace with actual icon
    {name = "Shotgun", icon = "━", ammoIndex = 2},
    {name = "Machinegun", icon = "≡", ammoIndex = 1},
    {name = "Chargerifle", icon = "⚡", ammoIndex = 3},
    {name = "Rocketlauncher", icon = "➤", ammoIndex = 4}
}

local img_hudGreenKey = lg.newImage("assets/pickups/greenKey.png")
local img_hudBlueKey = lg.newImage("assets/pickups/blueKey.png")
local img_hudRedKey = lg.newImage("assets/pickups/redKey.png")
local img_hudEndText = lg.newImage("assets/hud/end.png")
local img_hudBloodOverlay = pic_webp("assets/hud/blood-screen-effects.webp")


shader_bloom_extract:send("bloomThreshold", BLOOM_THRESHOLD)
shader_postprocessing:send("bloomThreshold", BLOOM_THRESHOLD)
shader_postprocessing:send("bloomSoftness", BLOOM_SOFTNESS)
shader_postprocessing:send("bloomStrength", BLOOM_STRENGTH)
shader_fxaa:send("qualitySubpix", FXAA_SUBPIX)
shader_fxaa:send("qualityEdgeThreshold", FXAA_EDGE_THRESHOLD)
shader_fxaa:send("qualityEdgeThresholdMin", FXAA_EDGE_THRESHOLD_MIN)


--- Creates the HUD singleton with the image font and default scale state.
function Hud:new()
    local inst = Class:init(Hud)

    inst.defaultW,inst.defaultH = base_res_x,base_res_y
    inst.scale = UI_SCALE
    inst.scaleX = 1
    inst.scaleY = 1
    inst.w, inst.h = inst.defaultW / inst.scale, inst.defaultH / inst.scale

    inst.font = font_iosevkaCharon42
    lg.setFont(inst.font)

    return inst
end


--- Scales the Love2D transform and tracks the cumulative HUD scale factors.
function Hud.scaleCoords(self, scaleX,scaleY)
    self.scaleX = self.scaleX * scaleX
    self.scaleY = self.scaleY * scaleY
    lg.scale(scaleX, scaleY)
end


--- Blits the off-screen render canvas to the window via the screen shader.
function Hud.drawScreen(self)
    if lg.getCanvas() ~= nil then
        return
    end

    -- lg.setShader()
    -- lg.setBlendMode("alpha", "alphamultiply")
    -- lg.setDepthMode()
    local w, h = lg.getDimensions()

    if bloom_enabled and (not postprocessing_canvas
            or postprocessing_canvas:getWidth() ~= Screen.width
            or postprocessing_canvas:getHeight() ~= Screen.height) then
        postprocessing_canvas = lg.newCanvas(Screen.width, Screen.height)
        postprocessing_canvas:setFilter("linear", "linear")
        print("Postprocessing canvas created")
    end

    if not fxaa_source_canvas or fxaa_source_canvas:getWidth() ~= Screen.width
            or fxaa_source_canvas:getHeight() ~= Screen.height then
        fxaa_source_canvas = lg.newCanvas(Screen.width, Screen.height)
        fxaa_source_canvas:setFilter("linear", "linear")
        print("FXAA source canvas created")
    end

    assert(fxaa_source_canvas)
    local sourceWidth = fxaa_source_canvas:getWidth()
    local sourceHeight = fxaa_source_canvas:getHeight()
    local bloomWidth = max(1, floor(sourceWidth * BLOOM_RESOLUTION_SCALE))
    local bloomHeight = max(1, floor(sourceHeight * BLOOM_RESOLUTION_SCALE))

    if bloom_enabled and (not bloom_canvas_a or not bloom_canvas_b
            or bloom_canvas_a:getWidth() ~= bloomWidth
            or bloom_canvas_a:getHeight() ~= bloomHeight
            or bloom_canvas_b:getWidth() ~= bloomWidth
            or bloom_canvas_b:getHeight() ~= bloomHeight) then
        bloom_canvas_a = lg.newCanvas(bloomWidth, bloomHeight)
        bloom_canvas_b = lg.newCanvas(bloomWidth, bloomHeight)
        bloom_canvas_a:setFilter("linear", "linear")
        bloom_canvas_b:setFilter("linear", "linear")
        print("Bloom canvases created at " .. bloomWidth .. "x" .. bloomHeight)
    end

    if FXAA_enabled then
        shader_fxaa:send("resolution", {sourceWidth, sourceHeight})
    end

    local source = Screen.canvas

    lg.push()
        lg.origin()
        lg.setShader()
        lg.setBlendMode("alpha", "alphamultiply")
        lg.setDepthMode()

        if bloom_enabled then
            assert(bloom_canvas_a and bloom_canvas_b and postprocessing_canvas)

            lg.setCanvas(bloom_canvas_a)
                lg.clear(0, 0, 0, 1)
                lg.setShader(shader_bloom_extract)
                    shader_bloom_extract:send("sourceResolution", {sourceWidth, sourceHeight})
                    lg.setColor(1, 1, 1, 1)
                    lg.draw(Screen.canvas, 0,0, 0,
                        bloomWidth / sourceWidth, bloomHeight / sourceHeight)
                lg.setShader()

            local blurStep = BLOOM_RADIUS * BLOOM_RESOLUTION_SCALE

            lg.setCanvas(bloom_canvas_b)
                lg.clear(0, 0, 0, 1)
                lg.setShader(shader_bloom_blur)
                    shader_bloom_blur:send("direction", {blurStep / bloomWidth, 0})
                    lg.draw(bloom_canvas_a, 0,0)
                lg.setShader()

            lg.setCanvas(bloom_canvas_a)
                lg.clear(0, 0, 0, 1)
                lg.setShader(shader_bloom_blur)
                    shader_bloom_blur:send("direction", {0, blurStep / bloomHeight})
                    lg.draw(bloom_canvas_b, 0,0)
                lg.setShader()

            lg.setCanvas(postprocessing_canvas)
                lg.clear(0, 0, 0, 1)
                lg.setShader(shader_postprocessing)
                    shader_postprocessing:send("bloomTex", bloom_canvas_a)
                    lg.setColor(1, 1, 1, 1)
                    lg.draw(Screen.canvas, 0,0)
                lg.setShader()

            source = postprocessing_canvas
        end

        lg.setCanvas({fxaa_source_canvas, depth = true})
            lg.clear(0, 0, 0, 1, true, true)
            lg.setBlendMode("alpha", "alphamultiply")
            lg.setDepthMode()
            lg.setColor(1, 1, 1, 1)

            if not SSAO:drawComposite(source) then
                lg.draw(source, 0,0)
            end

            lg.setDepthMode("lequal", true)
            ViewModel:draw()
            lg.setDepthMode()
        lg.setCanvas()

        if FXAA_enabled then
            lg.setShader(shader_fxaa)
                lg.setColor(1, 1, 1, 1)
                lg.draw(fxaa_source_canvas, 0,0, 0, w / sourceWidth, h / sourceHeight)
            lg.setShader()
        else
            lg.setColor(1, 1, 1, 1)
            lg.draw(fxaa_source_canvas, 0,0, 0, w / sourceWidth, h / sourceHeight)
        end
    lg.pop()

    lg.origin()
    self:scaleCoords(w / self.w, h / self.h)
end


--- Sets the font for native-resolution HUD drawing.
function Hud.applyHudDrawingSettings(self)
    lg.setFont(self.font)
end


--- Draws the blood overlay with opacity increasing linearly below 60% health.
function Hud.drawBloodOverlay(self)
    local healthRatio = Player.health / Player.maxHealth
    local alpha = math.clamp(
        (BLOOD_OVERLAY_HEALTH_THRESHOLD - healthRatio) / BLOOD_OVERLAY_HEALTH_THRESHOLD, 0, 1)

    if alpha == 0 then
        return
    end

    lg.setColor(1,1,1, alpha)
    lg.draw(img_hudBloodOverlay, 0,0, 0,
        self.w / img_hudBloodOverlay:getWidth(), self.h / img_hudBloodOverlay:getHeight())
end


--- Draws the weapon crosshair with kick recoil and charge rotation effects.
function Hud.drawCrosshair(self)
    local crosshair = Player.weapon.crosshair

    local img = crosshair.img
    local count = crosshair.count -- Number of crosshair elements.
    local angPosOffset = crosshair.angPosOffset -- Angular position offset for each crosshair element.
    local angRotOffset = crosshair.angRotOffset -- Angular rotation offset for each crosshair element.
    local posOffset = crosshair.posOffset -- Radial position offset for each crosshair element.
    local midX,midY = self.w * .5, self.h * .5 -- Center coordinates of the HUD.

    local kickFactor = 4.5 -- Multiplier for the weapon kick effect.
    local kickPower = 2.5 -- Exponent for the weapon kick effect calculation.
    local attackTimerMax = Player.weapon.kickTime or Player.weapon.attackTimerMax
    local attack = min(1, Player.attackTimer / attackTimerMax)
    local kick =  (1 - (attack ^ kickPower)) * kickFactor * Player.weapon.kick

    local charge = 0 -- Rotation angle for the weapon charge effect.
    if Player.weapon.chargeTime > 0 then
        charge = Player.chargeTimer / Player.weapon.chargeTime * rad(90)
    end

    local dist = sin(Player.weapon.aimOffset) * 600 + posOffset * 3 + kick

    lg.setColor(1,1,1)
    for a = 0, math.pi * 2, math.pi * 2 / count do
        local ang = a + charge

        local x = midX + cos(ang + angPosOffset) * dist
        local y = midY + sin(ang + angPosOffset) * dist

        lg.draw(img, x,y, ang + angRotOffset, 3,3, img:getWidth() * .5, img:getHeight() * .5)
    end
end


--- Draws the player health bar and numeric value.
function Hud.drawHealth(self)
    local fontSpacing = 6
    local w,h = 300, 42
    local x,y = 30, self.h - 30 - h
    local str = "♥" .. floor(Player.health)

    -- background for the health bar.
    lg.setColor(25 / 255, 30 / 255, 60 / 255)
    lg.rectangle("fill", x,y, w,h)

    -- health bar.
    lg.setColor(215 / 255, 45 / 255, 45 / 255)
    lg.rectangle("fill", x,y, w * Player.health / Player.maxHealth, h)

    lg.setColor(1,1,1)
    lg.print(str, x + fontSpacing,y - 9)
end


--- Draws the player armor bar and numeric value.
function Hud.drawArmor(self)
    local fontSpacing = 6
    local w,h = 300, 42
    local x,y = 30, self.h - 84 - h
    local str = "⦸" .. floor(Player.armor)

    -- background for the armor bar.
    lg.setColor(25 / 255, 30 / 255, 60 / 255)
    lg.rectangle("fill", x,y, w,h)

    -- armor bar.
    lg.setColor(65 / 255, 205 / 255, 115 / 255)
    lg.rectangle("fill", x,y, w * Player.armor / Player.maxArmor, h)

    lg.setColor(1,1,1)
    lg.print(str, x + fontSpacing,y - 9)
end


--- Draws the current weapon ammo bar and numeric value.
function Hud.drawAmmo(self)
    local ammo = Player.ammo[Player.weapon.ammoIndex]
    local w,h = 300, 42
    local x,y = self.w - w - 30, self.h - 30 - h
    local str = floor(ammo.count) .. "⋰"

    -- background for the ammo bar.
    lg.setColor(25 / 255, 30 / 255, 60 / 255)
    lg.rectangle("fill", x,y, w,h)

    -- ammo bar.
    lg.setColor(255 / 255, 170 / 255, 50 / 255)
    lg.rectangle("fill", x + w - w * ammo.count / ammo.maxCount,y, w * ammo.count / ammo.maxCount, h)

    lg.setColor(1,1,1)
    lg.printf(str, x,y - 9, w, "right")
end


--- Draws owned weapon icons and ammo counts in fixed slots above the ammo bar.
function Hud.drawWeapons(self)
    local slotWidth = 60
    local countWidth = 90
    local countSpacing = 18
    local slotSpacing = 50
    local x = self.w - slotWidth - 30
    local y = self.h - 72 - slotSpacing - 6

    for i, slot in ipairs(WEAPON_SLOTS) do
        if contains(Player.weapons, slot.name) then
            if Player.weapon.name == slot.name then
                lg.setColor(255 / 255, 170 / 255, 50 / 255)
            else
                lg.setColor(1,1,1)
            end

            local slotY = y - slotSpacing * (i - 1)
            local ammo = Player.ammo[slot.ammoIndex]

            lg.printf(tostring(floor(ammo.count)), x - countWidth - countSpacing,slotY,
                countWidth, "right")
            lg.printf(slot.icon, x,slotY, slotWidth, "right")
        end
    end
end


--- Draws collected key icons above the armor bar.
function Hud.drawKeys(self)
    local imgs = {img_hudRedKey,img_hudGreenKey,img_hudBlueKey}
    local keys = {"red","green","blue"}
    local spacing = 54
    local x,y = 54, self.h - 138

    lg.setColor(1,1,1)
    for i, pk in ipairs(Player.keys) do
        for j, k in ipairs(keys) do
            if k == pk then
                local img = imgs[j]
                -- draw the key icon.
                lg.draw(img, x + spacing * (i - 1),y, 0, 6,6, img:getWidth() * .5,img:getHeight())
            end
        end
    end
end


--- Draws the boss health bar when an active and non-idle boss is present.
function Hud.drawBossHealth(self)
    for i, e in pairs(Enemy.list) do
        if e.isBoss and e.state ~= "idle" then
            local spacing = 300
            local width = self.w - spacing * 2
            local height = 30
            local y = 30
            local x = self.w * .5 - width * .5

            -- background for the boss health bar.
            lg.setColor(25 / 255, 30 / 255, 60 / 255)
            lg.rectangle("fill", x, y, width,height)

            -- boss health bar.
            lg.setColor(215 / 255, 45 / 255, 45 / 255)
            lg.rectangle("fill", x,y, width * e.health / e.maxHealth,height)
        end
    end
end


--- Resets the cumulative HUD scale factors to 1.
function Hud.resetScale(self)
    self.scaleX = 1
    self.scaleY = 1
end


--- Draws the end-game graphic after the final boss is killed on the last level.
function Hud.drawEndGraphic(self)
    if World.levelName == "e1m6" and Enemy.killed == 1 then
        local img = img_hudEndText

        lg.setColor(1,1,1)
        lg.draw(img, self.w * .5,0, 0, 3,3, img:getWidth() * .5,0)
    end
end


--- Master HUD draw call: resets scale, draws the 3-D scene, then all HUD elements.
function Hud.draw(self)
    self:resetScale()
    self:drawScreen()
    self:applyHudDrawingSettings()

    if Game.state == "playing" or Game.state == "gameover" then
        self:drawBloodOverlay()
    end

    if Game.state == "playing" then
        self:drawCrosshair()
        self:drawHealth()
        self:drawArmor()
        self:drawAmmo()
        self:drawWeapons()
        self:drawKeys()
        self:drawBossHealth()
    end

    self:drawEndGraphic()
end


--- Loads key/end HUD assets and initializes the Hud singleton.
function file:init()
    Hud = Hud:new()
end


--- Calls Hud:draw every frame.
function file:draw()
    Hud:draw()
end


return file
