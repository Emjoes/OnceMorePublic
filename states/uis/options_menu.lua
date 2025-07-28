local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setIdentity("options_menu")
end

function ui:script()
	self:setDayTime(false)
	
	self:createLayout()
	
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
			self:saveOptions()
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:setMusicContinue(true)
			self:setNextState("main_menu")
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
	self:defaultDraw()
end

function ui:mousepressed(button, x, y)
	self:defaultMousepressed(button, x, y)
end

function ui:keypressed(key)
	self:defaultKeypressed(key)
end

function ui:leave()
    self:defaultLeave()
end

function ui:createLayout()
	self:setMusic("uis/main_menu")
end

return ui