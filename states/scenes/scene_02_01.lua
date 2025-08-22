local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"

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
	
	self:lockCamera(12.5, 18)
	
	self.npc = self:createNpc(1, 10, 22.5)
	self.npc.rotation = math.pi
	
	self.boss = self:createEnemy(3, 15.5, 3.5)
	self.boss.rotation = math.pi / 12
	
	self.enemy = self:createEnemy(2, 14.5, 4.5):setNewWeapon("pistol")
	
	self:setGlobalTimer(function(wait)
		self.player:manualMove(15.5, 22.5, 25, 0.1, wait)
		
		wait(0.5)
		
		self:createText("scene_02_01_01", wait)
		
		wait(0.25)
		
		self.player:manualMove(15.5, 16.5, 25, 0.1)
		
		wait(0.5)
		
		self:createText("scene_02_01_02")
		
		self.npc:manualMove(10, 15, 60, 0.04, wait)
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
		
		self.player:manualMove(15.5, 7.5, 25, 0.1, wait)
		self.player:manualMove(14.5, 7.5, 25, 0.1, wait)
		
		self.boss.rotation = math.pi / 2 - math.pi / 6
		
		wait(0.25)
		
		self.enemy.rotation = math.pi / 2
		
		wait(0.25)
		
		self.player:setNewWeapon("pistol")
		self:playSound("weapons/pick")
		
		wait(0.75)
		
		self:createText("scene_02_01_07", wait)
		
		wait(0.5)
		
		self.player.rotation = math.pi * 3 / 2
		
		wait(0.25)
		
		self.enemy:setFixedRotation(true)
		self.enemy:manualMove(14.5, 4.2, 25, 0.1, wait)
		self.enemy:setFixedRotation(true)
		
		wait(0.5)
		
		self.player.rotation = 0
		
		wait(0.25)
		
		do
			local angles_deg = { -8, 17, -25, 2, 26, -15, 9, -3 }

			for _, deg in ipairs(angles_deg) do
				self.player.rotation = math.rad(deg)

				self.player:shoot(self.params.camera, self.params.world)

				wait(0.4)
			end
		end
		
		self.player.rotation = 0 
		
		wait(0.25)
		
		self.player:setWeapon(nil)
		
		wait(0.5)
		
		self.player:manualMove(15.5, 7.5, 40, 0.06, wait)
		
		self.boss.rotation = math.pi / 2
		
		self.player:manualMove(15.5, 20, 40, 0.06, wait)
		
		wait(0.5)
		
		self:createText("scene_02_01_08", wait)
		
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
	self:setMusic("scenes/scene_02_01_01")
    self:setTileSet("assets/gfx/imgs/scenes/scene_02_tileset.png")

    NAN = {0, 0}

    F01 = {7, 7}
    F02 = {7, 8}
    F03 = {8, 7}
    F04 = {8, 8}
    F05 = {7, 9}
    F06 = {8, 9}
    F07 = {7, 10}

    local floorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F02, F02, F04, F04, F02, F04, F04, F02, F04, F04, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F05, F06, F05, F07, F06, F05, F07, F06, F05, F06, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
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
    self:addToLayer(self.upLayers, wallMap)
    self:addToLayer(self.upLayers, glassMap)
	
	self:createDoor(D04, 17, 21, -1)
	self:createDoor(D04, 17, 22, 1)
	self:createDoor(D06, 15, 13, -1)
	self:createDoor(D06, 16, 13, 1)
end

return scene