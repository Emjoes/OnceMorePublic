local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("main_menu")
	self:setStart("level_03")
	self:setMusicContinue(false)
end

function level:script()
	self:setBlockSkipping(true)
	self:setLevelComplete(true)

	self:createLayout()
	
	player = self:createPlayer(6.5, 3.5)
	player.rotation = math.pi / 2
	
	self:createEnemy(1, 6.5, 11.5, {
		{"walk", 6.5, 11.5},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("pistol")
	
	self:createEnemy(1, 6.5, 18, {
		{"walk", 6.5, 18},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("pistol")

	self:setExitArrow(6.25, 20.5)
	self:setExitCollider(4, 18, 2, 2)
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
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

    F20 = {7, 7}

    local floorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, F20, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    W01 = {2, 4}
    W02 = {3, 4}
    W03 = {4, 2}
    W04 = {4, 3}
    W05 = {4, 5}
    W06 = {4, 6}
    W07 = {5, 4}
    W08 = {6, 4}
    W09 = {4, 4}
    W10 = {3, 1}
    W11 = {1, 4}
    W12 = {1, 5}
    W13 = {3, 2}
    W14 = {5, 3}
    W15 = {3, 3}
    W16 = {5, 2}
    W17 = {4, 1}
    W18 = {4, 7}
    W19 = {5, 1}
    W20 = {7, 5}
    W21 = {7, 4}

    local wallMap = {
        {W10, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W11, W12},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W10, W12, NAN, NAN, NAN, NAN, W10, W12, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, W17, W18, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, W19, W20, NAN, NAN, NAN, NAN, W19, W20, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W17, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W18},
        {W19, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W21, W20},
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap, "Wall")
end

return level