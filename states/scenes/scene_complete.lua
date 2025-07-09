local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"
local options = require "config.options"

local scene = GameManager:new("scene")

function scene:script()
	self:loadNextState()
	
	self:createLayout()
	
	self:attachLines(0)
	
	self:setBigText("LEVEL\nCOMPLETED")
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

function scene:keypressed(key)
	self:switchToNextState()
end

function scene:leave()
	self:defaultLeave()
end

function scene:createLayout()
	self:setMusic("assets/sfx/musics/scenes/scene_complete.wav", false)
end

return scene