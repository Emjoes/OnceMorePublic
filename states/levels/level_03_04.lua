local level = GameManager:new("level")

function level:load()
	self:setNextState("level_03_02")
	self:setIdentity("level_03_04")
	self:setMusicContinue(true)
end

function level:script()
	self:setBlockSkipping(true)

	self:createLayout()
	
	player = self:createPlayer(4.5, 17.5)
	player.rotation = math.pi
	
	self.doorEnemies1 = {}
	self.doorEnemies2 = {}
	self.doorEnemies3 = {}
	
	table.insert(self.doorEnemies3, self:createEnemy(1, 6.25, 19.5, {
		{"walk", 6.25, 19.5},
		{"turn", 180},
		{"stay", -1},
	}):setNewWeapon("rifle"))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 3.5, 8, {
		{"walk", 3.5, 8},
		{"turn", 180},
		{"stay", 3},
		{"walk", 2.5, 8},
		{"turn", 0},
		{"stay", 3, "unarmed"},
	}):setNewWeapon("shotgun"):setRadius(175))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 3.5, 11, {
		{"walk", 3.5, 11},
		{"turn", 180},
		{"stay", 3},
		{"walk", 2.5, 11},
		{"turn", 0},
		{"stay", 3, "unarmed"},
	}):setNewWeapon("shotgun"):setRadius(175))
	
	table.insert(self.doorEnemies1, self:createEnemy(1, 3.5, 14, {
		{"walk", 3.5, 14},
		{"turn", 180},
		{"stay", 3},
		{"walk", 2.5, 14},
		{"turn", 0},
		{"stay", 3, "unarmed"},
	}):setNewWeapon("shotgun"):setRadius(175))
	
	table.insert(self.doorEnemies3, self:createEnemy(1, 15, 4.5, {
		{"walk", 15, 4.5},
		{"turn", 0},
		{"stay", 2},
		{"walk", 15, 17.5},
		{"turn", 180},
		{"stay", 2},
	}):setNewWeapon("rifle"))
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 26.5, 8, {
		{"walk", 26.5, 8},
		{"turn", 0},
		{"stay", 3},
		{"walk", 27.5, 8},
		{"turn", 180},
		{"stay", 3, "unarmed"},
	}):setNewWeapon("shotgun"):setRadius(175))
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 26.5, 11, {
		{"walk", 26.5, 11},
		{"turn", 0},
		{"stay", 3},
		{"walk", 27.5, 11},
		{"turn", 180},
		{"stay", 3, "unarmed"},
	}):setNewWeapon("shotgun"):setRadius(175))
	
	table.insert(self.doorEnemies2, self:createEnemy(1, 26.5, 14, {
		{"walk", 26.5, 14},
		{"turn", 0},
		{"stay", 3},
		{"walk", 27.5, 14},
		{"turn", 180},
		{"stay", 3, "unarmed"},
	}):setNewWeapon("shotgun"):setRadius(175))
	
	self.buttonEnemy = self:createEnemy(1, 26.5, 19, {
		{"walk", 26.5, 19},
		{"turn", 90},
		{"stay", -1, "unarmed"},
	}):setFrozen(true)
	self.buttonEnemy.rotation = math.pi / 2
	self.buttonEnemy.unscored = true
	self.buttonEnemy:setNeverShowMark(true)
	
	self:closeDoors(1, 6, true)
	
	self:addSniperLine("v", 4, 12, -25, 1, 4)
	self:addSniperLine("v", 7, 15, -25, 1, 4)
	self:addSniperLine("v", 15, 23, -25, 1, 4)
	self:addSniperLine("v", 18, 26, -25, 1, 4)

	self:setExitArrow(4.25, 19.5)
	self:setExitCollider(2, 17, 2, 2)
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	if self.doorEnemies1 and self.doorEnemies2 and self.doorEnemies3 and self.doors and #self.doors ~= 0 then
		local c1 = self:countAliveEnemies(self.doorEnemies1, true)
		local c2 = self:countAliveEnemies(self.doorEnemies2, true)
		
		if c1 == 0 and self.doors[1].forced and self.doors[2].forced then
			self:unforceDoor(1)
			self:unforceDoor(2)
		end
		
		if c2 == 0 and self.doors[3].forced and self.doors[4].forced then
			self:unforceDoor(3)
			self:unforceDoor(4)
		end
	end
	
	if #self.enemies == 1 and self.buttonEnemy.frozen and not self:hasBullets("Enemy")
			and self.player and self.player:isAlive()
			and self.buttonEnemy and self.buttonEnemy:isAlive() then
			
		local checkDistance = self:checkDistance(self.player, self.buttonEnemy, 160)
			and math.abs(self.player.y - self.buttonEnemy.y) <= 32
			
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

	self:defaultUpdate(dt)
	
	if self.state == "level" and self.buttonEnemy and self.buttonEnemy:isAlive() and self.buttonEnemy.cantKill then
		if self.player and self.player:isAlive()
				and (self.player.x - self.buttonEnemy.x) ^ 2 + (self.player.y - self.buttonEnemy.y) ^ 2 > self.buttonEnemy.visionRadius ^ 2 then
			
			self.buttonEnemy:setKilling(true):setChecking(true):setAlwaysTriggered(true)
		else
			local dx = self.player.x - self.buttonEnemy.x
			local dy = self.player.y - self.buttonEnemy.y
			self.buttonEnemy.rotation = math.atan2(dy, dx) + math.pi / 2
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
	wait(0.25)
	
	self:goProgress()
	
	if self:safeFastCameraFade(wait) then return end
	
	self:removeBullets()
	self:setState("scene")
	self:attachLines(0)
	
	self.player:stopMoving()
	self.player:setPosition(26.5, 10)
	self.player.rotation = math.pi / 2
	
	self.buttonEnemy:setFrozen(false)
	
	self:unforceDoor(5)
	self:unforceDoor(6)
	
	self:lockCamera(26, 18.5)
	
	if not self.player.weapon then
		self:getDroppedWeapon():pick(self.player, true)
	end
	if self.player.weapon.ammo == 0 then
		self.player.weapon.ammo = 1
	end
	
	wait(0.1)
	self:fadeCamera("out", 0.2, wait, true)
	
	self.player:manualMove(26.5, 16, 40, 0.075, wait)
	
	wait(0.5)
	
	self.buttonEnemy.rotation = math.pi * 3 / 2
	
	wait(0.5)
	
	if self.params.gamestates.level_03_03.partCleared then
		self:createText("level_03_04_01", wait)
	
		wait(0.5)
		
		self.buttonEnemy.rotation = math.pi / 2
		
		wait(0.5)
		
		self.buttonEnemy:setBodyType("bike")
		
		wait(1)
		
		self.buttonPanel.quad = self.objectset:getQuad(1, 2)
		self:playSound("entities/button_panel")
		
		wait(0.5)
		
		self.buttonEnemy:setBodyType("unarmed")
		
		wait(0.5)
		
		self.buttonEnemy.rotation = math.pi * 3 / 2
		
		wait(0.25)
		
		self:createText("level_03_04_02", wait)
		
		wait(0.5)
		
		self:lockCamera(self.player.x, self.player.y, 0.5, true)
		
		wait(1)
		
		self.buttonEnemy:setNewWeapon("pistol"):setFrozen(false):setKilling(false):setChecking(false).exclude = true
	else
		self.buttonEnemy:setNewWeapon("pistol")
		self:playSound("weapons/pick")
		
		wait(0.5)
		
		self.player:shoot(self.params.camera, self.params.world)
		
		wait(1)
		
		self.player:setBodyType("unarmed")
		
		wait(0.25)
		
		self.player:manualMove(26.5, 19, 40, 0.075, wait)
		
		wait(0.5)
		
		self.player:setBodyType("bike")
		
		wait(1)
		
		self.buttonPanel.quad = self.objectset:getQuad(1, 2)
		self:playSound("entities/button_panel")
		
		wait(0.5)
		
		self.player:setBodyType("unarmed")
		
		wait(1)
	end
	
	self:goProgress()
	
	self:setMouseToPlayer()
	self:setState("level")
	self:detachLines(0.5)
	
	self:loadSceneEnd(wait)
end

function level:loadShortScene1(wait)
	self:goProgress()
	
	self:unforceDoor(5)
	self:unforceDoor(6)
	
	self.buttonEnemy:setNewWeapon("pistol"):setFrozen(false).onKill = function()
		self.buttonPanel.quad = self.objectset:getQuad(1, 2)
	end

	self:loadShortSceneEnd(wait, true)
	
	self:goProgress()
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	self:setState("level")
	self:detachLines(0)
	
	if self.params.gamestates.level_03_03.partCleared then
		self:openDoor(5, true)
		self:openDoor(6, true)
		
		self.player:setPosition(26.5, 16)
	
		self.buttonEnemy:setNewWeapon("pistol"):setFrozen(false):setKilling(false):setChecking(false).exclude = true
	else
		self:closeDoor(5, true)
		self:closeDoor(6, true)
	
		self.player:setPosition(26.5, 19)
		
		if self.buttonEnemy:isAlive() then
			self.buttonEnemy:setNewWeapon("pistol"):setFrozen(false):kill(0)
		end
	end
	
	self:unforceDoor(5)
	self:unforceDoor(6)
	
	self.buttonPanel.quad = self.objectset:getQuad(1, 2)
	
	self:lockCamera(self.player.x, self.player.y, 0, true)
	
	self:skipSceneEnd(wait)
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
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, NAN},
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
        {W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, W09, W11, W16, W17},
        {W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17, W16, W17, W16, W17},
        {W16, W17, NAN, NAN, W16, W13, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W12, W17, W16, W13, W12, W17},
        {W16, W17, NAN, NAN, W18, W20, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W20, W19, W18, W20, W15, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {W16, W13, W10, NAN, NAN, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W12, W17},
        {W16, W14, W20, NAN, NAN, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W15, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {W16, W13, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, W10, NAN, NAN, W10, W12, W17},
        {W16, W14, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, NAN, NAN, W20, W15, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, W09, W10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W10, W10, W10, W12, W17},
        {W16, W17, NAN, NAN, W16, W14, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W15, W14, W20, W20, W15, W17},
        {W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
        {W16, W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W17},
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
        {NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, NAN, NAN, NAN, NAN, NAN},
        {G01, G02, NAN, NAN, NAN, G07, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G10, G11, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G10, G11, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G01, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G10, G11, NAN, NAN, NAN, G03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, G07, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, NAN, NAN, NAN, NAN, NAN},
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
        {NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, D03, NAN, NAN, D05, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {D01, D02, D08, NAN, NAN, D10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D03, NAN, NAN, D05, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D08, NAN, NAN, D10, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    self:addToLayer(self.downLayers, floorMap, nil, {F02, F03})
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
    self:addToLayer(self.upLayers, doorMap)
	
	self:createAutodoor(D14, 3, 5, -1)
	self:createAutodoor(D14, 4, 5, 1)
	self:createAutodoor(D14, 26, 5, -1)
	self:createAutodoor(D14, 27, 5, 1)
	self:createAutodoor(D14, 26, 16, -1)
	self:createAutodoor(D14, 27, 16, 1)
	self:createAutodoor(D13, 13, 3, -1)
	self:createAutodoor(D13, 13, 4, 1)
	self:createAutodoor(D13, 16, 16, -1)
	self:createAutodoor(D13, 16, 17, 1)
	
	self:createGlass(G13, G08, 1, 6)
	self:createGlass(G13, G08, 1, 7)
	self:createGlass(G13, G08, 1, 8)
	self:createGlass(G13, G08, 1, 9)
	self:createGlass(G13, G08, 1, 10)
	self:createGlass(G13, G08, 1, 11)
	self:createGlass(G13, G08, 1, 12)
	self:createGlass(G13, G08, 1, 13)
	self:createGlass(G13, G08, 1, 14)
	
	self:createGlass(G13, G08, 5, 6)
	self:createGlass(G13, G08, 5, 7)
	self:createGlass(G13, G08, 5, 8)
	self:createGlass(G13, G08, 5, 9)
	self:createGlass(G13, G08, 5, 10)
	self:createGlass(G13, G08, 5, 11)
	self:createGlass(G13, G08, 5, 12)
	self:createGlass(G13, G08, 5, 13)
	self:createGlass(G13, G08, 5, 14)
	
	self:createGlass(G13, G08, 24, 6)
	self:createGlass(G13, G08, 24, 7)
	self:createGlass(G13, G08, 24, 8)
	self:createGlass(G13, G08, 24, 9)
	self:createGlass(G13, G08, 24, 10)
	self:createGlass(G13, G08, 24, 11)
	self:createGlass(G13, G08, 24, 12)
	self:createGlass(G13, G08, 24, 13)
	self:createGlass(G13, G08, 24, 14)
	
	self:createGlass(G13, G08, 28, 6)
	self:createGlass(G13, G08, 28, 7)
	self:createGlass(G13, G08, 28, 8)
	self:createGlass(G13, G08, 28, 9)
	self:createGlass(G13, G08, 28, 10)
	self:createGlass(G13, G08, 28, 11)
	self:createGlass(G13, G08, 28, 12)
	self:createGlass(G13, G08, 28, 13)
	self:createGlass(G13, G08, 28, 14)
	
	self:createGlass(G12, G06, 7, 1)
	self:createGlass(G12, G06, 8, 1)
	self:createGlass(G12, G06, 9, 1)
	self:createGlass(G12, G06, 10, 1)
	self:createGlass(G12, G06, 11, 1)
	self:createGlass(G12, G06, 12, 1)
	
	self:createGlass(G12, G06, 15, 1)
	
	self:createGlass(G12, G06, 18, 1)
	self:createGlass(G12, G06, 19, 1)
	self:createGlass(G12, G06, 20, 1)
	self:createGlass(G12, G06, 21, 1)
	self:createGlass(G12, G06, 22, 1)
	self:createGlass(G12, G06, 23, 1)
	
	self:setInvisibleWalls(-3, -3, 34, 26)
	
	self.buttonPanel = self:createObject("buttonPanel", 26.5, 20)
end

return level