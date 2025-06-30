local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:attachLines(0)
	
	self:setSpriteSet("assets/gfx/imgs/scenes/scene_02.png")

	BIKE_01 = { "bike_01", { 1, 1, 4, 2 } }
	BIKE_02 = { "bike_02", { 3, 3, 4, 2 } }
	BIKE_03 = { "bike_03", { 5, 5, 4, 2 } }
	BIKE_04 = { "bike_04", { 7, 7, 4, 2 } }
	
	self:createEntity(BIKE_01, 3.5, 8)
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