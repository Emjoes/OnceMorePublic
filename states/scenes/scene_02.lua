local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("scene_end")
	self:setMusic("assets/sfx/musics/scenes/scene_02.wav", true)
	
	self:createLayout()
	
	self:setSpriteSet("assets/gfx/imgs/scenes/scene_02_spriteset.png")
	
	self:attachLines(0)
	
	self:setDayTime(false)

	BIKE_01 = { "bike_01", { 
		{ 1, 1, 4, 4 }, 
		{ 1, 5, 4, 4 },
	}, 0.75, 0.075 }
	RIDER_01 = { "rider_01", { 
		{ 5, 1, 4, 4 },
	}, 0.75 }
	BIKE_RIDER_01 = { BIKE_01, RIDER_01 }
	
	BIKE_02 = { "bike_02", { 
		{ 1, 1, 4, 4 }, 
		{ 1, 5, 4, 4 },
	}, 0.75, 0.075 }
	RIDER_02 = { "rider_02", { 
		{ 5, 1, 4, 4 },
	}, 0.75 }
	BIKE_RIDER_02 = { BIKE_02, RIDER_02 }
	
	BIKE_03 = { "bike_03", { 
		{ 1, 1, 4, 4 }, 
		{ 1, 5, 4, 4 },
	}, 0.75, 0.075 }
	RIDER_03 = { "rider_03", { 
		{ 5, 1, 4, 4 },
	}, 0.75 }
	BIKE_RIDER_03 = { BIKE_03, RIDER_03 }
	
	self:createEntity(BIKE_RIDER_01, 6, 4)
	self:startShakeEntity(BIKE_RIDER_01, "y", 0.03, 0.25)
	
	self:createEntity(BIKE_RIDER_02, 5, 8)
	self:startShakeEntity(BIKE_RIDER_02, "y", 0.03, 0.25)
	
	self:createEntity(BIKE_RIDER_03, 6, 12)
	self:startShakeEntity(BIKE_RIDER_03, "y", 0.03, 0.25)
	
	Timer.script(function(wait)
		wait(1)
	
		self:createText("scene_02_01", wait)
		
		wait(0.5)
		
		self:moveEntity(BIKE_RIDER_01, 6.5, 4, 1)
		self:moveEntity(BIKE_RIDER_02, 5.5, 8, 1)
		self:moveEntity(BIKE_RIDER_03, 6.5, 12, 1)
		
		wait(1)
		
		self:moveEntity(BIKE_RIDER_01, -1, 4, 2.5)
		self:moveEntity(BIKE_RIDER_02, -1, 8, 2.5)
		self:moveEntity(BIKE_RIDER_03, -1, 12, 2.5)
		
		wait(3)
		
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
    self:setTileSet("assets/gfx/imgs/scenes/scene_02_tileset.png")
	
	self:setTileOffset(0, 1)
	
	Timer.every(0.001, function()
		self:setTileOffset(self.tileOffsetRow + 0.01, 1)
		if self.tileOffsetRow >= 1 then
			self:setTileOffset(self.tileOffsetRow - 1, 1)
		end
	end)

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
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap)
end

return scene