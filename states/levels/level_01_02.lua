local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

local options = require "config.options"

options.load()

local level = GameManager:new("level")

function level:load()
	self:setNextState("scene_02_01")
	self:setMusicContinue(false)
end

function level:script()
	self:setBlockSkipping(true)
	self:setLevelComplete(true)
	
	self:createLayout()
	
	self:closeDoor(11)
	self:closeDoor(12)
	
	self:createPlayer(12.5, 10.5)
	self:setLastWeaponToPlayer()
	self:setMouse(9, 10)
	
	self:createEnemy(1, 2.5, 9.5, {
		{"walk", 2.5, 9.5},
		{"turn", 180},
		{"stay", -1},
	})
	
	self:createEnemy(1, 3, 3, {
		{"walk", 3, 6},
		{"walk", 6, 6},
		{"walk", 6, 3},
		{"walk", 3, 3},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 9, 6, {
		{"walk", 14, 6},
		{"walk", 14, 3},
		{"walk", 9, 3},
		{"walk", 9, 6},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 6, 13, {
		{"walk", 6, 19},
		{"walk", 14, 19},
		{"walk", 3, 19},
		{"walk", 3, 13},
		{"walk", 6, 13},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 9.5, 15.5, {
		{"walk", 9.5, 16.5},
		{"stay", 1},
		{"turn", 270},
		{"stay", 1},
		{"walk", 9.5, 12.5},
		{"stay", 1},
		{"turn", 90},
		{"stay", 1},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 13.5, 16.5, {
		{"walk", 13.5, 12.5},
		{"stay", 1},
		{"turn", 90},
		{"stay", 1},
		{"walk", 13.5, 16.5},
		{"stay", 1},
		{"turn", 270},
		{"stay", 1},
	}):setNewWeapon("pistol")
	
	self.addEnemies = {}
	
	table.insert(self.addEnemies, self:createEnemy(1, -7.5, 8.5, {
		{"walk", 3, 6},
		{"walk", 6, 6},
		{"walk", 6, 3},
		{"walk", 3, 3},
	}):setFrozen(true))
	
	table.insert(self.addEnemies, self:createEnemy(1, -7.5, 10.5, {
		{"walk", 6, 19},
		{"walk", 14, 19},
		{"walk", 3, 19},
		{"walk", 3, 13},
		{"walk", 6, 13},
	}):setFrozen(true))
	
	table.insert(self.addEnemies, self:createEnemy(1, -6, 9.5, {
		{"walk", 14, 6},
		{"walk", 14, 3},
		{"walk", 9, 3},
		{"walk", 9, 6},
	}):setFrozen(true))
	
	self:setExitArrow(-1, 9.5)
	self:setExitCollider(-2.5, 7, 2, 1)
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	self:defaultUpdate(dt)
	
	if self.player and self.player:isAlive() then
		local addAlive = 0
		for _, enemy in ipairs(self.addEnemies) do
			if enemy:isAlive() and enemy.frozen == true then
				addAlive = addAlive + 1
			end
		end
		
		if #self.enemies == #self.addEnemies and #self.addEnemies == addAlive and not self:hasBullets("Enemy") then
			if self:getProgress() == 1 then
				self:goProgress()
				
				if options.game.skipSeen == 2 then
					self:setGlobalTimer(function(wait) self:loadShortScene1(wait) end)
				else
					self:setGlobalTimer(function(wait) self:loadScene1(wait) end)
				end
			elseif self:getProgress() == 4 then
				self:goProgress()
				
				if options.game.skipSeen ~= 0 then
					self:setGlobalTimer(function(wait) self:loadShortScene1(wait) end)
				else
					self:setGlobalTimer(function(wait) self:loadScene1(wait) end)
				end
			end
		end
	end
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function level:keypressed(key)
	if not self.leaving 
			and key == options.controls.skip 
			and (self:getProgress() == 3 
			or self:getProgress() == 6 and options.game.skipSeen == 0) then
			
		self:goProgress()
		self:goProgress()
		
		self:setGlobalTimer(function(wait) self:skipScene1(wait) end)
    end

	self:defaultKeypressed(key)
end

function level:leave()
	self:setProgress(math.min(self:getProgress(), 4))

	self:defaultLeave()
end

function level:loadScene1(wait)
	wait(1)
	
	self:goProgress()
			
	self:setState("scene")
	self:attachLines(0.5)
	self.player:stopMoving()
	
	self:lockCamera(self.player.x, self.player.y, 0.5, true, wait)
	
	self:setCameraFollowPlayer(true)

	wait(1)
	
	self:setCameraFollowPlayer(false)
	
	self:lockCamera(-2, 9, 2)
	
	wait(2.5)
	
	for _, enemy in ipairs(self.addEnemies) do
		enemy:setFrozen(false)
	end
	
	self.addEnemies[1]:manualMove(-3.5, 8.5, 20, 0.03)
	self.addEnemies[2]:manualMove(-3.5, 10.5, 20, 0.03)
	self.addEnemies[3]:manualMove(-2, 9.5, 20, 0.03)
	
	wait(3.75)
	
	self:createText("level_01_02_01", wait)
	
	wait(0.5)
	
	self.addEnemies[1]:setNewWeapon("rifle")
	self:playSound("weapons/pick")
	
	wait(0.3)
	
	self.addEnemies[2]:setNewWeapon("rifle")
	self:playSound("weapons/pick")
	
	wait(0.3)
	
	self.addEnemies[3]:setNewWeapon("rifle")
	self:playSound("weapons/pick")
		
	wait(2)
	
	self:createText("level_01_02_02", wait)
	
	wait(0.5)
	
	self:lockCamera(self.player.x, self.player.y, 1, true)
	
	wait(1.5)
	
	self:goProgress()
	
	self:setState("level")
	self:detachLines(0.5)
	self:openDoor(11)
	self:openDoor(12)
end

function level:loadShortScene1(wait)
	wait(1)
	
	self:goProgress()
	
	for _, enemy in ipairs(self.addEnemies) do
		if enemy:isAlive() then
			enemy:setNewWeapon("rifle")
			enemy:setFrozen(false)
		end
	end
	
	self:openDoor(11)
	self:openDoor(12)
	
	self:goProgress()
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	self:clearText()
	self:cancelGlobalTimer()
	
	self:setState("level")
	self:detachLines(0)
	
	for _, enemy in ipairs(self.addEnemies) do
		if enemy:isAlive() then
			enemy.manualTarget = nil
			enemy:setNewWeapon("rifle")
			enemy:setFrozen(false)
		end
	end
	
	self.addEnemies[1]:setPosition(-8.5, 8.5)
	self.addEnemies[2]:setPosition(-8.5, 10.5)
	self.addEnemies[3]:setPosition(-7, 9.5)
	
	self:openDoor(11)
	self:openDoor(12)
	
	self:lockCamera(self.player.x, self.player.y, 0, true)
	
	self:skipSceneEnd(wait)
end

function level:createLayout()
	self:setMusic("levels/level_01_01_01")
    self:setTileSet("assets/gfx/imgs/levels/level_01_01_tileset.png")

    NAN = {0, 0}

    F01 = {7, 7}
    F02 = {7, 8}
    F03 = {7, 9}
    F04 = {8, 8}
    F05 = {8, 9}
    F06 = {7, 10}
    F07 = {8, 7}

    local floorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F06, F06, F06, F06, F06, F06, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F06, F06, F06, F06, F06, F06, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F06, F06, F06, F06, F06, F06, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F06, F06, F06, F06, F06, F06, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F05, F05, F01, F01, F01, F01, F01, F01, F01, F01, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F03, F03, F02, F02, F01, F01, F01, F01, F01, F01, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F04, F04, F04, F04, F01, F01, F01, F01, F01, F01, F07, F07, F07, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F04, F04, F04, F04, F01, F01, F01, F01, F01, F01, F07, F07, F07, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    W01 = {3, 1}
    W02 = {1, 4}
    W03 = {1, 5}
    W04 = {4, 1}
    W05 = {3, 3}
    W06 = {7, 4}
    W07 = {5, 2}
    W08 = {4, 7}
    W09 = {5, 3}
    W10 = {3, 2}
    W11 = {5, 1}
    W12 = {7, 5}
    W13 = {2, 4}
    W14 = {3, 4}
    W15 = {4, 2}
    W16 = {4, 3}
    W17 = {6, 4}
    W18 = {5, 4}
    W19 = {4, 6}
    W20 = {4, 5}

    local wallMap = {
        {W01, W02, W02, NAN, NAN, W02, W02, W02, NAN, NAN, W02, W02, NAN, NAN, W02, W02, W02, NAN, NAN, W02, W03},
        {W04, W05, W06, NAN, NAN, W06, W07, W05, NAN, NAN, W07, W05, NAN, NAN, W06, W06, W06, NAN, NAN, W07, W08},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W09, W02, W02, W02, W02, W10, W08, NAN, NAN, W04, W09, W02, W02, W02, W02, W02, W03, NAN, W04, W08},
        {W04, W05, W06, W06, W06, W06, W07, W08, NAN, NAN, W04, W05, W06, W06, W06, W06, W07, W08, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W09, W02, W03, W04, W09, W02, W02, W02, W02, W10, W08, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W05, W07, W08, W04, W05, W06, W06, W06, W06, W07, W08, NAN, NAN, NAN},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, W04, W08, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, W11, W12, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W09, W02, NAN, NAN, W02, W10, W09, NAN, NAN, W10, W09, W02, W02, W02, W02, W10, W09, W02, W10, W08},
        {W11, W06, W06, NAN, NAN, W06, W06, W06, NAN, NAN, W06, W06, W06, W06, W06, W06, W06, W06, W06, W06, W12},
    }

    G01 = {4, 8}
    G02 = {4, 9}
    G03 = {6, 8}
    G04 = {6, 9}
    G05 = {4, 10}
    G06 = {5, 10}
    G07 = {4, 12}
    G08 = {5, 12}
    G09 = {5, 8}
    G10 = {5, 9}
    G11 = {4, 11}
    G12 = {5, 11}

    local glassMap = {
        {NAN, NAN, G05, NAN, NAN, G07, NAN, NAN, NAN, NAN, NAN, G05, NAN, NAN, G07, NAN, G05, NAN, NAN, G07, NAN},
        {NAN, NAN, G06, NAN, NAN, G08, NAN, NAN, NAN, NAN, NAN, G06, NAN, NAN, G08, NAN, G06, NAN, NAN, G08, NAN},
        {G01, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, G02},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G03, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, G04},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G01, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, G02},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G03, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, G04},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, G05, NAN, NAN, G07, NAN, G05, NAN, NAN, G07, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, G06, NAN, NAN, G08, NAN, G06, NAN, NAN, G08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    D01 = {1, 8}
    D02 = {1, 9}
    D03 = {3, 8}
    D04 = {3, 9}
    D05 = {1, 10}
    D06 = {2, 10}
    D07 = {1, 12}
    D08 = {2, 12}
    D11 = {1, 11}
    D12 = {2, 11}
    D13 = {2, 8}
    D14 = {2, 9}

    local doorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, D05, NAN, NAN, D07, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, D06, NAN, NAN, D08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D03, D04, NAN, NAN, D03, D04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D03, D04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D03, D04, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D03, D04, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }
	
	local wallHitboxes = {
		[self:tk(W01)] = function(x, y) return { { x = x + 13, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W02)] = function(x, y) return { { x = x, y = y + 13, w = 16, h = 3 } } end,
		[self:tk(W03)] = function(x, y) return { { x = x, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W04)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 16 } } end,
		[self:tk(W05)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x, y = y, w = 16, h = 3 } } end,
		[self:tk(W06)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 } } end,
		[self:tk(W07)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 }, { x = x + 13, y = y, w = 3, h = 16 } } end,
		[self:tk(W08)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 } } end,
		[self:tk(W09)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x, y = y + 13, w = 16, h = 3 } } end,
		[self:tk(W10)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 16 }, { x = x, y = y + 13, w = 16, h = 3 } } end,
		[self:tk(W11)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 3 } } end,
		[self:tk(W12)] = function(x, y) return { { x = x, y = y, w = 3, h = 3 } } end,
		[self:tk(W13)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x + 13, y = y, w = 3, h = 16 }, { x = x, y = y, w = 16, h = 3 } } end,
		[self:tk(W14)] = function(x, y) return { { x = x, y = y, w = 3, h = 3 }, { x = x + 13, y = y, w = 3, h = 3 } } end,
		[self:tk(W15)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 }, { x = x, y = y + 13, w = 16, h = 3 }, { x = x, y = y, w = 3, h = 16 } } end,
		[self:tk(W16)] = function(x, y) return { { x = x, y = y, w = 3, h = 3 }, { x = x, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W17)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x + 13, y = y, w = 3, h = 16 }, { x = x, y = y + 13, w = 16, h = 3 } } end,
		[self:tk(W18)] = function(x, y) return { { x = x, y = y + 13, w = 3, h = 3 }, { x = x + 13, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W19)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 }, { x = x, y = y + 13, w = 16, h = 3 }, { x = x + 13, y = y, w = 3, h = 16 } } end,
		[self:tk(W20)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 3 }, { x = x + 13, y = y + 13, w = 3, h = 3 } } end,
	}

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap, wallHitboxes, "Wall")
    self:addToLayer(self.upLayers, glassMap)
    self:addToLayer(self.upLayers, doorMap)
	
	self:createGlass(G11, G12, 1, 3)
	self:createGlass(G11, G12, 1, 4)
	self:createGlass(G11, G12, 1, 12)
	self:createGlass(G11, G12, 1, 13)
	self:createGlass(G11, G12, 1, 17)
	self:createGlass(G11, G12, 1, 18)
	self:createGlass(G11, G12, 15, 3)
	self:createGlass(G11, G12, 15, 4)
	self:createGlass(G11, G12, 15, 8)
	self:createGlass(G11, G12, 15, 9)
	self:createGlass(G09, G10, 4, 1)
	self:createGlass(G09, G10, 5, 1)
	self:createGlass(G09, G10, 11, 1)
	self:createGlass(G09, G10, 12, 1)
	self:createGlass(G09, G10, 4, 20)
	self:createGlass(G09, G10, 5, 20)
	self:createGlass(G09, G10, 11, 20)
	self:createGlass(G09, G10, 12, 20)
	
	self:createDoor(D13, 4, 11, -1)
	self:createDoor(D13, 5, 11, 1)
	self:createDoor(D13, 4, 7, -1)
	self:createDoor(D13, 5, 7, 1)
	self:createDoor(D13, 9, 7, -1)
	self:createDoor(D13, 10, 7, 1)
	self:createDoor(D13, 9, 17, -1)
	self:createDoor(D13, 10, 17, 1)
	self:createDoor(D13, 13, 17, -1)
	self:createDoor(D13, 14, 17, 1)
	self:createDoor(D11, 1, 8, -1)
	self:createDoor(D11, 1, 9, 1)
	
	self:setInvisibleWalls(-3, -3, 21, 26)
end

return level