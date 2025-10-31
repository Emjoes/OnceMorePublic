local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local cm = require "classes.managers.corpsemanager"
local sm = require "classes.managers.savemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("level_01_02")
	self:setStart("level_01")
	self:setMusicContinue(true)
	self:setIdentity("level_01_01")
	self.wasTutorial = nil
end

function level:script()
	self:setBlockSkipping(true)

	self:createLayout()
	
	wm:createWeapon("knife"):drop(2.5, 2.5)
	
	self:lockCamera(4, 4)
	
	self.enemy1 = self:createEnemy(1, 4.5, 19.5, {
		{"walk", 4.5, 10},
		{"turn", 270},
		{"stay", -1},
	})
	self.enemy1:setNewWeapon("pistol"):setUpdateBodyType(true)
	
	if self:isStartScene() then
		self.player = self:createPlayer(2.5, 9.5)
		self:setState("scene")
		self:lockCamera(2, 9)
	else
		self.player = self:createPlayer(4.5, 4.5)
		self.player.rotation = math.pi / 2
		self:setState("level")
		self.enemy1:manualMove(4.5, 10, "run")
		self.enemy1:setChecking(false)
	end
	
	self:createEnemy(1, 3.5, 18.5, {
		{"walk", 3.5, 18.5},
		{"turn", 45},
		{"stay", -1},
	})
	
	self:createEnemy(1, 13, 19, {
		{"walk", 13, 13},
		{"walk", 10, 13},
		{"walk", 10, 19},
		{"walk", 13, 19},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 14.5, 4.5, {
		{"walk", 14.5, 4.5},
		{"turn", 180},
		{"stay", -1},
	})
	
	self:createEnemy(1, 11.5, 2.5, {
		{"walk", 11.5, 2.5},
		{"turn", 270},
		{"stay", 2.5},
		{"turn", 90},
		{"stay", 0.5},
		{"walk", 11.5, 5.5},
		{"walk", 9.5, 5.5},
		{"stay", 0.25},
		{"turn", 90},
		{"stay", 1.5},
		{"turn", 180},
		{"stay", 0.5},
		{"walk", 11.5, 5.5},
	}):setNewWeapon("pistol").rotation = math.pi * 3 / 2
	
	self:createEnemy(1, 14.5, 9.5, {
		{"walk", 14.5, 9.5},
		{"turn", 180},
		{"stay", 2.5},
		{"turn", 270},
		{"stay", 0.5},
		{"walk", 14.5, 8.5},
		{"walk", 11.5, 8.5},
		{"turn", 0},
		{"stay", 1},
		{"turn", 180},
		{"stay", 0.5},
		{"walk", 14.5, 8.5},
	})
	
	self:setExitArrow(12.25, 10.5)
	self:setExitCollider(10.5, 8, 2, 1)
			
	self.enemyCooldown = nil
	
	if self:isStartScene() then
		self:setGlobalTimer(function(wait) self:loadScene1(wait) end)
	end
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	self.timeDelay = 1
	self.cantMovePlayer = false
	self.cantSlowPlayer = true
	
	if sm:get("level") ~= 1 or self.wasTutorial or self:getHintProgress() > 6 then
		self.cantSlowPlayer = false
	end
	
	if self.enemy1 and self.enemy1:isAlive() then
		if not self.wasTutorial and sm:get("level") == 1 and self.player and self.player:isAlive() then
			if self.state == "level" then
				local ex = self.enemy1.x
				if self:getHintProgress() < 4 then
					if self.doors[1] and not self.doors[1].closed or self.doors[2] and not self.doors[2].closed then
						self:closeDoor(1)
						self:closeDoor(2)
					end
				
					if ex <= self:toCoords(13.5) then
						self.timeDelay = 0
					end
				elseif self:getHintProgress() < 5 then
					if self.doors[1] and self.doors[1].closed or self.doors[2] and self.doors[2].closed then
						self:openDoor(1)
						self:openDoor(2)
					end
					
					self.enemy1.timeExclude = true
					
					if ex <= self:toCoords(10) then
						self.cantMovePlayer = true
						self.timeDelay = 0
					end
				elseif self:getHintProgress() < 6 then
					self.cantMovePlayer = false
					
					if not self.enemyCooldown then
						self.enemyCooldown = 1.25
					end
				end
			end
		else
			if not self.enemyCooldown and self.enemy1.x <= self:toCoords(10) then
				self.enemy1:setChecking(false)
				self.enemyCooldown = 1.25
			end
		end
	end
	
	if self.enemyCooldown then
		if self.enemyCooldown <= 0 then
			if self.enemy1 and self.enemy1:isAlive() and self.enemy1.noChecking == true then
				self.enemy1:setChecking(true)
			end
		else
			self.enemyCooldown = self.enemyCooldown - dt
		end
	end
	
	self:defaultUpdate(dt)
	
	if sm:get("level") == 1 and not self.wasTutorial then
		if self.player and self.player:isKilled() then
			if self:getHint() then
				self:setHint()
			end
			return
		end
		
		if not self.startName and not self:getHint() and self:getHintProgress() <= 2 then
			self:setHint("hint_move")
			if self:getHintProgress() == 1 then
				self:goHintProgress()
			end
		end
		
		if self:getHint() == "hint_move" and self:getHintProgress() == 2 then
			if love.keyboard.isDown(
				options.controls.up,
				options.controls.down,
				options.controls.left,
				options.controls.right
			) then
				self:setHint()
				self:goHintProgress()
			end
		end
		
		if self:getHintProgress() == 3 then
			local weapon = self.player:findClosestWeapon()
			if not self:getHint() and weapon and weapon.name == "knife" then
				self:setHint("hint_pick")
			elseif self:getHint() and not weapon then
				self:setHint()
			end
		end
		
		if self:getHintProgress() == 4 then
			if self:getHint() and not self.player.weapon then
				self:setHint()
			elseif not self:getHint() and self.player.weapon and self.player.weapon.name == "knife" then
				self:setHint("hint_throw")
			end
		end
		
		if self:getHintProgress() == 5 then
			local weapon = self.player:findClosestWeapon()
			if not self:getHint() and weapon and weapon.name == "pistol" then
				self:setHint("hint_pick")
			elseif self:getHint() and not weapon then
				self:setHint()
			end
		end
		
		if self:getHintProgress() == 6 then
			if self:getHint() and not self.player.weapon then
				self:setHint()
			elseif not self:getHint() and self.player.weapon and self.player.weapon.name == "pistol" then
				self:setHint("hint_shoot")
			end
		end
		
		if self:getHintProgress() == 7 then
			if self:getHint() == "hint_slow" and self.slow.maxTime - self.slow.timeLeft >= 0.5 then
				self:setHint()
				self:goHintProgress()
			end
		end
	end
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	if sm:get("level") == 1 and not self.wasTutorial then
		if self:getHintProgress() == 4 and self.player.weapon and self.player.weapon.name == "knife" and button == 1 then
			self:setHint()
			self:goHintProgress()
			self.cantDropWeapon = false
		end
		
		if self:getHintProgress() == 6 and self.player.weapon and self.player.weapon.name == "pistol" and button == 1 then
			self:setHint("hint_slow")
			self:goHintProgress()
		end
	end

	self:defaultMousepressed(x, y, button)
end

function level:keypressed(key, scancode)
	if not self.isStartFading and self.state == "scene" 
			and key == options.controls.skip and self:isStartScene() then
		
		self:goProgress()
	
		self:setGlobalTimer(function(wait) self:skipScene1(wait) end)
	end
	
	if sm:get("level") == 1 and not self.wasTutorial then
		if self:getHintProgress() == 3 then
			local weapon = self.player:findClosestWeapon()
			if key == options.controls.pick and weapon and weapon.name == "knife" then
				self:setHint("hint_throw")
				self:goHintProgress()
				self.cantDropWeapon = true
			end
		end
		
		if self:getHintProgress() == 5 then
			local weapon = self.player:findClosestWeapon()
			if key == options.controls.pick and weapon and weapon.name == "pistol" then
				self:setHint("hint_shoot")
				self:goHintProgress()
			end
		end
		
		if self:getHintProgress() == 7 and key == options.controls.aim then
			self:setHint()
			self:goHintProgress()
		end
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
	self:setProgress(math.min(self:getProgress(), 2))

	self:defaultLeave()
end

function level:loadScene1(wait)
	self:switchMusic("levels/level_01_01_02")
	
	self:attachLines(0)
	self:fadeCamera("in", 0)
	
	self:setHideEnemies(true)
	
	wait(0.1)
	
	self:fadeCamera("out", 1, wait)
	
	wait(1.5)
	
	self:createText("level_01_01_01")
	
	self:setCameraFollowPlayer(true)
	self.player:manualMove(2.5, 4.5, 25, 0.125, wait)
	self.player:manualMove(4.5, 4.5, 25, 0.125, wait)
	
	wait(0.25)
	
	self.player.rotation = math.pi / 2
	self:setCameraFollowPlayer(false)
	
	self:waitText(wait)
	
	self:setHideEnemies(false)
	
	wait(0.25)
	
	self.enemy1:manualMove(4.5, 10, "run", nil, wait)
	self.enemy1:setRotation(270)
	
	wait(0.5)
	
	self.enemy1:shoot(self.params.camera, self.params.world)

	wait(function() return not self:hasBullets() end)
	
	self.player:createCorpse(270)
	self.player:setHide(true)
	
	wait(0.25)
	
	self:fadeCamera("in", 0)
	
	wait(1.5)
	
	self.enemy1.weapon.ammo = self.enemy1.weapon.maxAmmo
	cm:destroy()
	
	self.player:setHide(false)
	self:createText("level_01_01_02", wait)
	
	self.enemy1:setPosition(4.5, 19.5)
	self:resetAllDoors()
	
	wait(0.25)
	
	self:fadeCamera("out", 3, wait)
	
	wait(0.5)
	
	self:createText("level_01_01_03", wait)
	
	wait(0.25)
	
	self.enemy1:manualMove(4.5, 10, "run")
	self.enemy1:setChecking(false)
	self.enemyCooldown = nil
	
	self:setState("level")
	self:switchMusic("levels/level_01_01_01")
	self:detachLines(0.5)
	
	self:setMouseToPlayer()
	
	self:loadSceneEnd(wait)
	
	self:goProgress()
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	self:setState("level")
	
	self:setHideEnemies(false)
	
	self:switchMusic("levels/level_01_01_01")
	
	self:lockCamera(4, 4)
	
	self.player.manualTarget = nil
	self.player:setPosition(4.5, 4.5)
	self.player.rotation = math.pi / 2
	self.player:setHide(false)
	
	cm:destroy()
	
	self.enemy1.weapon.ammo = self.enemy1.weapon.maxAmmo
	self.enemy1.manualTarget = nil
	self.enemy1:setPosition(4.5, 19.5)
	self.enemy1:manualMove(4.5, 10, "run")
	self.enemy1:setChecking(false)
	self.enemyCooldown = nil
	
	self:detachLines(0)
	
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
        {NAN, F07, F07, F07, F07, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F07, F07, F07, F07, F07, F07, F07, F07, F07, F07, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F01, F01, F01, F01, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F01, F01, F05, F05, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F02, F02, F03, F03, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F04, F04, F04, F04, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
        {NAN, F06, F06, F06, F06, F06, F06, F04, F04, F04, F04, F07, F07, F07, F07, F07, F07, F07, F07, F07, NAN},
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
        {W04, W05, W06, NAN, NAN, W06, W06, W06, NAN, NAN, W07, W05, NAN, NAN, W06, W06, W06, NAN, NAN, W07, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W09, W02, W02, W02, W02, W02, W02, W02, W02, W10, W09, W02, W02, W02, W02, W02, NAN, NAN, W10, W08},
        {W04, W05, W06, W06, W06, W06, W07, W05, W06, W06, W07, W05, W06, W06, W06, W06, W06, NAN, NAN, W07, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, W01, W02, W10, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, W04, W05, W07, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, W04, W08, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, W11, W12, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W09, W02, NAN, NAN, W02, W10, W09, NAN, NAN, W10, W09, W02, W02, W02, W02, W02, W02, W02, W10, W08},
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
        {NAN, NAN, G05, NAN, NAN, G07, NAN, G05, NAN, NAN, G07, G05, NAN, NAN, G07, NAN, G05, NAN, NAN, G07, NAN},
        {NAN, NAN, G06, NAN, NAN, G08, NAN, G06, NAN, NAN, G08, G06, NAN, NAN, G08, NAN, G06, NAN, NAN, G08, NAN},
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
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D03, D04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D05, NAN, NAN, D07, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, D06, NAN, NAN, D08, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D03, D04, NAN, NAN, D03, D04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }
	
    self:addToLayer(self.downLayers, floorMap, nil, {F02, F03})
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
    self:addToLayer(self.upLayers, doorMap)
	
	self:createGlass(G11, G12, 1, 3)
	self:createGlass(G11, G12, 1, 4)
	self:createGlass(G11, G12, 1, 8)
	self:createGlass(G11, G12, 1, 9)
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
	self:createDoor(D13, 9, 11, -1)
	self:createDoor(D13, 10, 11, 1)
	self:createDoor(D13, 9, 7, -1)
	self:createDoor(D13, 10, 7, 1)
	self:createDoor(D11, 7, 17, -1)
	self:createDoor(D11, 7, 18, 1)
	
	self:setInvisibleWalls(-3, -3, 21, 26)
	
	self:createObject("bath", 8.625, 3.375)
	self:createObject("bathCarpet", 10.125, 3.375)
	self:createObject("sink", 15.0625, 6.5, 180)
	self:createObject("toilet", 14.75, 2.5, 180)
	self:createObject("tripleSofa", 14.525, 16, 180)
	self:createObject("tableWithTV", 8.4, 16)
end

return level