-- Timed on-screen text messages displayed at the centre of the screen.
local file = {priority = 10, renderAfter = true}

Message = { list = {} }

--- Creates a new timed on-screen message string.
function Message:new(str, timer)
	local inst = Class:init(Message)

	inst.str = str
	inst.timer = timer or 4

	table.insert(Message.list, inst)

	return inst
end


--- Decrements the display timer and destroys the message when it expires.
function Message.dissapear(self)
	self.timer = max(0, self.timer - hdt)

	if self.timer == 0 then
		self:destroy()
	end
end

--- Runs per-frame message timer update.
function Message.update(self)
	self:dissapear()
end


--- Removes the message from the global list.
function Message.destroy(self)
	removeFromTable(Message.list, self)
end


--- Loads the message font.
function file:init()
	Message.font = lg.newImageFont("assets/fonts/default.png",
		"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789#.,!?: ]['%/=+ö?", 2)
end

local function _updateMessages()
	for i, m in pairs(Message.list) do
		m:update()
	end
end

function file:update()
	_updateMessages()
end

local function _drawMessages()
	local w,h = Screen.width,Screen.height
	local scaleX = Screen.width / Screen.baseWidth * 2
	local scaleY = Screen.height / Screen.baseHeight * 2
	local spacing = 14 * scaleY

	for i, m in pairs(Message.list) do
		local y = (i - 1) * spacing + 10
		local alpha = min(1, m.timer)

		lg.setColor(0,0,1, alpha)
		lg.setFont(Message.font)
		lg.printf(m.str, 0, y, w / scaleX, "center", 0, scaleX,scaleY)
	end
end

function file:draw()
	_drawMessages()
end

-- [[ RETURN ]] --
return file
