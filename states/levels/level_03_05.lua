local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("level_03_03")
	self:setIdentity("level_03_05")
	self:setMusicContinue(true)
end

function level:script()
	self:setBlockSkipping(true)

	self:createLayout()
	
	player = self:createPlayer(4.5, 4.5)
	player.rotation = math.pi
	
	self.doorEnemies1 = {}
	self.doorEnemies2 = {}
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 22.5, 3.5, {
		{"walk", 7.5, 3.5},
		{"turn", 0},
		{"stay", 2},
		{"walk", 26.5, 3.5},
		{"turn", 180},
		{"stay", 2},
	}):setNewWeapon("shotgun"))
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 3.5, 18.5, {
		{"walk", 3.5, 18.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("shotgun"))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 8, 18.5, {
		{"walk", 8, 18.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRadius(210))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 11, 18.5, {
		{"walk", 11, 18.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRadius(210))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 19, 18.5, {
		{"walk", 19, 18.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRadius(210))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 22, 18.5, {
		{"walk", 22, 18.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRadius(210))
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 3, 15, {
		{"walk", 3, 7},
		{"walk", 27, 7},
		{"walk", 27, 15},
		{"walk", 3, 15},
	}):setNewWeapon("shotgun"))
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 27, 7, {
		{"walk", 27, 15},
		{"walk", 3, 15},
		{"walk", 3, 7},
		{"walk", 27, 7},
	}):setNewWeapon("shotgun"))
	
	self:createEnemy(1, 26.5, 19, {
		{"walk", 26.5, 19},
		{"turn", 90},
		{"stay", -1},
	})
	
	self:closeDoors(3, 6, true)
	
	self:addSniperLine("h", 2, 12, -25, 1, 6)
	self:addSniperLine("h", 6, 16, -25, 1, 6)
	self:addSniperLine("h", 10, 20, -25, 1, 6)

	self:setExitArrow(4.25, 2.5)
	self:setExitCollider(2, 0, 2, 2)
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	if self.doorEnemies1 and self.doorEnemies2 and self.doors and #self.doors ~= 0 then
		local c1 = self:countAliveEnemies(self.doorEnemies1, true)
		local c2 = self:countAliveEnemies(self.doorEnemies1) + self:countAliveEnemies(self.doorEnemies2)
		
		if c1 == 0 and self.doors[3].forced and self.doors[4].forced then
			self:unforceDoor(3)
			self:unforceDoor(4)
		end
		
		if c2 == 0 and self.doors[5].forced and self.doors[6].forced then
			self:unforceDoor(5)
			self:unforceDoor(6)
		end
	end
	
	self:defaultUpdate(dt)
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function level:keypressed(key)
	self:defaultKeypressed(key)
end

function level:mousereleased(x, y, button)
	self:defaultMousereleased(x, y, button)
end

function level:keyreleased(key)
	self:defaultKeyreleased(key)
end

function level:leave()
	self:defaultLeave()
end

function level:createLayout()
	self:setMusic("levels/level_03_01_01")
    self:setTileSet("assets/gfx/imgs/levels/level_03_01_tileset.png")

    NAN = {0, 0}

    F01 = {7, 7}
    F02 = {7, 8}
    F03 = {7, 9}

    local floorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    W01 = {2, 4}
    W02 = {3, 4}
    W03 = {4, 2}
    W04 = {4, 3}
    W05 = {4, 5}
    W06 = {4, 6}
    W07 = {5, 4}
    W08 = {6, 4}
    W09 = {3, 1}
    W10 = {1, 4}
    W11 = {1, 5}
    W12 = {3, 2}
    W13 = {5, 3}
    W14 = {3, 3}
    W15 = {5, 2}
    W16 = {4, 1}
    W17 = {4, 7}
    W18 = {5, 1}
    W19 = {7, 5}
    W20 = {7, 4}

    local wallMap = {
        {W09, W10, W10, W10, W10, W10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W10, W10, W10, W10, W11},
        {W16, W14, W20, W20, W15, W14, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W15, W14, W20, W20, W15, W17},
        {W16, W17, W09, W11, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {W16, W17, W16, W17, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {W16, W13, W12, W17, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W14, W20, W19, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W13, NAN, NAN, W12, W17},
        {W16, W17, NAN, NAN, W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W14, NAN, NAN, W15, W17},
        {W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, NAN, NAN, W16, W17},
        {W16, W13, W10, W10, W12, W13, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W12, W13, W10, W10, W12, W17},
        {W18, W20, W20, W20, W20, W20, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W20, W20, W20, W20, W20, W19},
    }

    G01 = {4, 8}
    G02 = {4, 9}
    G03 = {4, 10}
    G05 = {4, 12}
    G06 = {5, 9}
    G07 = {5, 10}
    G08 = {5, 11}
    G09 = {5, 12}
    G10 = {6, 8}
    G11 = {6, 9}
    G12 = {5, 8}
    G13 = {4, 11}

    local glassMap = {
        {NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, G07, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, G02, NAN, NAN, G01, G02},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G10, G11, NAN, NAN, G10, G11},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, G02, NAN, NAN, G01, G02},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G10, G11, NAN, NAN, G10, G11},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, G07, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, NAN, NAN, NAN, NAN, NAN},
    }

    D01 = {1, 8}
    D02 = {1, 9}
    D03 = {1, 10}
    D04 = {1, 11}
    D05 = {1, 12}
    D06 = {2, 8}
    D07 = {2, 9}
    D08 = {2, 10}
    D09 = {2, 11}
    D10 = {2, 12}
    D11 = {3, 8}
    D12 = {3, 9}
    D13 = {1, 16}
    D14 = {2, 13}
    D15 = {2, 14}
    D16 = {2, 16}

    local doorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D03, NAN, NAN, D05, NAN},
        {NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D08, NAN, NAN, D10, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
    self:addToLayer(self.upLayers, doorMap)
	
	self:createAutodoor(D14, 26, 5, -1)
	self:createAutodoor(D14, 27, 5, 1)
	self:createAutodoor(D14, 3, 16, -1)
	self:createAutodoor(D14, 4, 16, 1)
	self:createAutodoor(D13, 24, 17, -1)
	self:createAutodoor(D13, 24, 18, 1)
	
	self:createGlass(G13, G08, 1, 6)
	self:createGlass(G13, G08, 1, 7)
	self:createGlass(G13, G08, 1, 8)
	self:createGlass(G13, G08, 1, 9)
	self:createGlass(G13, G08, 1, 10)
	self:createGlass(G13, G08, 1, 11)
	self:createGlass(G13, G08, 1, 12)
	self:createGlass(G13, G08, 1, 13)
	self:createGlass(G13, G08, 1, 14)
	
	self:createGlass(G13, G08, 28, 6)
	self:createGlass(G13, G08, 28, 7)
	self:createGlass(G13, G08, 28, 8)
	self:createGlass(G13, G08, 28, 9)
	self:createGlass(G13, G08, 28, 10)
	self:createGlass(G13, G08, 28, 11)
	self:createGlass(G13, G08, 28, 12)
	self:createGlass(G13, G08, 28, 13)
	self:createGlass(G13, G08, 28, 14)
	
	self:createGlass(G12, G06, 7, 16)
	self:createGlass(G12, G06, 8, 16)
	self:createGlass(G12, G06, 9, 16)
	self:createGlass(G12, G06, 10, 16)
	self:createGlass(G12, G06, 11, 16)
	self:createGlass(G12, G06, 12, 16)
	
	self:createGlass(G12, G06, 18, 16)
	self:createGlass(G12, G06, 19, 16)
	self:createGlass(G12, G06, 20, 16)
	self:createGlass(G12, G06, 21, 16)
	self:createGlass(G12, G06, 22, 16)
	self:createGlass(G12, G06, 23, 16)
	
	self:createGlass(G12, G06, 7, 20)
	self:createGlass(G12, G06, 8, 20)
	self:createGlass(G12, G06, 9, 20)
	self:createGlass(G12, G06, 10, 20)
	self:createGlass(G12, G06, 11, 20)
	self:createGlass(G12, G06, 12, 20)
	
	self:createGlass(G12, G06, 18, 20)
	self:createGlass(G12, G06, 19, 20)
	self:createGlass(G12, G06, 20, 20)
	self:createGlass(G12, G06, 21, 20)
	self:createGlass(G12, G06, 22, 20)
	self:createGlass(G12, G06, 23, 20)
end

return level