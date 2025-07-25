local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

options.load()

local level = GameManager:new("level")

function level:load()
	self:setNextState("main_menu")
	self:setStartName(self:getGlobal("level_02"), settings.FILL_COLOR_NIGHT)
end

function level:script()
	self:setBlockSkipping(true)
	self:setLevelComplete(true)

	self:createLayout()
	
	self:lockCamera(8, 3)
	self:setMouse(8, 9)
	
	player = self:createPlayer(8.5, 3.5)
	player:setNewWeapon("rifle")
	player.rotation = math.pi / 2
	
	self:createEnemy(1, 3.5, 10.5, {
		{"walk", 3.5, 10.5},
		{"turn", 180},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRotation(180)
	
	self:createEnemy(1, 13.5, 10.5, {
		{"walk", 13.5, 10.5},
		{"turn", 0},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRotation(0)
	
	self:createEnemy(1, 3.5, 17, {
		{"walk", 3.5, 17},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRotation(270)
	
	self:createEnemy(1, 8.5, 17, {
		{"walk", 8.5, 17},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRotation(270)
	
	self:createEnemy(1, 13.5, 17, {
		{"walk", 13.5, 17},
		{"turn", 270},
		{"stay", -1},
	}):setNewWeapon("rifle"):setRotation(270)

	self:setExitArrow(8.25, 19)
	self:setExitCollider(6, 17.5, 1, 2)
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
	self:setMusic("levels/level_02_01_01")
	self:setTileSet("assets/gfx/imgs/levels/level_02_01_tileset.png")

    NAN = {0, 0}

    F01 = {7, 7}

    local floorMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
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

    local wallMap = {
        {W01, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W03},
        {W10, W07, W20, W20, W20, W20, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W09, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, W01, W03, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W16, W18, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W01, W03, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, W16, W18, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W06, W02, W02, W02, W02, W04, W06, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W04, W15},
        {W16, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W18},
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap, "Wall")
	
	self:setInvisibleWalls(-3, -3, 21, 26)
end

return level