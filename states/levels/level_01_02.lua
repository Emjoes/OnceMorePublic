local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("scene_01_01")
	self:setMusicContinue(false)
	self:setIdentity("level_01_02")
	self.wasTutorial = nil
end

function level:script()
	self:setBlockSkipping(true)
	self:setLevelComplete(true)
	
	self:createLayout()
	
	self:closeDoor(11)
	self:closeDoor(12)
	
	self:createPlayer(12.5, 10.5)
	
	self:createEnemy(1, 2.5, 9.5, {
		{"walk", 2.5, 9.5},
		{"turn", 180},
		{"stay", -1},
	}):setNewWeapon("pistol"):setRadius(125).timeExclude = true
	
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
		{"turn", 90},
		{"stay", 1},
		{"turn", 270},
		{"stay", 0.5},
		{"walk", 9.5, 12.5},
		{"turn", 270},
		{"stay", 1},
		{"turn", 90},
		{"stay", 0.5},
	})
	
	self:createEnemy(1, 13.5, 16.5, {
		{"walk", 13.5, 12.5},
		{"turn", 270},
		{"stay", 1},
		{"turn", 90},
		{"stay", 0.5},
		{"walk", 13.5, 16.5},
		{"turn", 90},
		{"stay", 1},
		{"turn", 270},
		{"stay", 0.5},
	})
	
	self.addEnemies = {}
	
	table.insert(self.addEnemies, self:createEnemy(1, -8.5, 8.5, {
		{"walk", 3, 6},
		{"walk", 6, 6},
		{"walk", 6, 3},
		{"walk", 3, 3},
	}):setFrozen(true):setHide(true):setVisionAngle(25))
	
	table.insert(self.addEnemies, self:createEnemy(1, -8.5, 10.5, {
		{"walk", 6, 19},
		{"walk", 14, 19},
		{"walk", 3, 19},
		{"walk", 3, 13},
		{"walk", 6, 13},
	}):setFrozen(true):setHide(true):setVisionAngle(25))
	
	table.insert(self.addEnemies, self:createEnemy(1, -7, 9.5, {
		{"walk", 14, 6},
		{"walk", 14, 3},
		{"walk", 9, 3},
		{"walk", 9, 6},
	}):setFrozen(true):setHide(true):setVisionAngle(25))
	
	self:setExitArrow(-1, 9.5)
	self:setExitCollider(-2.5, 7, 2, 1)
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	self.timeDelay = 1
	self.cantMovePlayer = false
	self.cantDropWeapon = false
	self.cantShootPlayer = false
	
	if sm:get("level") == 1 and not self.wasTutorial then
		if not self.player or self.player:isKilled() then
			if self:getHint() then
				self:setHint()
			end
		else
			if not self:getHint() and self:getHintProgress() == 1 then
				self.player.isAiming = false
			end
			
			if self:getHintProgress() <= 2 then
				self.cantShootPlayer = true
			end
			
			if self:getHintProgress() <= 3 then
				self.timeDelay = 0
				self.cantDropWeapon = true
				self.cantMovePlayer = true
			end
		end
	end
	
	self:defaultUpdate(dt)
	
	if sm:get("level") == 1 and not self.wasTutorial then
		if not self.player or self.player:isKilled() then
			if self:getHint() then
				self:setHint()
			end
		else
			if not self:getHint() and self:getHintProgress() == 1 then
				self:setHint("hint_aim")
				self:goHintProgress()
			end
			
			if self:getHint() == "hint_slow" and self:getHintProgress() == 4 and self.slow.maxTime - self.slow.timeLeft >= 0.5 then
				self:setHint()
				self:goHintProgress()
			end
		end
	end
	
	if self.state == "scene" then
		self.player:checkWeapon(dt, "level", self.params.world, self.params.camera)
	end
	
	if self.player and self.player:isAlive() and self.addEnemies then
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
	
	if self.addEnemies then
		for _, enemy in ipairs(self.addEnemies) do
			if enemy:isAlive() and not enemy.frozen and enemy.visionAngle <= math.rad(25)
					and (self:toCoords(enemy.y) >= 0 or enemy.wasTriggered) then
					
				enemy:setVisionAngle(settings.ENEMY_VISION_ANGLE)
			end
		end
	end
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	if sm:get("level") == 1 and not self.wasTutorial then
		if self:getHint() == "hint_aim" and self:getHintProgress() == 2 and button == 2 then
			self:setHint("hint_shoot")
			self:goHintProgress()
		end
		
		if self:getHint() == "hint_shoot" and self:getHintProgress() == 3 and button == 1 then
			self:setHint("hint_slow")
			self:goHintProgress()
		end
	end

	self:defaultMousepressed(x, y, button)
end

function level:mousereleased(x, y, button)
	self:defaultMousereleased(x, y, button)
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

function level:keyreleased(key)
	self:defaultKeyreleased(key)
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
		enemy:setFrozen(false):setHide(false)
	end
	
	self.addEnemies[1]:manualMove(-4.5, 8.5, 20, 0.03)
	self.addEnemies[2]:manualMove(-4.5, 10.5, 20, 0.03)
	self.addEnemies[3]:manualMove(-3, 9.5, 20, 0.03)
	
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
	
	self:setMouseToPlayer()
	self:setState("level")
	self:detachLines(0.5)
	self:openDoor(11)
	self:openDoor(12)
	
	self:loadSceneEnd(wait)
end

function level:loadShortScene1(wait)
	wait(1)
	
	self:goProgress()
	
	self:setHint()
	self:goHintProgress()
	
	for _, enemy in ipairs(self.addEnemies) do
		if enemy:isAlive() then
			enemy:setNewWeapon("rifle")
			enemy:setFrozen(false):setHide(false)
		end
	end
	
	self:openDoor(11)
	self:openDoor(12)
	
	self:loadShortSceneEnd(wait)
	
	self:goProgress()
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	self:setState("level")
	self:detachLines(0)
	
	for _, enemy in ipairs(self.addEnemies) do
		if enemy:isAlive() then
			enemy.manualTarget = nil
			enemy:setNewWeapon("rifle")
			enemy:setFrozen(false):setHide(false)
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
	
    self:addToLayer(self.downLayers, floorMap, nil, {F02, F03})
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
    self:addToLayer(self.upLayers, doorMap)
	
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
	
	self:setInvisibleWalls(-3, -3, 21, 26)
	
	self:createObject("sink", 11.0625, 12.5, 180)
	self:createObject("toilet", 8.5, 12.25, 270)
end

return level