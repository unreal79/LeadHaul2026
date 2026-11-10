-- Player HUD: crosshair, health/armor/ammo bars, key icons, boss health.
local file = {priority = 11, renderAfter = true}

Hud = {}

local shader_screen = lg.newShader("assets/shaders/postprocessing.glsl")

local i_hudGreenKey = lg.newImage("assets/pickups/greenKey.png")
local i_hudBlueKey = lg.newImage("assets/pickups/blueKey.png")
local i_hudRedKey = lg.newImage("assets/pickups/redKey.png")
local i_hudEndText = lg.newImage("assets/hud/end.png")


--- Creates the HUD singleton with the image font and default scale state.
function Hud:new()
    local inst = Class:init(Hud)

    inst.defaultW,inst.defaultH = 1280,720
    inst.scale = 2
    inst.scaleX = 1
    inst.scaleY = 1
    inst.w, inst.h = inst.defaultW / inst.scale, inst.defaultH / inst.scale

    inst.font = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 14)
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
    -- When the game is rendering to the off-screen post-process canvas, do not
    -- force the UI layer onto the default destination before the shader pass.
    if lg.getCanvas() ~= nil then
        return
    end

    lg.setCanvas()
    local w,h = lg.getDimensions()
    self:scaleCoords(w / Screen.width, h / Screen.height)

    shader_screen:send("resolution", {w, h})
    if SSAO then
        SSAO:applyToShader(shader_screen)
    end
    lg.setShader(shader_screen)
        -- shader_screen:send("time", time)
        -- shader_screen:send("health", Player.health)
        -- shader_screen:send("maxHealth", Player.maxHealth)
        lg.setColor(1, 1, 1)
        lg.draw(Screen.canvas, 0,0)
    lg.setShader()
end


--- Sets the font and scales the transform to HUD-space coordinates.
function Hud.applyHudDrawingSettings(self)
    lg.setFont(self.font)
    self:scaleCoords(Screen.width / self.defaultW * self.scale,
            Screen.height / self.defaultH * self.scale)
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

    local kickFactor = 1.5 -- Multiplier for the weapon kick effect.
    local kickPower = 2.5 -- Exponent for the weapon kick effect calculation.
    local attackTimerMax = Player.weapon.kickTime or Player.weapon.attackTimerMax
    local attack = min(1, Player.attackTimer / attackTimerMax)
    local kick =  (1 - (attack ^ kickPower)) * kickFactor * Player.weapon.kick

    local charge = 0 -- Rotation angle for the weapon charge effect.
    if Player.weapon.chargeTime > 0 then
        charge = Player.chargeTimer / Player.weapon.chargeTime * rad(90)
    end

    local dist = sin(Player.weapon.aimOffset) * 200 + posOffset + kick

    lg.setColor(1,1,1)
    for a = 0, math.pi * 2, math.pi * 2 / count do
        local ang = a + charge

        local x = midX + cos(ang + angPosOffset) * dist
        local y = midY + sin(ang + angPosOffset) * dist

        lg.draw(img, x,y, ang + angRotOffset, 1,1, img:getWidth() * .5, img:getHeight() * .5)
    end
end


--- Draws the player health bar and numeric value.
function Hud.drawHealth(self)
    local fontSpacing = 2
    local w,h = 100, 14
    local x,y = 10, self.h - 10 - h
    local str = "♥" .. floor(Player.health)

    -- background for the health bar.
    lg.setColor(25 / 255, 30 / 255, 60 / 255)
    lg.rectangle("fill", x,y, w,h)

    -- health bar.
    lg.setColor(215 / 255, 45 / 255, 45 / 255)
    lg.rectangle("fill", x,y, w * Player.health / Player.maxHealth, h)

    lg.setColor(1,1,1)
    lg.print(str, x + fontSpacing,y - 3)
end


--- Draws the player armor bar and numeric value.
function Hud.drawArmor(self)
    local fontSpacing = 2
    local w,h = 100, 14
    local x,y = 10, self.h - 28 - h
    local str = "⦸" .. floor(Player.armor)

    -- background for the armor bar.
    lg.setColor(25 / 255, 30 / 255, 60 / 255)
    lg.rectangle("fill", x,y, w,h)

    -- armor bar.
    lg.setColor(65 / 255, 205 / 255, 115 / 255)
    lg.rectangle("fill", x,y, w * Player.armor / Player.maxArmor, h)

    lg.setColor(1,1,1)
    lg.print(str, x + fontSpacing,y - 3)
end


--- Draws the current weapon ammo bar and numeric value.
function Hud.drawAmmo(self)
    local ammo = Player.ammo[Player.weapon.ammoIndex]
    local fontSpacing = 2
    local w,h = 100, 14
    local x,y = self.w - w - 10, self.h - 10 - h
    local str = floor(ammo.count) .. "⋰"

    -- background for the ammo bar.
    lg.setColor(25 / 255, 30 / 255, 60 / 255)
    lg.rectangle("fill", x,y, w,h)

    -- ammo bar.
    lg.setColor(255 / 255, 170 / 255, 50 / 255)
    lg.rectangle("fill", x + w - w * ammo.count / ammo.maxCount,y, w * ammo.count / ammo.maxCount, h)

    lg.setColor(1,1,1)
    lg.printf(str, x,y - 3, w, "right")
end


--- Draws collected key icons in the bottom-right corner.
function Hud.drawKeys(self)
    local imgs = {i_hudRedKey,i_hudGreenKey,i_hudBlueKey}
    local keys = {"red","green","blue"}
    local spacing = 18
    local x,y = self.w - 18, self.h - 30

    lg.setColor(1,1,1)
    for i, pk in pairs(Player.keys) do
        for j, k in pairs(keys) do
            if k == pk then
                local img = imgs[j]
                -- draw the key icon.
                lg.draw(img, x - spacing * (i - 1),y, 0, 2,2, img:getWidth() * .5,img:getHeight())
            end
        end
    end
end


--- Draws the boss health bar when an active and non-idle boss is present.
function Hud.drawBossHealth(self)
    for i, e in pairs(Enemy.list) do
        if e.isBoss and e.state ~= "idle" then
            local spacing = 100
            local width = self.w - spacing * 2
            local height = 10
            local y = 10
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
        local img = i_hudEndText

        lg.setColor(1,1,1)
        lg.draw(img, self.w * .5,0, 0, 1,1, img:getWidth() * .5,0)
    end
end


--- Master HUD draw call: resets scale, draws the 3-D scene, then all HUD elements.
function Hud.draw(self)
    self:resetScale()
    self:drawScreen()
    self:applyHudDrawingSettings()

    if Game.state == "playing" then
        self:drawCrosshair()
        self:drawHealth()
        self:drawArmor()
        self:drawAmmo()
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
