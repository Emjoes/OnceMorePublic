local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setSpriteSet("assets/gfx/imgs/scenes/scene_02.png")
	
	self:attachLines(0)

	BIKE_01 = { "bike_01", { 1, 1, 4, 4, 0.75 } }
	BIKE_02 = { "bike_02", { 1, 5, 4, 4, 0.75 } }
	BIKE_03 = { "bike_03", { 1, 9, 4, 4, 0.75 } }
	BIKE_04 = { "bike_04", { 1, 13, 4, 4, 0.75 } }
	
	self:createPlayer(4, 8):setBodyType("bike"):startShake("y", 0.03, 0.25)
	
	self:createEntity(BIKE_04, 4, 8)
	self:startShakeEntity(BIKE_04, "y", 0.03, 0.25)
	
	Timer.script(function(wait)
		wait(3)
		
		--self.player:stopShake()
		--self:stopShakeEntity(BIKE_04)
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