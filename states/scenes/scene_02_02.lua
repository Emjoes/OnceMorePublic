local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("scene_end")
	self:setContinueSkipping(true)
end

function scene:script()
	self:setDayTime(false)
	
	self:createLayout()
	
	self:attachLines(0)
	
	self:lockCamera(4.5, 8)
	self:zoomCamera(settings.ZOOM)
	self:setFillColor({0.05, 0.05, 0.05, 1})
	
	SOLDIER = { "soldier", { 
		{ 1, 1, 4, 4 },
	}, 0.75 }
	
	SCIENTIST = { "scientist", { 
		{ 1, 5, 4, 4 },
	}, 0.75 }
	
	LAYOUT = { "layout", { 
		{ 5, 1, 4, 8 },
	}, 0.75 }
	
	TRUCK_INSIDE = { LAYOUT, SOLDIER, SCIENTIST }
	
	self:createEntity(TRUCK_INSIDE, 4.5, 8)
	self:startShakeEntity(TRUCK_INSIDE, "y", 0.03, 0.25)
	
	Timer.script(function(wait)
		wait(2)
		
		self:createText("scene_02_02", wait)
		
		wait(1)
	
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

function scene:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function scene:leave()
	self:defaultLeave()
end

function scene:createLayout()
	self:setMusic("assets/sfx/musics/scenes/scene_02_01.wav", true)
	self:setSpriteSet("assets/gfx/imgs/scenes/scene_02_02_spriteset.png")
end

return scene