local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:script()
	self:setDayTime(self.params.lastDayTime)
	
	self:setBigText("ONCE MORE")
	
	Timer.after(1, function()
		self:switchToPrevState()
	end)
end

function scene:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function scene:update(dt)
	self:defaultUpdate(dt)
end

function scene:draw()
	self:defaultDraw()
end

function scene:leave()
	self:defaultLeave()
end

return scene