local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("scene_01_02")
	self:setMusicContinue(true)
end

function scene:script()
	self:setFadeOnLeave(true, 1, 0.25)
	self:setDayTime(false)
	
	self:createLayout()
	
	self:attachLines(0)

	BIKE_01 = { "bike_01", { 
		{ 1, 1, 4, 4 }, 
		{ 1, 5, 4, 4 },
	}, 0.75, 0.075 }
	BIKE_02 = { "bike_02", { 
		{ 1, 1, 4, 4 }, 
		{ 1, 5, 4, 4 },
	}, 0.75, 0.075 }
	BIKE_03 = { "bike_03", { 
		{ 1, 1, 4, 4 }, 
		{ 1, 5, 4, 4 },
	}, 0.75, 0.075 }
	
	RIDER_01 = { "rider_01", { 
		{ 5, 1, 4, 4 },
	} }
	RIDER_04 = { "rider_04", { 
		{ 1, 9, 4, 4 },
	}, 0.75, 0, 0, 8 }
	RIDER_02 = { "rider_02", { 
		{ 5, 5, 4, 4 },
	} }
	RIDER_03 = { "rider_03", { 
		{ 5, 9, 4, 4 },
	} }
	RIDER_05 = { "rider_05", { 
		{ 1, 13, 4, 4 },
	}, 0.75, 0, 0, 8 }
	
	TRUCK = { "truck", {
		{ 9, 1, 9, 4 },
		{ 9, 5, 9, 4 },
		{ 9, 9, 9, 4 },
	}, 0.75, 0.04 }
	CAR = { "car", {
		{ 9, 13, 9, 4 },
		{ 9, 17, 9, 4 },
		{ 9, 21, 9, 4 },
	}, 0.75, 0.04 }
	
	self:createEntity(BIKE_01, 11.5, 4)
	self:startShakeEntity(BIKE_01, "y", 0.03, 0.25)
	self:createEntity(BIKE_02, 10.5, 8)
	self:startShakeEntity(BIKE_02, "y", 0.03, 0.25)
	self:createEntity(BIKE_03, 11.5, 12)
	self:startShakeEntity(BIKE_03, "y", 0.03, 0.25)
	
	self:createEntity(TRUCK, -5, 8)
	self:startShakeEntity(TRUCK, "y", 0.03, 0.25)
	self:createEntity(CAR, -4.5, 12)
	self:startShakeEntity(CAR, "y", 0.03, 0.25)
	
	self:createEnemy(6, 11.5, 12):setBodyType("bike")
	self:createEnemy(7, 10.5, 8):setBodyType("bike")
	self:createEnemy(4, 10.5, 8):setBodyType("bike")
	self:createEnemy(3, 11.5, 4):setBodyType("bike")
	self:createEnemy(5, 11.5, 12):setBodyType("bike")
	
	self:lockCamera(9, 12)
	
	self:setGlobalTimer(function(wait)
		wait(3.25)
		
		self:moveEntity(BIKE_02, 5, 8, 1.25, "out-back")
		self:playSound("entities/bike_start")
		wait(1.75)
		self:moveEntity(BIKE_01, 6, 4, 1.25, "out-back")
		self:playSound("entities/bike_start")
		wait(1.75)
		self:moveEntity(BIKE_03, 6, 12, 1.25, "out-back")
		self:playSound("entities/bike_start")
		wait(3)
	
		self:createText("scene_01_01_01", wait)
		
		wait(1)
		
		self:moveEntity(BIKE_01, 11.5, 4, 1.25, "in-quad")
		self:moveEntity(BIKE_02, 10.5, 8, 1.25, "in-quad")
		self:moveEntity(BIKE_03, 11.5, 12, 1.25, "in-quad")
		
		Timer.tween(3, self, {tileOffsetRowVel = 0.04}, "in-quad")
		
		wait(3)
		
		Timer.tween(3, self, {tileOffsetRowVel = 0.005}, "out-quad")
		
		wait(1.75)
		
		self:moveEntity(TRUCK, 4.5, 8, 2, "out-quad")
		self:moveEntity(CAR, 5, 12, 2, "out-quad")
		
		wait(3)
		
		self:lockCamera(8, 12, 1.5)
		self:zoomCamera(settings.ZOOM * 1.5, 1.5)
		
		wait(0.5)
		
		self:switchToNextState()
	end)
end

function scene:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function scene:update(dt)
	if self.enemies and #self.enemies == 5 and self.entities and #self.entities >= 3 then
		self.enemies[1]:setPosition(self.entities[3].r + self.spriteOffsetRow + 1.0, self.entities[3].c + self.spriteOffsetCol + 0.5)
		self.enemies[1].collider:setPosition(self.enemies[1].collider:getX(), self.enemies[1].collider:getY() + self.entities[3].my)
		self.enemies[2]:setPosition(self.entities[1].r + self.spriteOffsetRow + 1.0, self.entities[1].c + self.spriteOffsetCol + 0.5)
		self.enemies[2].collider:setPosition(self.enemies[2].collider:getX(), self.enemies[2].collider:getY() + self.entities[1].my)
		self.enemies[3]:setPosition(self.entities[1].r + self.spriteOffsetRow + 0.5, self.entities[1].c + self.spriteOffsetCol + 0.5)
		self.enemies[3].collider:setPosition(self.enemies[3].collider:getX(), self.enemies[3].collider:getY() + self.entities[1].my)
		self.enemies[4]:setPosition(self.entities[2].r + self.spriteOffsetRow + 0.5, self.entities[2].c + self.spriteOffsetCol + 0.5)
		self.enemies[4].collider:setPosition(self.enemies[4].collider:getX(), self.enemies[4].collider:getY() + self.entities[2].my)
		self.enemies[5]:setPosition(self.entities[3].r + self.spriteOffsetRow + 0.5, self.entities[3].c + self.spriteOffsetCol + 0.5)
		self.enemies[5].collider:setPosition(self.enemies[5].collider:getX(), self.enemies[5].collider:getY() + self.entities[3].my)
	end
	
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
	
	self:setTileOffset(2, 5)
	self:setSpriteOffset(5, 4)
	
	self.tileOffsetRowVel = 0.008
	Timer.every(0.001, function()
		self:setTileOffset(self.tileOffsetRow + self.tileOffsetRowVel, self.tileOffsetCol)
		if self.tileOffsetRow >= 3 then
			self:setTileOffset(self.tileOffsetRow - 1, self.tileOffsetCol)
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
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
        {W01, W02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02},
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap)
end

return scene