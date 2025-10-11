local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("level_02_01")
	self:setContinueSkipping(true)
	self:setMusicContinue(false)
end

function scene:script()
	self:setDayTime(false)
	
	self:createLayout()
	
	self:attachLines(0)

	BIKE_01 = { "bike_01", { 
		{ 1, 1, 4, 4 },
	}, 0.75 }
	BIKE_02 = { "bike_02", { 
		{ 1, 1, 4, 4 }, 
	}, 0.75 }
	BIKE_03 = { "bike_03", { 
		{ 1, 1, 4, 4 }, 
	}, 0.75 }
	
	TRUCK = { "truck", {
		{ 9, 25, 9, 4 },
	}, 0.75 }
	CAR = { "car", {
		{ 9, 29, 9, 4 },
	}, 0.75 }
	
	self:createEntity(BIKE_01, 1.5, 4, 55)
	self:createEntity(BIKE_02, 0.8, 8, 80)
	self:createEntity(BIKE_03, 1, 12, -55)
	
	self:createEntity(TRUCK, 9.75, 7, -10)
	self:createEntity(CAR, 11.75, 12, 40)
	
	self:createEnemy(4, 5, 8.5).rotation = math.rad(150)
	self:createEnemy(3, 4, 12.5).rotation = math.rad(180)
	self:createEnemy(5, 5, 16.5).rotation = math.rad(210)
	self:createEnemy(7, 4.25, 10.5).rotation = math.rad(165)
	self:createEnemy(6, 4.25, 14.5).rotation = math.rad(195)
	
	self:setGlobalTimer(function(wait)
		wait(1)
		
		self:createText("scene_01_03_01", wait)
		
		wait(1)
		
		self:fadeCamera("in", 3, wait)
		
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
    self:setTileSet("assets/gfx/imgs/scenes/scene_01_tileset.png")
	self:setSpriteSet("assets/gfx/imgs/scenes/scene_01_spriteset.png")
	
	self:setTileOffset(-0.5, 5)
	self:setSpriteOffset(1.5, 4)

    NAN = {0, 0}

    F01 = {1, 1}
    F02 = {1, 2}
    F03 = {1, 3}

    local floorMap = {
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
        {NAN, F03, F03, F03, F01, F02, F03, F03, F01, F02, F03, F03, F03, NAN},
    }

    W01 = {2, 1}
    W02 = {2, 2}

    local wallMap = {
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap)
end

return scene