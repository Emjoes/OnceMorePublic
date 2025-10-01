local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"
local options = require "config.options"

local scene = GameManager:new("scene")

function scene:load()
	self:setIdentity("scene_complete")
	self:setMusicContinue(false)
end

function scene:script()
	self:loadNextState()
	
	self:createLayout()
	
	self:setBigText(self:getGlobal("big_level_completed"))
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

function scene:keypressed(key, scancode)
	self:defaultKeypressed(key, scancode)
end

function scene:leave()
	self:defaultLeave()
end

function scene:createLayout()
	self:setMusic("scenes/scene_complete")
end

return scene