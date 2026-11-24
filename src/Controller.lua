-- Keyboard and mouse input abstraction for player actions and menu navigation.
local file = {priority = 0}

Controller = {}


--- Creates a Controller with default key bindings and zeroed mouse state.
function Controller:new()
    local inst = Class:init(Controller)

    inst.binds = {
        moveForward = {"w"},
        moveBack = {"s"},
        moveLeft = {"a"},
        moveRight = {"d"},
        jump = {"space"},
        interact = {"e", "Mouse2"},
        gameSave = {"f1"},
        gameLoad = {"f2"},
        toggleLighting = {"f3"},
        toggleFog = {"f4"},
        toggleFXAA = {"f5"},
        toggleSSAO = {"f6"},
        toggleBloom = {"f7"},
        toggleNormalMapping = {"f8"},
        toggleFullscreen = {"f12"},
        fire = {"Mouse1"},
        melee = {"q", "Mouse3"},
        equipPistol = {"1"},
        equipShotgun = {"2"},
        equipMachinegun = {"3"},
        equipChargerifle = {"4"},
        equipRocketLauncher = {"5"},
        menuSelect = {"Mouse1"},
        pause = {"escape"},
        nextWeapon = {"wheelDown"},
        previousWeapon = {"wheelUp"},
    }

    inst.mouse = {
        moved = false,
        sensitivity = 0.25,
        dx = 0,
        dy = 0,
        x = 0,
        y = 0
    }
    return inst
end


--- Sets the mouse aim sensitivity multiplier.
function Controller.setAimSensitivity(self, sensitivity)
    self.mouse.sensitivity = sensitivity
end


--- Clears the mouse delta when the mouse was not moved this frame.
function Controller.resetMouseDelta(self)
    if not self.mouse.moved then
        self.mouse.dx = 0
        self.mouse.dy = 0
    else
        self.mouse.moved = false
    end
end


--- Toggles fullscreen mode when the F12 is pressed.
function Controller.toggleFullscreen(self)
    if Input:isPressed(self.binds.toggleFullscreen) then
        lw.setFullscreen(not lw.getFullscreen())
        print("Fullscreen: "..tostring(lw.getFullscreen()))
        Settings:setFullscreen(lw.getFullscreen())
    end
end


--- Toggles lighting when the F3 is pressed.
function Controller.toggleLighting(self)
    if Input:isScancodePressed(self.binds.toggleLighting[1]) then
        lighting_enabled = not lighting_enabled
        print("Lighting: "..tostring(lighting_enabled))
        Settings:setVisualSetting("lighting", lighting_enabled)
    end
end


--- Toggles fog when the F4 is pressed.
function Controller.toggleFog(self)
    if Input:isScancodePressed(self.binds.toggleFog[1]) then
        fog_enabled = not fog_enabled
        if Lighting.shader:hasUniform("fogDensity") then
            if fog_enabled then
                Lighting.shader:send("fogDensity", FOG_DENSITY)
            else
                Lighting.shader:send("fogDensity", 0)
            end
            print("Fog: "..tostring(fog_enabled))
        end
        Settings:setVisualSetting("fog", fog_enabled)
    end
end


--- Toggles FXAA when the F5 is pressed.
function Controller.toggleFXAA(self)
    if Input:isPressed(self.binds.toggleFXAA) then
        FXAA_enabled = not FXAA_enabled
        print("FXAA: "..tostring(FXAA_enabled))
        Settings:setVisualSetting("fxaa", FXAA_enabled)
    end
end


--- Toggles SSAO when the F6 is pressed.
function Controller.toggleSSAO(self)
    if Input:isPressed(self.binds.toggleSSAO) then
        SSAO_enabled = not SSAO_enabled
        if SSAO then
            SSAO:invalidate()
        end
        print("SSAO: "..tostring(SSAO_enabled))
        Settings:setVisualSetting("ssao", SSAO_enabled)
    end
end


--- Toggles bloom when F7 is pressed without affecting normal mapping.
function Controller.toggleBloom(self)
    if Input:isScancodePressed(self.binds.toggleBloom[1]) then
        bloom_enabled = not bloom_enabled
        print("Bloom: "..tostring(bloom_enabled))
        Settings:setVisualSetting("bloom", bloom_enabled)
    end
end


--- Toggles normal mapping when F8 is pressed without affecting bloom.
function Controller.toggleNormalMapping(self)
    if Input:isScancodePressed(self.binds.toggleNormalMapping[1]) then
        normal_mapping_enabled = not normal_mapping_enabled
        print("Normal mapping: "..tostring(normal_mapping_enabled))
        Settings:setVisualSetting("normalMapping", normal_mapping_enabled)
    end
end


--- Saves the current game state to the quick-save slot when F1 is pressed.
function Controller.saveGame(self)
    if Input:isScancodePressed(self.binds.gameSave[1]) then
        Persistence:save()
    end
end


--- Loads the quick-save slot when F2 is pressed.
function Controller.loadGame(self)
    if Input:isScancodePressed(self.binds.gameLoad[1]) then
        Persistence:load()
    end
end


--- Stores the current OS cursor screen position.
function Controller.setMousePos(self)
    self.mouse.x = lm.getX()
    self.mouse.y = lm.getY()
end


--- Runs all per-frame input housekeeping.
function Controller.update(self)
    self:resetMouseDelta()
    self:saveGame()
    self:loadGame()
    self:toggleFullscreen()
    self:toggleLighting()
    self:toggleFog()
    self:toggleFXAA()
    self:toggleSSAO()
    self:toggleBloom()
    self:toggleNormalMapping()
    self:setMousePos()
end


--- Returns the movement direction in radians, or false if no movement key is held.
function Controller.getMoveDir(self)
    local dx,dz = 0,0
    local returnDir

    if Input:isDown(self.binds.moveForward) then dz = dz - 1 end
    if Input:isDown(self.binds.moveBack) then dz = dz + 1 end
    if Input:isDown(self.binds.moveLeft) then dx = dx - 1 end
    if Input:isDown(self.binds.moveRight) then dx = dx + 1 end

    if dx ~= 0 or dz ~= 0 then
        returnDir = math.atan2(dz, dx)
    else
        returnDir = false
    end

    return returnDir
end


--- Returns true while the jump key is held.
function Controller.isJumping(self)
    return Input:isDown(self.binds.jump)
end


--- Returns mouse delta scaled by sensitivity and delta-time for camera rotation.
function Controller.getCameraDirDelta(self)
    return self.mouse.dx * self.mouse.sensitivity * hdt, self.mouse.dy * self.mouse.sensitivity * hdt
end


--- Returns true on the frame the interact key is pressed.
function Controller.isInteracting(self)
    return Input:isPressed(self.binds.interact)
end


--- Returns true while the fire button is held.
function Controller.isFiring(self)
    return Input:isDown(self.binds.fire)
end


--- Returns true on the frame the melee key is pressed.
function Controller.isMeleeing(self)
    return Input:isPressed(self.binds.melee)
end


--- Returns true on the frame the menu-select button is released.
function Controller.isMenuSelecting(self)
    return Input:isReleased(self.binds.menuSelect)
end


--- Returns true while the menu-select button is held.
function Controller.isMenuHolding(self)
    return Input:isDown(self.binds.menuSelect)
end


--- Returns the cursor position scaled into HUD space.
function Controller.getCursorPos(self)
    local windowW,windowH = lg.getDimensions()
    local mx = self.mouse.x / (windowW / Hud.w)
    local my = self.mouse.y / (windowH / Hud.h)

    return max(0, min(Hud.w, mx)),max(0, min(Hud.h, my))
end


--- Returns true on the frame the pause key is pressed.
function Controller.toggledPause(self)
    return Input:isPressed(self.binds.pause)
end


--- Returns the weapon to switch to based on hotkeys, scroll wheel, or a direct index.
function Controller.getSwappedWeapon(self, index)
    local weapons = {
        weapon_pistol,
        weapon_shotgun,
        weapon_machinegun,
        weapon_chargerifle,
        weapon_rocketlauncher
    }

    if index then
        return weapons[index]
    end

    local newWeapon

    if Input:isPressed(self.binds.equipPistol) then
        newWeapon = weapons[1]
    end
    if Input:isPressed(self.binds.equipShotgun) then
        newWeapon = weapons[2]
    end
    if Input:isPressed(self.binds.equipMachinegun) then
        newWeapon = weapons[3]
    end
    if Input:isPressed(self.binds.equipChargerifle) then
        newWeapon = weapons[4]
    end
    if Input:isPressed(self.binds.equipRocketLauncher) then
        newWeapon = weapons[5]
    end

    for i = 1, #weapons do
        if not newWeapon and weapons[i].name == Player.weapon.name then
            index = i
        end
    end

    if index then
        if Input:isPressed(self.binds.nextWeapon) then
            newWeapon = weapons[(index + 1) % #weapons]
        end
        if Input:isPressed(self.binds.previousWeapon) then
            newWeapon = weapons[(index - 1) % #weapons]
        end
    end

    if newWeapon == nil then
        newWeapon = false
    end

    return newWeapon
end


--- Captures raw mouse delta from Love2D for camera rotation.
function love.mousemoved(x,y, dx,dy)
    Controller.mouse.dx = dx
    Controller.mouse.dy = dy
    Controller.mouse.moved = true
end


function file:init()
    Controller = Controller:new()
end


function file:update()
    Controller:update()
end


return file
