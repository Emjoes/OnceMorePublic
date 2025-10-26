local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setIdentity("levels_menu")
end

function ui:script()
	self:setDayTime(false)
	
	self:createLayout()

	local curLevel = math.min(sm:get("level"), settings.LEVEL_COUNT)
	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local lmt = 190
	local bw, bh, bp, bmv = 700, 60, 20, 80
	local totalH = curLevel * (bh + bp) - bp
	
	self.levelGrades = {}

	for i = 1, curLevel do
		local name = "level_" .. string.format("%02d", i) .. "_01"
		local start = "start_level_" .. string.format("%02d", i)
		
		self:createButton({
			self:getGlobal(start),
			cx - bw / 2, bmv + (i - 1) * (bh + bp),
			bw, bh
		}, function()
			self:reloadAllStates()
			self:setFadeOnLeave(true, 0.2, 1)
			self:setMusicContinue(false)
			self:setNextState(name)
			self:switchToNextState()
		end)
		
		local grade = sm:get("level_" .. string.format("%02d", i) .. "_grade", "")
		if grade ~= "" then
			table.insert(self.levelGrades, {grade, cx - bw / 2 - 64, bmv + (i - 1) * (bh + bp) + 16, {{4, {0, 0, 0}}}})
		end
	end
	
	buttons = {
		{ "back", function()
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:setMusicContinue(true)
			self:setNextState(self.prevIdentity)
			self:switchToNextState()
		end },
	}
	
	local bw, bh, bp, bmv, bmh = 450, 60, 20, 40, 40

	for i, btn in ipairs(buttons) do
		local name, callback = btn[1], btn[2]
		self:createButton({
			self:getGlobal(name),
			cx * 2 - bw - bmh, cy * 2 - bh - bmv,
			bw, bh
		}, callback)
	end
end

function ui:enter(old_state, params)
    self:defaultEnter(old_state, params)
end

function ui:update(dt)
    self:defaultUpdate(dt)
end

function ui:draw()
	self:defaultDraw()
end

function ui:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function ui:keypressed(key, scancode)
	if key == "escape" and not self.leaving and not self.isStartFading then
		return self.buttons[#self.buttons].action()
	end

	self:defaultKeypressed(key, scancode)
end

function ui:leave()
	self:saveOptions()
    self:defaultLeave()
end

function ui:createLayout()
	self:setMusic("uis/main_menu")
end

return ui