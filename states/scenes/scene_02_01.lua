local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"

local scene = GameManager:new("scene")

function scene:load()
	self:setNextState("level_03_01")
	self:setMusicContinue(false)
end

function scene:script()
	self:setDayTime(false)
	
	self:createLayout()
	
	self:attachLines(0)
	
	self:createPlayer(19.5, 22.5)
	
	self:lockCamera(12.5, 18.5)
	
	self.npc = self:createNpc(1, 9.5, 22.5)
	self.npc.rotation = math.pi
	
	self.boss = self:createEnemy(3, 15.5, 3.5)
	self.boss.rotation = math.pi / 12
	
	self.enemy = self:createEnemy(2, 14.5, 4.5):setNewWeapon("pistol")
	
	local function makeWeapon(name, x, y, r, alpha)
		local w = wm:createWeapon(name)
		w.fixedStrokeWidth = 0
		w.fixedRotation = r or 0
		w.fixedAlpha = alpha or 0.5
		w:drop(x, y)
		return w
	end
	
	makeWeapon("pistol", 10.5, 21.5)
	makeWeapon("pistol_silent", 10.5, 23.5)
	makeWeapon("rifle", 12.5, 24.5, 90)
	makeWeapon("shotgun", 14.5, 24.5, 90)
	self.alexPistol = makeWeapon("pistol_alex", 13.85, 6.65, -15, 1)
	
	TARGET_01 = { "target_01", {
		{ 1, 17, 4, 4 },
	} }
	TARGET_02 = { "target_02", {
		{ 1, 17, 4, 4 },
	} }
	TARGET_03 = { "target_03", {
		{ 1, 17, 4, 4 },
	} }
	TARGET_04 = { "target_04", {
		{ 1, 17, 4, 4 },
	} }
	TARGET_05 = { "target_05", {
		{ 1, 17, 4, 4 },
	} }
	
	TARGET_01_B1 = { "target_01_b1", {
		{ 1, 1, 4, 4 },
	} }
	TARGET_02_B1 = { "target_02_b1", {
		{ 1, 5, 4, 4 },
	} }
	TARGET_03_B1 = { "target_03_b1", {
		{ 1, 13, 4, 4 },
	} }
	TARGET_03_B2 = { "target_03_b2", {
		{ 1, 9, 4, 4 },
	} }
	TARGET_04_B1 = { "target_04_b1", {
		{ 1, 5, 4, 4 },
	} }
	TARGET_05_B1 = { "target_05_b1", {
		{ 1, 1, 4, 4 },
	} }
	
	TARGET_01_B2 = { "target_01_b2", {
		{ 1, 21, 4, 4 },
	} }
	TARGET_02_B2 = { "target_02_b2", {
		{ 1, 21, 4, 4 },
	} }
	TARGET_04_B2 = { "target_04_b2", {
		{ 1, 21, 4, 4 },
	} }
	TARGET_05_B2 = { "target_05_b2", {
		{ 1, 21, 4, 4 },
	} }
	
	self:createEntity(TARGET_01, 10, 10)
	self:createEntity(TARGET_02, 10, 7)
	self:createEntity(TARGET_03_B1, 10, 4)
	self:createEntity(TARGET_04, 9, 8.5)
	self:createEntity(TARGET_05, 9, 5.5)
	
	self:setGlobalTimer(function(wait)
		self.player:manualMove(15.5, 22.5, 25, 0.1, wait)
		
		wait(0.5)
		
		self:createText("scene_02_01_01", wait)
		
		wait(0.25)
		
		self.player:manualMove(15.5, 16.5, 25, 0.1)
		
		wait(0.5)
		
		self:createText("scene_02_01_02")
		
		self.npc:manualMove(9.5, 15, 60, 0.04, wait)
		self.npc:manualMove(15.5, 15, 60, 0.04, wait)
		self.npc.rotation = math.pi / 2
		
		self:waitText(wait)
		
		self:createText("scene_02_01_03", wait)
		
		wait(0.25)
		
		self:playSound("weapons/pistol", 3, 0.6, wait)
		
		wait(0.25)
		
		self.player:manualMove(15.5, 16, 25, 0.1)
		
		self:createText("scene_02_01_04", wait)
		
		wait(0.5)
		
		self.npc.rotation = 0
		
		wait(0.5)
		
		self.npc:manualMove(14.5, 15, 25, 0.1, wait)
		
		wait(0.25)
		
		self.npc.rotation = math.pi
		
		wait(0.5)
		
		self.player:manualMove(15.5, 11.5, 25, 0.1, wait)
		
		wait(0.25)
		
		self:lockCamera(12.5, 7, 1, false, wait)
		
		wait(0.25)
		
		self.npc:manualMove(14.5, 20, 25, 0.1)
		
		wait(0.5)
		
		self.enemy:setWeapon(nil)
		
		wait(0.25)
		
		self:createText("scene_02_01_05", wait)
		
		wait(0.25)
		
		self.boss.rotation = math.pi / 2
		
		wait(0.25)
		
		self.enemy.rotation = math.pi / 2 + math.pi / 6
		
		wait(0.25)
		
		self:createText("scene_02_01_06", wait)
		
		wait(0.25)
		
		self.player:manualMove(15.5, 7.5, 35, 0.08, wait)
		self.player:manualMove(14.5, 7.5, 35, 0.08, wait)
		
		self.boss.rotation = math.pi / 2 - math.pi / 6
		
		wait(0.25)
		
		self.enemy.rotation = math.pi / 2
		
		wait(0.75)
		
		self:replaceEntity(TARGET_01, TARGET_01_B2)
		self:replaceEntity(TARGET_02, TARGET_02_B2)
		self:replaceEntity(TARGET_04, TARGET_04_B2)
		self:replaceEntity(TARGET_05, TARGET_05_B2)
		self:playSound("other/targets_reload")
		
		wait(1.25)
		
		self:replaceEntity(TARGET_01_B2, TARGET_01)
		self:replaceEntity(TARGET_02_B2, TARGET_02)
		self:replaceEntity(TARGET_03_B1, TARGET_03)
		self:replaceEntity(TARGET_04_B2, TARGET_04)
		self:replaceEntity(TARGET_05_B2, TARGET_05)
		self:playSound("other/targets_reload")
		
		wait(1)
		
		self:createText("scene_02_01_07", wait)
		
		wait(0.5)
		
		self.alexPistol.fixedAlpha = 0
		self.player:setNewWeapon("pistol_alex")
		self:playSound("weapons/pick")
		
		wait(0.5)
		
		self.player.rotation = math.pi * 3 / 2
		
		wait(0.25)
		
		self.enemy:setFixedRotation(true)
		self.enemy:manualMove(14.5, 4.2, 25, 0.1, wait)
		self.enemy:setFixedRotation(false)
		
		wait(1)
		
		self:fadeCamera("in", 0.1, wait)
		
		wait(0.25)
		
		self:playSound("weapons/pistol", 5, 0.4, wait)
		
		self.player.rotation = 0
	
		self:replaceEntity(TARGET_01, TARGET_01_B1)
		self:replaceEntity(TARGET_02, TARGET_02_B1)
		self:replaceEntity(TARGET_03, TARGET_03_B2)
		self:replaceEntity(TARGET_04, TARGET_04_B1)
		self:replaceEntity(TARGET_05, TARGET_05_B1)
		
		wait(1)
		
		self:fadeCamera("out", 1, wait)
	
		wait(1)
		
		self.alexPistol.fixedAlpha = 1
		self.player:setWeapon(nil)
		self:playSound("weapons/drop")
		
		wait(1)
		
		self.player:manualMove(15.5, 7.5, 60, 0.05, wait)
		
		self.boss.rotation = math.pi / 2
		
		self.player:manualMove(15.5, 20, 60, 0.05, wait)
		
		wait(0.5)
		
		self:createText("scene_02_01_08", wait)
		
		wait(0.5)
		
		self.enemy:manualMove(15.5, 5.5, 25, 0.1, wait)
		
		wait(0.25)
		
		self.enemy.rotation = math.pi / 2
		
		wait(1)
		
		self.enemy.rotation = math.pi * 3 / 2
		
		wait(0.5)
		
		self:createText("scene_02_01_09", wait)
		
		wait(0.25)
		
		self:fadeCamera("in", 3, wait)
		
		wait(0.5)
		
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

function scene:keypressed(key, scancode)
	self:defaultKeypressed(key, scancode)
end

function scene:keyreleased(key)
	self:defaultKeyreleased(key)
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
	self:setMusic("scenes/scene_02_01_01")
    self:setTileSet("assets/gfx/imgs/scenes/scene_02_tileset.png")
    self:setSpriteSet("assets/gfx/imgs/scenes/scene_02_spriteset.png")

    NAN = {0, 0}

    F01 = {7, 7}
    F02 = {7, 8}
    F03 = {7, 9}

    local floorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, NAN},
        {NAN, F01, F01, F03, F03, F01, F03, F03, F01, F03, F03, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    U01 = {9, 3}
    U02 = {9, 1}
    U03 = {9, 2}
    U04 = {8, 2}
    U05 = {10, 2}
    U06 = {9, 4}
    U07 = {8, 7}
    U08 = {9, 7}
    U11 = {8, 6}
    U12 = {9, 6}
    U13 = {8, 8}
    U14 = {9, 9}
    U15 = {11, 9}
    U16 = {11, 8}
    U17 = {10, 8}
    U18 = {8, 4}
    U19 = {8, 1}
    U20 = {8, 3}
    U21 = {9, 8}
    U22 = {8, 9}

    local upfloorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U11, U07, U07, U07, U07, U22, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U12, U08, U08, U08, U21, U14, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U17, U14, NAN, NAN},
        {NAN, NAN, NAN, U04, U20, NAN, U04, U20, NAN, U04, U20, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U17, U14, NAN, NAN},
        {NAN, NAN, U02, U03, U01, U05, U03, U01, U05, U03, U01, U06, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U17, U14, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U17, U14, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, U12, U15, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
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
    W13 = {4, 4}
    W14 = {4, 5}
    W15 = {4, 6}
    W16 = {4, 7}
    W17 = {5, 1}
    W18 = {5, 4}
    W19 = {7, 5}
    W20 = {6, 4}
    W21 = {7, 4}

    local wallMap = {
        {W01, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W03, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W07, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W09, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W06, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W03},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W07, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W09, W16},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W06, W02, NAN, NAN, W02, NAN, NAN, W02, NAN, NAN, W02, W04, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W07, W21, NAN, NAN, W21, NAN, NAN, W21, NAN, NAN, W21, W09, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W16, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W16},
        {W10, W06, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W04, W06, W02, W02, W02, W02, W02, W02, W02, NAN, NAN, W02, W02, W04, W16},
        {W17, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, NAN, NAN, W21, W21, W21, W19},
    }

    G01 = {1, 7}
    G02 = {1, 8}
    G03 = {1, 9}
    G04 = {1, 10}
    G05 = {2, 7}
    G06 = {2, 8}
    G07 = {2, 9}
    G08 = {2, 10}
    G09 = {3, 8}
    G10 = {4, 8}

    local glassMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, G01, NAN, NAN, G09, NAN, NAN, G09, NAN, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, G05, NAN, NAN, G10, NAN, NAN, G10, NAN, NAN, G06, G03, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G07, G08, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, NAN, G02, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G05, NAN, NAN, G06, NAN, NAN, NAN},
    }

    D01 = {3, 9}
    D02 = {3, 10}
    D03 = {3, 11}
    D04 = {3, 12}
    D05 = {3, 13}
    D06 = {4, 9}
    D07 = {4, 10}
    D08 = {4, 11}
    D09 = {4, 12}
    D10 = {4, 13}
    D11 = {5, 9}
    D12 = {5, 10}

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.downLayers, upfloorMap)
    self:addToLayer(self.upLayers, wallMap)
    self:addToLayer(self.upLayers, glassMap)
	
	self:createDoor(D04, 17, 21, -1)
	self:createDoor(D04, 17, 22, 1)
	self:createDoor(D06, 15, 13, -1)
	self:createDoor(D06, 16, 13, 1)
end

return scene