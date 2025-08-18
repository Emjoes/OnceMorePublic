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
	
	RIDER_01 = { "rider_01", { 
		{ 5, 33, 4, 4 },
	}, 0.75 }
	RIDER_02 = { "rider_02", { 
		{ 9, 33, 4, 4 },
	}, 0.75 }
	RIDER_03 = { "rider_03", { 
		{ 13, 33, 4, 4 },
	}, 0.75 }
	RIDER_04 = { "rider_04", { 
		{ 1, 37, 4, 4 },
	}, 0.75 }
	RIDER_05 = { "rider_05", { 
		{ 5, 37, 4, 4 },
	}, 0.75 }
	
	TRUCK = { "truck", {
		{ 9, 25, 9, 4 },
	}, 0.75 }
	
	CAR = { "car", {
		{ 9, 29, 9, 4 },
	}, 0.75 }
	
	self:createEntity(RIDER_01, 3, 4, 150)
	self:createEntity(RIDER_04, 2.25, 6, 165)
	self:createEntity(RIDER_02, 2, 8, 180)
	self:createEntity(RIDER_05, 2.25, 10, 195)
	self:createEntity(RIDER_03, 3, 12, 210)
	
	self:createEntity(BIKE_01, 1.5, 4, 55)
	self:createEntity(BIKE_02, 0.8, 8, 80)
	self:createEntity(BIKE_03, 1, 12, -55)
	
	self:createEntity(TRUCK, 9.75, 7, -10)
	self:createEntity(CAR, 11.75, 12, 40)
	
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

function scene:keypressed(key)
	self:defaultKeypressed(key)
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