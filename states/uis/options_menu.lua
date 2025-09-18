local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setIdentity("options_menu")
end

function ui:script()
	if self.prevIdentity == "pause_menu" then
		self:setFillColor({0, 0, 0, 0})
		self:fadeCamera({0, 0, 0, 0.8}, 0)
	elseif self.prevIdentity == "main_menu" then
		self:setDayTime(false)
		self:setFillColor(nil)
	end
	
	self:setOptions("game")
	
	local buttons = {
		{ "game", function()
			self:setOptions("game")
		end },
		{ "video", function()
			self:setOptions("video")
		end },
		{ "audio", function()
			self:setOptions("audio")
		end },
		{ "controls", function()
			self:setOptions("controls")
		end },
	}
	
	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local bh, bp, bmv, bmh = 60, 20, 40, 40
	local bw = ((cx - bmh) * 2 - bp * (#buttons - 1)) / #buttons

	for i, btn in ipairs(buttons) do
		local name, callback = btn[1], btn[2]
		
		self:createButton({
			self:getGlobal(name),
			bmh + (i - 1) * (bw + bp), bmv,
			bw, bh
		}, callback, true, i == 1)
		
		if i == 1 then
			callback()
		end
	end
	
	buttons = {
		{ "back", function()
			if self.prevIdentity == "pause_menu" then
				self:setFadeOnLeave(false)
			elseif self.prevIdentity == "main_menu" then
				self:setFadeOnLeave(true, 0.2, 0.1)
			end
			
			self:setMusicContinue(true)
			self:setNextState(self.prevIdentity)
			self:switchToNextState()
		end },
	}
	
	local bh, bp, bmv, bmh = 60, 20, 40, 40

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
	if self.prevIdentity == "pause_menu" and self.level_state then
		self.level_state.withoutSuit = true
		self.level_state:draw()
		self.level_state.withoutSuit = nil
	end
	self:defaultDraw()
end

function ui:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function ui:keypressed(key)
	if key == "escape" and not self.leaving and not self.isStartFading then
		return self.buttons[#self.buttons].action()
	end
	
	self:defaultKeypressed(key)
end

function ui:leave()
	self:saveOptions()
    self:defaultLeave()
end

return ui