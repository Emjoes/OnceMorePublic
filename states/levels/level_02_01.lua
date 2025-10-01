local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("level_02_02")
	self:setStart("level_02")
	self:setMusicContinue(true)
	self:setIdentity("level_02_01")
end

function level:script()
	self:setBlockSkipping(true)
	self:setDayTime(false)

	self:createLayout()
	
	player = self:createPlayer(10.5, -0.5)
	player.rotation = math.pi / 2
	
	self:closeDoor(1)
	self:closeDoor(2)
	
	local enemy = self:createEnemy(1, 8, 2.5, {
		{"walk", 8, 2.5},
		{"turn", 90},
		{"stay", -1},
	})
	enemy.rotation = math.pi / 2
	
	self:createEnemy(1, 6, 10.5, {
		{"walk", 6, 10.5},
		{"turn", 0},
		{"stay", 1},
		{"turn", 180},
		{"stay", 0.25},
		{"walk", 15, 10.5},
		{"turn", 180},
		{"stay", 1},
		{"turn", 0},
		{"stay", 0.25},
	})
	
	self:createEnemy(1, 4, 20, {
		{"walk", 8, 20},
		{"walk", 8, 13},
		{"walk", 4, 13},
		{"walk", 4, 20},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 15.5, 15.75, {
		{"walk", 15.5, 15.75},
		{"turn", 160},
		{"stay", -1, "unarmed"},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 15.5, 17.25, {
		{"walk", 15.5, 17.25},
		{"turn", 200},
		{"stay", -1, "unarmed"},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 3, 23, {
		{"walk", 3, 30},
		{"walk", 18, 30},
		{"walk", 18, 23},
		{"walk", 3, 23},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 18, 30, {
		{"walk", 18, 23},
		{"walk", 3, 23},
		{"walk", 3, 30},
		{"walk", 18, 30},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 6, 36.5, {
		{"walk", 6, 36.5},
		{"turn", 225},
		{"stay", -1},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 15, 36.5, {
		{"walk", 15, 36.5},
		{"turn", 315},
		{"stay", -1},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 8.5, 42.5, {
		{"walk", 8.5, 42.5},
		{"turn", 90},
		{"stay", -1},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 12.5, 42.5, {
		{"walk", 12.5, 42.5},
		{"turn", 90},
		{"stay", -1},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 10.5, 46.5, {
		{"walk", 6, 41.5},
		{"walk", 10.5, 36.5},
		{"walk", 10.5, 16.5},
		{"walk", 6, 11.5},
		{"walk", 10.5, 6.5},
		{"turn", 270},
		{"stay", 0.25},
		{"stay", 3, "unarmed"},
		{"turn", 90},
		{"stay", 0.25},
		{"walk", 15, 11.5},
		{"walk", 10.5, 16.5},
		{"walk", 10.5, 36.5},
		{"walk", 15, 41.5},
		{"walk", 10.5, 46.5},
		{"turn", 90},
		{"stay", 0.25},
		{"stay", 3, "unarmed"},
		{"turn", 270},
		{"stay", 0.25},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 5, 47, {
		{"walk", 5, 47},
		{"turn", 90},
		{"stay", -1, "unarmed"},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 6, 48, {
		{"walk", 6, 48},
		{"turn", 0},
		{"stay", -1, "unarmed"},
	}):setNewWeapon("pistol")
	
	self.addEnemies = {}
	
	table.insert(self.addEnemies, self:createEnemy(2, 18.5, 48, {
		{"walk", 18.5, 48},
		{"turn", 0},
		{"stay", -1},
	}):setFrozen(true))
	
	self:addBlackFog(16, 46, 3, 3)
	self:addBlackFog(16, 43, 3, 3)
	
	self:onOpenDoor(2, function()
		if self.blackFogs[2] and self.blackFogs[2].alpha == 1 then
			self:setBlackFogVisible(2, false, 0.25)
		end
	end)
	
	self:excludeFrozenEnemies(true)

	self:setExitArrow(17.5, 48)
	self:setExitCollider(16.5, 41.5, 3, 1.5)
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
		
		if #self.enemies == #self.addEnemies and #self.addEnemies == addAlive and not self:hasBullets("Enemy")
				and self.addEnemies[1] and self.addEnemies[1]:isAlive() then
			
			local checkDistance = self.addEnemies[1].x - self.player.x <= 72 
				and self.player.x - self.addEnemies[1].x <= 24
				and self.addEnemies[1].y - self.player.y <= 176 
				and self.player.y - self.addEnemies[1].y <= 24
			
			if self:getProgress() == 1 then
				if options.game.skipSeen == 2 then
					self:goProgress()
					self:setGlobalTimer(function(wait) self:loadShortScene1(wait) end)
				elseif checkDistance then
					self:goProgress()
					self:setGlobalTimer(function(wait) self:loadScene1(wait) end)
				end
			elseif self:getProgress() == 4 then
				if options.game.skipSeen ~= 0 then
					self:goProgress()
					self:setGlobalTimer(function(wait) self:loadShortScene1(wait) end)
				elseif checkDistance then
					self:goProgress()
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

function level:keypressed(key, scancode)
	if key == options.controls.skip 
			and (self:getProgress() == 3 
			or self:getProgress() == 6 and options.game.skipSeen == 0) then
			
		self:goProgress()
		self:goProgress()
		
		self:setGlobalTimer(function(wait) self:skipScene1(wait) end)
    end
	
	self:defaultKeypressed(key, scancode)
end

function level:mousereleased(x, y, button)
	self:defaultMousereleased(x, y, button)
end

function level:keyreleased(key)
	self:defaultKeyreleased(key)
end

function level:leave()
	self:setProgress(math.min(self:getProgress(), 4))
	
	self:defaultLeave()
end

function level:loadScene1(wait)
	local enemy = self.addEnemies[1]

	wait(0.25)
	
	self:goProgress()
	
	self:fadeCamera("in", 0.2, wait, true)
	wait(0.1)
	
	self:removeBullets()
	self:setState("scene")
	self:attachLines(0)
	
	self.player:stopMoving()
	self.player:setPosition(11.5, 48)
	self.player.rotation = math.pi
	
	if not self.player.weapon then
		self:getDroppedWeapon():pick(self.player, true)
	end
	
	enemy.rotation = math.pi
	
	self:lockCamera(15.25, 47.5)
	
	wait(0.1)
	
	self.player:setBodyType("unarmed")
	
	self:fadeCamera("out", 0.2, wait, true)
	
	self.player:manualMove(13, 48, 20, 0.125, wait)
	
	wait(1.25)
	
	self:setBlackFogVisible(1, false, 0.5, wait)
	
	wait(0.25)
	
	self:createText("level_02_01_01", wait)
	
	self:openDoor(1)
	
	wait(0.5)
	
	enemy.rotation = 0
	
	wait(0.75)
	
	enemy:setNewWeapon("pistol")
	self:playSound("weapons/pick")
	
	wait(0.25)
	
	self.player:setBodyType("weapon")
	self:playSound("weapons/pick")
	
	wait(1)
	
	self:createText("level_02_01_02", wait)
	
	wait(0.25)
	
	enemy.rotation = math.pi / 8
	
	wait(0.25)
	
	self:playSound("weapons/pistol")
	
	wait(0.25)
	
	self:closeDoor(1)
	
	wait(0.25)
	
	self:setBlackFogVisible(1, true, 0.5, wait)
	
	wait(0.5)
	
	self:createText("level_02_01_03", wait)
	
	wait(0.25)
	
	self:lockCamera(self.player.x, self.player.y, 0.5, true, wait)
	
	wait(0.25)
	
	self:createText("level_02_01_04", wait)
	
	wait(0.5)
	
	self:goProgress()
	
	self.exitPositions = {}
	self:setExitArrow(17.5, 45)
	
	self:unforceDoor(2)
	
	enemy:remove()
	self.enemies = {}
	
	self.player.isAiming = false
	self:setState("level")
	self:detachLines(0.5)
	
	self:loadSceneEnd(wait)
end

function level:loadShortScene1(wait)
	self:goProgress()
	
	self.exitPositions = {}
	self:setExitArrow(17.5, 45)
	
	self.addEnemies[1]:remove()
	self.enemies = {}
	self:unforceDoor(2)
	
	self:loadShortSceneEnd(wait, true)
	
	self:goProgress()
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	self:setState("level")
	self:detachLines(0)
	
	self.player:setPosition(13, 48)
	
	self.exitPositions = {}
	self:setExitArrow(17.5, 45)
	
	self.addEnemies[1]:remove()
	self.enemies = {}
	
	self:closeDoor(1, true)
	self:unforceDoor(2)
	
	self:setBlackFogVisible(1, true, 0)
	
	self:lockCamera(self.player.x, self.player.y, 0, true)
	
	self:skipSceneEnd(wait)
end

function level:createLayout()
	self:setMusic("levels/level_02_01_01")
    self:setTileSet("assets/gfx/imgs/levels/level_02_01_tileset.png")

    NAN = {0, 0}

    F01 = {7, 7}
    F02 = {7, 8}
    F12 = {8, 10}
    F13 = {7, 10}
    F14 = {7, 11}
    F15 = {8, 11}
    F16 = {9, 10}
    F17 = {9, 11}
    F18 = {8, 9}
    F19 = {9, 9}
    F20 = {7, 9}
    F25 = {14, 10}
    F31 = {10, 9}
    F32 = {10, 10}
    F33 = {10, 11}
    F35 = {11, 10}
    F36 = {11, 11}
    F37 = {12, 9}
    F38 = {12, 10}
    F39 = {12, 11}
    F40 = {13, 9}
    F41 = {13, 10}
    F42 = {13, 11}
    F43 = {14, 9}
    F44 = {14, 11}
    F45 = {15, 9}
    F46 = {15, 10}
    F47 = {15, 11}
    F48 = {11, 9}

    local floorMap = {
        {F20, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F13, F14},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F02, F02, F02, F02, F02, F02, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F02, F02, F02, F02, F02, F02, F12, F12, F15},
        {F18, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F12, F02, F02, F02, F02, F02, F02, F12, F12, F15},
        {F19, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F16, F17},
    }

    R01 = {4, 9}
    R02 = {3, 9}
    R03 = {3, 10}
    R04 = {4, 10}
    R05 = {5, 10}
    R06 = {5, 9}
    R07 = {5, 8}
    R08 = {3, 8}
    R09 = {4, 8}
    R10 = {4, 11}
    R11 = {5, 11}
    R12 = {4, 12}
    R13 = {5, 12}

    local roofMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, NAN},
        {NAN, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, NAN},
        {NAN, R01, R01, R10, R06, R06, R06, R06, R12, R01, R01, R01, R01, R01, R10, R06, R06, R12, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R10, R06, R06, R12, R01, R01, R01, R01, R01, R10, R06, R06, R06, R06, R12, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R11, R02, R02, R13, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R11, R02, R02, R13, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R06, R06, R05, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R02, R02, R03, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R10, R06, R06, R12, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R10, R06, R06, R12, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R04, NAN, NAN, R09, R01, R01, R01, R01, R01, R04, NAN, NAN, NAN, NAN, R09, R01, R01, NAN},
        {NAN, R01, R01, R11, R02, R02, R02, R02, R13, R01, R01, R01, R01, R01, R11, R02, R02, R13, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R11, R02, R02, R13, R01, R01, R01, R01, R01, NAN, NAN, NAN, NAN, NAN, NAN, R01, R01, NAN},
        {NAN, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, NAN, NAN, NAN, NAN, NAN, NAN, R01, R01, NAN},
        {NAN, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, R01, NAN, NAN, NAN, NAN, NAN, NAN, R01, R01, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    W01 = {3, 1}
    W02 = {1, 4}
    W03 = {1, 5}
    W04 = {3, 2}
    W05 = {2, 4}
    W06 = {5, 3}
    W07 = {3, 3}
    W08 = {3, 4}
    W09 = {5, 2}
    W10 = {4, 1}
    W11 = {4, 2}
    W12 = {4, 3}
    W13 = {4, 5}
    W14 = {4, 6}
    W15 = {4, 7}
    W16 = {5, 1}
    W17 = {5, 4}
    W18 = {7, 5}
    W19 = {6, 4}
    W20 = {7, 4}
    W21 = {8, 4}
    W22 = {9, 4}
    W23 = {10, 4}
    W24 = {11, 1}
    W25 = {11, 2}
    W26 = {11, 3}
    W27 = {11, 5}
    W28 = {11, 6}
    W29 = {11, 7}
    W30 = {12, 4}
    W31 = {13, 4}
    W32 = {14, 4}
    W33 = {10, 1}
    W34 = {8, 5}
    W35 = {10, 2}
    W36 = {12, 3}
    W37 = {10, 3}
    W38 = {12, 2}
    W39 = {12, 1}
    W40 = {14, 5}
    W41 = {7, 1}
    W42 = {6, 1}
    W43 = {8, 1}
    W44 = {9, 1}
    W45 = {4, 4}

    local wallMap = {
        {W33, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W34},
        {W24, W37, W32, W32, W32, W32, W32, W32, W32, W32, W38, W37, W32, W32, W32, W32, W32, W32, W32, W32, W38, W37, W32, W32, W32, W32, W32, W32, W32, W32, W38, W37, W32, W32, W32, W32, W32, W32, W32, W32, W38, W37, W32, W32, W32, W32, W32, W32, W32, W32, W38, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, W01, W02, NAN, W02, W02, NAN, W02, W03, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, W10, W07, NAN, W09, W07, NAN, W09, W15, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, W10, W15, NAN, W10, W15, NAN, W10, W15, W24, W29},
        {W24, W36, W21, W21, W21, W21, W21, W21, W21, W21, W35, W36, W21, W21, W21, W21, W21, W21, W21, W21, W35, W36, W21, W21, W21, W21, W21, W21, W21, W21, W35, W36, W21, W21, W21, W21, W21, W21, W21, W21, W35, W36, W42, W06, W02, W04, W06, W02, W04, W43, W35, W29},
        {W39, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W32, W41, W20, W20, W20, W20, W20, W20, W44, W32, W40},
    }

    G01 = {1, 7}
    G02 = {1, 8}
    G03 = {2, 7}
    G04 = {2, 8}
    G05 = {1, 9}
    G06 = {1, 10}
    G07 = {2, 9}
    G08 = {2, 10}

    local glassMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, G02, G01, NAN, G02, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, G04, G03, NAN, G04, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    D01 = {2, 11}
    D02 = {2, 12}
    D03 = {1, 14}
    D04 = {2, 14}
    D05 = {1, 11}
    D06 = {1, 12}
    D07 = {3, 11}
    D08 = {3, 12}
    D09 = {1, 13}
    D10 = {2, 13}
    D11 = {1, 15}
    D12 = {2, 15}

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, roofMap)
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
	
	self:createAutodoor(D03, 16, 47, 1)
	self:createAutodoor(D03, 16, 44, 1)
	
	self:setInvisibleWalls(-3, -3, 25, 57)
end

return level