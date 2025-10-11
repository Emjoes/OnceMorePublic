local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("scene_01_03")
	self:setContinueSkipping(true)
	self:setMusicContinue(true)
end

function scene:script()
	self:setFadeOnLeave(true, 0.25, 0.1)
	self:setDayTime(false)
	
	self:createLayout()
	
	self:attachLines(0)
	
	self:lockCamera(4.5, 8)
	self:zoomCamera(settings.ZOOM)
	self:setFillColor({0.05, 0.05, 0.05, 1})
	
	SOLDIER = { "soldier", { 
		{ 1, 17, 4, 4 },
	}, 0.75, 0, -12, 3 }
	SOLDIER_DEAD = {"soldier_dead", {
		{ 5, 13, 4, 4 },
	}, 0.75, 0, -12, 3 }
	
	SCIENTIST = { "scientist", { 
		{ 1, 21, 4, 4 },
	}, 0.75, 0, 12, 3 }
	
	LAYOUT = { "layout", { 
		{ 5, 17, 4, 8 },
	} }
	LAYOUT_BROKEN = { "layout_broken", { 
		{ 5, 25, 4, 8 },
	} }
	
	BIKE_SHADOW_01 = {"bike_shadow_01", {
		{ 1, 25, 4, 4 },
	} }
	BIKE_SHADOW_02 = {"bike_shadow_02", {
		{ 1, 29, 4, 4 },
	} }
	BIKE_SHADOW_03 = {"bike_shadow_03", {
		{ 1, 33, 4, 4 },
	} }
	
	TRUCK_INSIDE = { LAYOUT, SOLDIER, SCIENTIST }
	
	self:createEntity(TRUCK_INSIDE, 4.5, 8)
	self:startShakeEntity(TRUCK_INSIDE, "y", 0.03, 0.25)
	
	self:createEntity(BIKE_SHADOW_01, 11, 3)
	self:createEntity(BIKE_SHADOW_02, 11, 3)
	self:createEntity(BIKE_SHADOW_03, 11, 3)
	
	self:setGlobalTimer(function(wait)
		wait(2)
		
		self:createText("scene_01_02_01", wait)
		
		wait(1)
		
		self:moveEntity(BIKE_SHADOW_01, -2, 3, 0.8, "linear")
		self:playSound("entities/bike_ride")
		
		wait(0.2)
		self:fadeCamera({1, 1, 1, 1}, 0)
		wait(0.025)
		self:fadeCamera({0, 0, 0, 0}, 0)
		wait(0.2)
		
		self:moveEntity(BIKE_SHADOW_02, -2, 3, 0.8, "linear")
		self:playSound("entities/bike_ride")
		
		wait(0.2)
		self:fadeCamera({1, 1, 1, 1}, 0)
		wait(0.025)
		self:fadeCamera({0, 0, 0, 0}, 0)
		wait(0.2)
		
		self:moveEntity(BIKE_SHADOW_03, -2, 3, 0.8, "linear")
		self:playSound("entities/bike_ride")
		
		wait(0.2)
		self:fadeCamera({1, 1, 1, 1}, 0)
		wait(0.025)
		self:fadeCamera({0, 0, 0, 0}, 0)
		wait(0.2)
		
		wait(1)
		
		self:createText("scene_01_02_02", wait)
		
		wait(0.5)
		
		self:playSound("weapons/flashbang")
		self:fadeCamera({1, 1, 1, 1}, 0.2, wait)
		
		wait(1.75)
		
		self:playSound("weapons/pistol", 20, 0.1, wait)
		
		self:replaceEntity(LAYOUT, LAYOUT_BROKEN)
		self:replaceEntity(SOLDIER, SOLDIER_DEAD)
		self:stopShakeEntity(SCIENTIST)
		
		wait(1)
		
		self:fadeCamera({0, 0, 0, 0}, 5, wait)
		
		self:createText("scene_01_02_03", wait)
		
		wait(0.5)
	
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

function scene:keypressed(key, scancode)
	self:defaultKeypressed(key, scancode)
end

function scene:keyreleased(key)
	self:defaultKeyreleased(key)
end

function scene:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function scene:mousereleased(x, y, button)
	self:defaultMousereleased(x, y, button)
end

function scene:leave()
	self:defaultLeave()
end

function scene:createLayout()
	self:setMusic("scenes/scene_01_01_01")
	self:setSpriteSet("assets/gfx/imgs/scenes/scene_01_spriteset.png")
end

return scene