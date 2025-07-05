local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("scene_end")
	self:setDayTime(false)
	
	self:createLayout()
	
	self:attachLines(0)
	
	self:zoomCamera(settings.ZOOM)
	
	self:lockCamera(4.5, 8)
	
	Timer.after(5, function()
		self:switchToNextState()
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

function scene:keypressed(key)
	self:defaultKeypressed(key)
end

function scene:leave()
	self:defaultLeave()
end

function scene:createLayout()
	self:setMusic("assets/sfx/musics/scenes/scene_02_01.wav", true)
end

return scene