local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("level_02_02")
	self:setStart("level_02", settings.FILL_COLOR_NIGHT)
	self:setIdentity("level_02_01")
end

function level:script()
	self:setBlockSkipping(true)

	self:createLayout()
	
	player = self:createPlayer(10.5, -1.5)
	player.rotation = math.pi / 2

	self:setExitArrow(17.5, 48)
	self:setExitCollider(16.5, 44.5, 3, 1.5)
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
    F02 = {7, 8}
    F03 = {7, 9}
    F04 = {8, 10}
    F05 = {7, 10}
    F06 = {7, 11}
    F07 = {8, 11}
    F08 = {8, 9}
    F09 = {9, 9}
    F10 = {9, 10}
    F11 = {9, 11}
    F12 = {8, 8}
    F13 = {7, 13}
    F14 = {7, 14}
    F15 = {8, 14}
    F16 = {9, 13}
    F17 = {9, 14}
    F18 = {8, 12}
    F19 = {9, 12}
    F20 = {7, 12}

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

    local wallMap = {
        {W33, W21, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W21, W21, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W21, W21, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W21, W21, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W21, W21, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W21, W34},
        {W24, W37, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W38, W37, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W38, W37, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W38, W37, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W38, W37, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W38, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29},
        {W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W39, W40, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {W33, W34, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, W01, W02, NAN, W02, W02, NAN, W02, W03, W33, W34},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, W10, W07, NAN, W09, W07, NAN, W09, W15, W24, W29},
        {W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W24, W29, W10, W15, NAN, W10, W15, NAN, W10, W15, W24, W29},
        {W24, W36, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W35, W36, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W35, W36, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W35, W36, W34, NAN, NAN, NAN, NAN, NAN, NAN, W33, W35, W36, W42, W06, W02, W04, W06, W02, W04, W43, W35, W29},
        {W39, W32, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W32, W32, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W32, W32, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W32, W32, W40, NAN, NAN, NAN, NAN, NAN, NAN, W39, W32, W32, W41, W20, W20, W20, W20, W20, W20, W44, W32, W40},
    }

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap, "Wall")
end

return level