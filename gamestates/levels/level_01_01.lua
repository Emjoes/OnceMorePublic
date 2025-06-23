local level = require "classes.levelmanager"
local Gamestate = require "libraries.hump.gamestate"

function level:load()
	self.nextState = self.params.gamestates.scene_01_01

	NAN = {0, 0}
	
	F01 = {4, 4}
	F02 = {7, 8}
	F03 = {7, 9}
	F04 = {8, 8}
	F05 = {8, 9}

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
        {NAN, F01, F01, F01, F01, F01, F01, F01, F01, F05, F05, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F02, F02, F03, F03, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F04, F04, F04, F04, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
        {NAN, F01, F01, F01, F01, F01, F01, F04, F04, F04, F04, F01, F01, F01, F01, F01, F01, F01, F01, F01, NAN},
		{NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }
	
	W01 = {1, 3}
	W02 = {1, 4}
	W03 = {1, 5}
	W04 = {4, 1}
	W05 = {3, 3}
	W06 = {7, 4}
	W07 = {3, 5}
	W08 = {4, 7}
	W09 = {2, 5}
	W10 = {2, 3}
	W11 = {5, 1}
	W12 = {5, 7}
	W13 = {2, 4}
	W14 = {3, 4}
	W15 = {4, 2}
	W16 = {4, 3}
	W17 = {6, 4}
	W18 = {5, 4}
	W19 = {4, 6}
	W20 = {4, 5}
	
	local wallHitboxes = {
		[self:tk(W01)] = function(x, y) return { { x = x + 13, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W02)] = function(x, y) return { { x = x, y = y + 13, w = 16, h = 3 } } end,
		[self:tk(W03)] = function(x, y) return { { x = x, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W04)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 16 } } end,
		[self:tk(W05)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x + 3, y = y, w = 13, h = 3 } } end,
		[self:tk(W06)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 } } end,
		[self:tk(W07)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 }, { x = x + 13, y = y + 3, w = 3, h = 13 } } end,
		[self:tk(W08)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 } } end,
		[self:tk(W09)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x + 3, y = y + 13, w = 13, h = 3 } } end,
		[self:tk(W10)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 16 }, { x = x, y = y + 13, w = 13, h = 3 } } end,
		[self:tk(W11)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 3 } } end,
		[self:tk(W12)] = function(x, y) return { { x = x, y = y, w = 3, h = 3 } } end,
		[self:tk(W13)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x + 13, y = y, w = 3, h = 16 }, { x = x + 3, y = y, w = 10, h = 3 } } end,
		[self:tk(W14)] = function(x, y) return { { x = x, y = y, w = 3, h = 3 }, { x = x + 13, y = y, w = 3, h = 3 } } end,
		[self:tk(W15)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 }, { x = x, y = y + 13, w = 16, h = 3 }, { x = x, y = y + 3, w = 3, h = 10 } } end,
		[self:tk(W16)] = function(x, y) return { { x = x, y = y, w = 3, h = 3 }, { x = x, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W17)] = function(x, y) return { { x = x, y = y, w = 3, h = 16 }, { x = x + 13, y = y, w = 3, h = 16 }, { x = x + 3, y = y + 13, w = 10, h = 3 } } end,
		[self:tk(W18)] = function(x, y) return { { x = x, y = y + 13, w = 3, h = 3 }, { x = x + 13, y = y + 13, w = 3, h = 3 } } end,
		[self:tk(W19)] = function(x, y) return { { x = x, y = y, w = 16, h = 3 }, { x = x, y = y + 13, w = 16, h = 3 }, { x = x + 13, y = y + 3, w = 3, h = 10 } } end,
		[self:tk(W20)] = function(x, y) return { { x = x + 13, y = y, w = 3, h = 3 }, { x = x + 13, y = y + 13, w = 3, h = 3 } } end,
	}
	
	local wallMap = {
        {W01, W02, W02, NAN, NAN, W02, W02, W02, NAN, NAN, W02, W02, NAN, NAN, NAN, W02, W02, NAN, NAN, W02, W03},
        {W04, W05, W06, NAN, NAN, W06, W07, W05, NAN, NAN, W07, W05, NAN, NAN, NAN, W06, W06, NAN, NAN, W07, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, W04, W09, W02, W02, W02, W02, W03, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, W11, W06, W06, W06, W06, W07, W08, NAN, NAN, NAN, NAN},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W09, W02, W02, W02, W02, W10, W09, W02, W02, W02, NAN, W02, W02, W02, W10, W09, W02, W02, W10, W08},
        {W04, W05, W06, W06, W06, W06, W07, W05, W06, W06, W06, NAN, W06, W06, W06, W07, W05, W06, W06, W07, W08},
        {W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, NAN, NAN, W01, W02, W02, W02, W02, W10, W08, NAN, NAN, W04, W08},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, W01, W02, W10, W05, W06, W06, W06, W07, W08, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, W04, W08, W04, W05, W07, W08, NAN, NAN, NAN, W04, W08, NAN, NAN, NAN, NAN},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, W04, W08, W04, W08, NAN, NAN, NAN, W04, W08, NAN, NAN, W04, W08},
        {W04, W08, NAN, NAN, NAN, NAN, W04, W08, W11, W12, W04, W08, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W04, W08},
        {W04, W09, W02, NAN, NAN, W02, W10, W09, NAN, NAN, W10, W09, NAN, NAN, NAN, W10, W09, NAN, NAN, W10, W08},
        {W11, W06, W06, NAN, NAN, W06, W06, W06, NAN, NAN, W06, W06, NAN, NAN, NAN, W06, W06, NAN, NAN, W06, W12},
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
	
	local glassHitboxes = {
		[self:tk(G09)] = function(x, y) return { { x = x + 14, y = y, w = 2, h = 16 } } end,
		[self:tk(G10)] = function(x, y) return { { x = x, y = y, w = 2, h = 16 } } end,
		[self:tk(G11)] = function(x, y) return { { x = x, y = y + 14, w = 16, h = 2 } } end,
		[self:tk(G12)] = function(x, y) return { { x = x, y = y, w = 16, h = 2 } } end,
	}
	
	local glassMap = {
		{NAN, NAN, G05, G11, G11, G07, NAN, G05, G11, G11, G07, G05, G11, G11, G11, G07, G05, G11, G11, G07, NAN},
        {NAN, NAN, G06, G12, G12, G08, NAN, G06, G12, G12, G08, G06, G12, G12, G12, G08, G06, G12, G12, G08, NAN},
        {G01, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, G02},
        {G09, G10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, G10},
        {G09, G10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, G10},
        {G03, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, G04},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {G01, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, G02},
        {G09, G10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, G10},
        {G09, G10, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G09, G10},
        {G03, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, G04},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
		{NAN, NAN, G05, G11, G11, G07, NAN, G05, G11, G11, G07, G05, G11, G11, G11, G07, G05, G11, G11, G07, NAN},
        {NAN, NAN, G06, G12, G12, G08, NAN, G06, G12, G12, G08, G06, G12, G12, G12, G08, G06, G12, G12, G08, NAN},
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
	
	local doorMap = {
		{NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D03, NAN, D05, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, D08, NAN, D10, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D01, D02, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, D11, D12, NAN, NAN, NAN, NAN},
		{NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }
	
    self:setTileSet("assets/levels/level_01.png")

    self:addToLayer(self.downLayers, floorMap)
    self:addToLayer(self.upLayers, wallMap, wallHitboxes, "Wall")
    self:addToLayer(self.upLayers, glassMap, glassHitboxes, "Glass")
    self:addToLayer(self.upLayers, doorMap)
	
	self:setPlayer(2, 2)
	
	self:setEnemy(1, 6, 8, {
		{"walk", 2, 8},
		{"walk", 2, 9},
		{"stay", 0.5},
		{"turn", 0},
		{"stay", 5},
		{"walk", 2, 10},
		{"walk", 5, 10},
		{"walk", 5, 15},
		{"walk", 6, 15},
		{"walk", 6, 11.5},
		{"stay", 0.5},
		{"turn", 180},
		{"stay", 5},
		{"walk", 6, 8},
	})
	self:setEnemy(1, 2.5, 12, {
		{"walk", 2.5, 18},
		{"walk", 6, 18},
		{"stay", 1},
		{"turn", 90},
		{"stay", 1},
		{"turn", 270},
		{"stay", 2},
		{"walk", 2.5, 18},
		{"walk", 2.5, 12},
		{"stay", 1},
		{"turn", 0},
		{"stay", 1},
		{"turn", 180},
		{"stay", 2},
	})
	
	self:createDoor(D06, 2, 6)
	self:createDoor(D06, 2, 10)
	self:createDoor(D04, 6, 10)
	self:createDoor(D06, 8, 6)
	self:createDoor(D06, 5, 15)
	self:createDoor(D06, 8, 15)
	self:createDoor(D06, 13, 15)
	
	self:setExitPos(12.25, 10.5)
	self:setExitCollider(10.5, 8, 2, 1)
	
	self.params.player:setWeapon(self.params.wm:createWeapon("pistol"))
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	self:defaultUpdate(dt)
	
    if #self.enemies == 0 and self.params.player.collider:enter("Exit") then
		Gamestate.switch(self.nextState:new(), self.params)
	end
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function level:leave()
	self:defaultLeave()
end

return level