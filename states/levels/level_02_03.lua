local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

local p = {
	START = 1,
	AFTER_FIRST_SCENE = 2,
}

function level:load()
	self:setNextState("scene_02_01")
	self:setMusicContinue(false)
end

function level:script()
	self:setBlockSkipping(true)
	self:setDayTime(false)
	self:setLevelComplete(true)

	self:createLayout()
	
	self:createPlayer(2.5, 5).rotation = math.pi

	if self:getProgress() == p.START and options.game.skipSeen ~= 2 
			or self:getProgress() == p.AFTER_FIRST_SCENE and options.game.skipSeen == 0 then
			
		self:setState("scene")
		self:lockCamera(2.5, 5)
		
		self:setWeaponToPlayer()
	
		self:addBlackFog(1, 3, 3, 3)
	else
		self:setState("level")
	end
	
	self.enemy1 = self:createEnemy(1, 9.5, 46.5, {
		{"walk", 10.5, 19.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("shotgun")
	self.enemy1.rotation = math.pi / 2 + math.pi / 6
	
	self.enemy2 = self:createEnemy(1, 11.5, 46.5, {
		{"walk", 10.5, 33.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("shotgun")
	self.enemy2.rotation = math.pi / 2 - math.pi / 6
	
	self.boss = self:createEnemy(2, 3, 50, {
		{"walk", 3, 50},
		{"stay", -1},
	}):setFrozen(true):setKilling(false)

	self:setExitArrow(2.5, 8)
	self:setExitCollider(0.5, 4.5, 3, 1.5)
	
	if self:getProgress() == p.START and options.game.skipSeen ~= 2 
			or self:getProgress() == p.AFTER_FIRST_SCENE and options.game.skipSeen == 0 then
			
		self:setGlobalTimer(function(wait) self:loadScene1(wait) end)
	else
		self.enemy1:setPosition(10.5, 19.5)
		self.enemy2:setPosition(10.5, 33.5)
		
		self.boss:setPosition(1000, 1000)
	end
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	self:defaultUpdate(dt)
	
	if self.player and self.player:isAlive() then
		if #self.enemies == 1 and self.enemies[1] == self.boss 
				and not self:hasBullets("Enemy") 
				and self:getProgress() < 4 then
				
			self:setProgress(4)
		
			self:setGlobalTimer(function(wait) self:loadScene2(wait) end)
		end
	
		if self.state == "level" and self.boss and self.boss:isAlive() then
			local dx = self.player.x - self.boss.x
			local dy = self.player.y - self.boss.y
			self.boss.rotation = math.atan2(dy, dx) + math.pi / 2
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
	if not self.isStartFading and key == options.controls.skip 
			and (self:getProgress() == p.START and options.game.skipSeen ~= 2 
			or self:getProgress() == p.AFTER_FIRST_SCENE and options.game.skipSeen == 0) then
		
		self:goProgress()
	
		self:setGlobalTimer(function(wait) self:skipScene1(wait) end)
	end

	if not self.isStartFading and key == options.controls.skip 
			and self.state == "scene" and self:getProgress() >= 5 then

		self:goProgress()
		
		self:setGlobalTimer(function(wait) self:skipScene2(wait) end)
	end
	
	self:defaultKeypressed(key)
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
	self:attachLines(0)
	
	self.boss:setPosition(10.5, 49)
	self.boss.rotation = math.pi * 3 / 2
	
	self:lockCamera(10, 48.5)
	
	wait(1)
	
	self:createText("level_02_03_01", wait)
	
	wait(0.5)
	
	self.enemy1:manualMove(6.5, 45.5, "run")
	
	wait(0.25)
	
	self.enemy2:manualMove(14.5, 45.5, "run")
	
	wait(function() return self.enemy1.manualTarget == nil end)
	
	self.enemy1:manualMove(6.5, 36, "run")
	
	wait(function() return self.enemy2.manualTarget == nil end)
	
	self.enemy2:manualMove(14.5, 36, "run", nil, wait)
	
	wait(0.5)
	
	self.boss.rotation = math.pi / 2
	
	wait(0.25)
	
	self:createText("level_02_03_02", wait)
	
	wait(0.5)
	
	self:fadeCamera("in", 0.2, wait, true)
	wait(0.1)
	
	self:lockCamera(self.player.x, self.player.y, 0, true)
	
	self.enemy1:setPosition(10.5, 19.5)
	self.enemy2:setPosition(10.5, 33.5)
	
	wait(0.1)
	self:fadeCamera("out", 0.2, wait, true)
	
	wait(0.75)
	
	self:setBlackFogVisible(1, false, 0.25, wait)
	
	wait(0.5)
	
	self.player.isAiming = false
	self.boss:setPosition(1000, 1000)
	self:setState("level")
	self:detachLines(0.5)
		
	self:goProgress()
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	self.player.isAiming = false
	self:setState("level")
	
	self.enemy1.manualTarget = nil
	self.enemy2.manualTarget = nil
	
	self.enemy1:setPosition(10.5, 19.5)
	self.enemy2:setPosition(10.5, 33.5)
	
	self:setBlackFogVisible(1, false, 0)
	
	self.boss:setPosition(1000, 1000)
	
	self:detachLines(0)
	
	self:skipSceneEnd(wait)
end

function level:loadScene2(wait)
	wait(1)
	
	self:fadeCamera("in", 0.2, wait, true)
	wait(0.1)
	
	self:removeBullets()
	self:setState("scene")
	self:attachLines(0)
	
	self.player:stopMoving()
	self.player:setPosition(5, 48)
	self.player.rotation = math.pi / 4
	
	if not self.player.weapon then
		self:getDroppedWeapon():pick(self.player, true)
	end
	
	self.boss:setPosition(3, 50)
	self.boss.rotation = math.pi * 5 / 4
	
	self:lockCamera(4.5, 47.5)
	
	wait(0.1)
	self:fadeCamera("out", 0.2, wait, true)
	
	self:goProgress()
	
	wait(0.75)
	
	self:createText("level_02_03_03", wait)
	
	wait(0.75)
	
	self.boss:setFrozen(false)
	self.boss:setChecking(false)
	self.boss.exclude = true
	self:detachLines(0.5)
	self:setState("level")
end

function level:skipScene2(wait)
	self:skipSceneStart(wait)

	self.boss:setFrozen(false)
	self.boss:setChecking(false)
	self.boss.exclude = true

	self:detachLines(0)
	self:setState("level")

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
        {F40, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F42},
        {F43, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F45, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F47},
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
        {W01, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W03},
        {W10, W07, W09, W07, W20, W09, W07, W20, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W09, W15},
        {W10, W15, W10, W15, NAN, W10, W15, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, W10, W06, NAN, W04, W06, NAN, W04, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02, W02, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02, W02, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, W16, W20, NAN, W20, W20, NAN, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, W01, W04, W45, W45, W06, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W04, W45, W45, W06, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W01, W02, W03, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02, W03, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, W16, W09, W45, W45, W07, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W09, W45, W45, W07, W18, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W20, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W20, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02, W02, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02, W02, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, W01, W04, W45, W45, W06, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W04, W45, W45, W06, W03, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, W16, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, W16, W20, W18, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W45, W45, W45, W45, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W09, W45, W45, W07, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W09, W45, W45, W07, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W20, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W16, W20, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W06, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W04, W15},
        {W16, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W18},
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
        {NAN, NAN, NAN, G01, NAN, G02, G01, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, G03, NAN, G04, G03, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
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
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
	
	self:createAutodoor(D03, 4, 4, -1)
	self:createAutodoor(D03, 4, 7, -1)
	
	self:setInvisibleWalls(-3, -3, 25, 57)
end

return level