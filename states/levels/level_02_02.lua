local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local tm = require "classes.managers.textmanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("level_02_03")
	self:setMusicContinue(true)
	self:setIdentity("level_02_02")
end

function level:script()
	self:setBlockSkipping(true)
	self:setDayTime(false)
	
	self:createLayout()
	
	self.player = self:createPlayer(18.5, 45)
	
	self:closeDoor(2)
	
	self:createEnemy(1, 6, 45.5, {
		{"walk", 6, 45.5},
		{"turn", 165},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRadius(125)
	
	self:createEnemy(1, 6, 47.5, {
		{"walk", 6, 47.5},
		{"turn", 195},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRadius(125)
	
	self:createEnemy(1, 18, 50.5, {
		{"walk", 18, 50.5},
		{"turn", 180},
		{"stay", -1},
	}):setNewWeapon("shotgun")
	
	self:createEnemy(1, 9, 3, {
		{"walk", 18, 3},
		{"walk", 18, 10},
		{"walk", 9, 10},
		{"walk", 9, 3},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 6, 13, {
		{"walk", 6, 20},
		{"walk", 3, 20},
		{"walk", 3, 13},
		{"walk", 6, 13},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 15, 13, {
		{"walk", 18, 13},
		{"walk", 18, 20},
		{"walk", 15, 20},
		{"walk", 15, 13},
	}):setNewWeapon("shotgun")
	
	self:createEnemy(1, 10, 14, {
		{"walk", 10, 14},
		{"turn", 30},
		{"stay", -1}
	})
	
	self:createEnemy(1, 10, 19, {
		{"walk", 10, 19},
		{"turn", 330},
		{"stay", -1}
	})
	
	self:createEnemy(1, 11, 16.5, {
		{"walk", 11, 16.5},
		{"turn", 0},
		{"stay", -1},
	})
	
	self:createEnemy(1, 3, 40, {
		{"walk", 3, 33},
		{"walk", 6, 33},
		{"walk", 6, 40},
		{"walk", 3, 40},
	}):setNewWeapon("shotgun")
	
	self:createEnemy(1, 4.5, 23, {
		{"walk", 3, 23},
		{"walk", 3, 30},
		{"walk", 16.5, 30},
		{"stay", 0.25},
		{"turn", 90},
		{"stay", 3},
		{"walk", 3, 30},
		{"walk", 3, 23},
		{"walk", 4.5, 23},
		{"stay", 0.25},
		{"turn", 270},
		{"stay", 3},
	}):setNewWeapon("shotgun")
	
	self:createEnemy(1, 18, 30, {
		{"walk", 18, 23},
		{"walk", 4.5, 23},
		{"stay", 0.25},
		{"turn", 270},
		{"stay", 3},
		{"walk", 18, 23},
		{"walk", 18, 30},
		{"walk", 16.5, 30},
		{"stay", 0.25},
		{"turn", 90},
		{"stay", 3},
		{"walk", 18, 30},
	}):setNewWeapon("shotgun")
	
	self:createEnemy(1, 10, 26.5, {
		{"walk", 10, 26.5},
		{"turn", 0},
		{"stay", -1},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 11, 26.5, {
		{"walk", 11, 26.5},
		{"turn", 180},
		{"stay", -1},
	}):setNewWeapon("rifle")
	
	self.angryEnemy1 = self:createEnemy(1, 10.5, 34, {
		{"walk", 10.5, 34},
		{"turn", 87},
		{"stay", -1},
	}):setNewWeapon("pistol"):setVisionAngle(60):setHearingRadius(55)
	
	self.angryEnemy2 = self:createEnemy(1, 10.5, 39, {
		{"walk", 10.5, 39},
		{"turn", 267},
		{"stay", -1},
	}):setNewWeapon("pistol"):setVisionAngle(60):setHearingRadius(55)
	
	self:createEnemy(1, 18, 40, {
		{"walk", 15, 40},
		{"walk", 15, 33},
		{"walk", 18, 33},
		{"walk", 18, 40},
	}):setNewWeapon("rifle")
	
	self:createEnemy(1, 6, 3.5, {
		{"walk", 6, 3.5},
		{"turn", 270},
		{"stay", 1},
		{"turn", 90},
		{"stay", 0.5},
		{"walk", 6, 9.5},
		{"turn", 90},
		{"stay", 1},
		{"turn", 270},
		{"stay", 0.5},
	}):setNewWeapon("shotgun")
	
	self.elevatorEnemy = self:createEnemy(1, 2.5, 5, {
		{"walk", 2.5, 5},
		{"turn", 180},
		{"stay", -1},
	}):setNewWeapon("shotgun"):setFrozen("true")
	self.elevatorEnemy.rotation = math.pi
	
	self:addBlackFog(1, 3, 3, 3)
	self:addBlackFog(1, 6, 3, 3)
	
	self:onOpenDoor(1, function()
		if self.blackFogs[1] and self.blackFogs[1].alpha == 1 then
			self:setBlackFogVisible(1, false, 0.25)
			self.elevatorEnemy:setFrozen(false)
			self.elevatorEnemy.weapon.cooldown = self.elevatorEnemy.weapon.fireDelay * 1.25
			self.elevatorEnemy.shootOnceRadius = 30
		end
	end)
	
	self:excludeFrozenEnemies(true)

	self:setExitArrow(2.5, 5)
	self:setExitCollider(0.5, 1.5, 3, 1.5)
	
	self:createDialog("level_02_02_01")
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	if tm.dialogActive 
			and (not self.angryEnemy1 or not self.angryEnemy1:isAlive() or self.angryEnemy1.wasTriggered
			or not self.angryEnemy2 or not self.angryEnemy2:isAlive() or self.angryEnemy2.wasTriggered) then
			
		tm.clearDialog()
	end
	
	if tm.dialogActive and tm.dialogIndex == #tm.dialogs and tm.dialogVisibleLength >= tm.dialogCurrentLength
			and self.angryEnemy1 and self.angryEnemy1:isAlive() and not self.angryEnemy1.wasTriggered
			and self.angryEnemy2 and self.angryEnemy2:isAlive() and not self.angryEnemy2.wasTriggered then
		
		tm.clearDialog()
		self:setGlobalTimer(function(wait)
			wait(0.25)
			self.angryEnemy2:shoot(self.params.camera, self.params.world, true)
			wait(0.05)
			if self.angryEnemy1 and self.angryEnemy1:isAlive() then
				self.angryEnemy1:shoot(self.params.camera, self.params.world, true)
			end
		end)
	end
	
	self:defaultUpdate(dt)
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function level:keypressed(key, scancode)
	self:defaultKeypressed(key, scancode)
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
        {F31, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F32, F33},
        {F48, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F36},
        {F48, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F36},
        {F37, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F38, F39},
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
        {W10, W07, W09, W07, W20, W09, W07, W20, W09, W07, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W09, W15},
        {W10, W15, W10, W15, NAN, W10, W15, NAN, W10, W15, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, W10, W06, NAN, W04, W06, NAN, W04, W15, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, W16, W20, NAN, W20, W20, NAN, W20, W18, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W06, W02, W02, W02, NAN, NAN, W02, W02, W02, W04, W06, W02, W02, W02, NAN, NAN, W02, W02, W02, W04, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W06, W02, W02, W02, NAN, NAN, W02, W02, W02, W04, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W07, W20, W20, W20, NAN, NAN, W20, W20, W20, W09, W07, W20, W20, W20, NAN, NAN, W20, W20, W20, W09, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W07, W20, W20, W20, NAN, NAN, W20, W20, W20, W09, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W06, W02, W02, W02, NAN, NAN, W02, W02, W02, W04, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W06, W02, W02, W02, NAN, NAN, W02, W02, W02, W04, W06, W02, W02, W02, NAN, NAN, W02, W02, W02, W04, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W07, W20, W20, W20, NAN, NAN, W20, W20, W20, W09, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W07, W20, W20, W20, NAN, NAN, W20, W20, W20, W09, W07, W20, W20, W20, NAN, NAN, W20, W20, W20, W09, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, W01, W02, NAN, W02, W02, NAN, W02, W03, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, W10, W07, NAN, W09, W07, NAN, W09, W15, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, W10, W15, NAN, W10, W15, NAN, W10, W15, W10, W15},
        {W10, W06, W02, W02, W02, W02, W02, W02, W02, W02, W04, W06, W02, W02, W02, W02, W02, W02, W02, W02, W04, W06, W02, W02, W02, W02, W02, W02, W02, W02, W04, W06, W02, W02, W02, W02, W02, W02, W02, W02, W04, W06, W04, W06, W02, W04, W06, W02, W04, W06, W04, W15},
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
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, G06, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, G06, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, G01, NAN, G02, G01, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, G03, NAN, G04, G03, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G07, G08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G07, G08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, G03, NAN, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, NAN, G04, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, G06, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, G06, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, G02, G01, NAN, G02, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, G04, G03, NAN, G04, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G07, G08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G07, G08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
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
	self:createAutodoor(D03, 16, 44, 1)
	self:createAutodoor(D03, 16, 47, 1)
	
	self:setInvisibleWalls(-3, -3, 25, 57)
end

return level