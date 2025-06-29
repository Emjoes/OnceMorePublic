local TileSheet = require "classes.TileSheet"
local TileLayer = require "classes.TileLayer"
local SimpleAnimation = require "classes.SimpleAnimation"
local Player = require "entities.Player"
local Enemy = require "entities.Enemy"
local Door = require "classes.Door"
local Gamestate = require "libraries.hump.gamestate"
local settings = require "settings"
local options = require "options"

options.load()

local LevelManager = {}
LevelManager.__index = LevelManager

function LevelManager:new()
    local self = setmetatable({}, LevelManager)
	
	self.exitArrow = SimpleAnimation:new("assets/hud/arrow_down.png", 0.075)
	
	self:reset()
	
    return self
end

function LevelManager:reset()
	self.downLayers = {}
	self.upLayers = {}
	self.enemies = {}
	self.doors = {}
	
	self.exitArrow:reset()
end

function LevelManager:switchToRestart()
	self:leave()
	Gamestate.push(self.params.gamestates.scene_restart, self.params)
end

function LevelManager:buildPathMap(wallMap, wallHitboxes)
	local rows = #wallMap
	local cols = #wallMap[1]
	local tileSize = self.tileset.tileWidth

	local function isBlocked(hitboxes, side)
		for _, box in ipairs(hitboxes) do
			if side == "left" and box.x == 0 and box.h == 16 then
				return true
			elseif side == "right" and box.x + box.w == 16 and box.h == 16 then
				return true
			elseif side == "top" and box.y == 0 and box.w == 16 then
				return true
			elseif side == "bottom" and box.y + box.h == 16 and box.w == 16 then
				return true
			end
		end
		return false
	end

	self.pathMap = self.pathMap or {}

	for row = 1, rows do
		self.pathMap[row] = self.pathMap[row] or {}
		for col = 1, cols do
			local tile = wallMap[row][col]
			local key = self:tk(tile or {})

			local hitboxes = wallHitboxes[key] and wallHitboxes[key](0, 0) or {}

			local leftBlocked = isBlocked(hitboxes, "left")
			local rightBlocked = isBlocked(hitboxes, "right")
			local topBlocked = isBlocked(hitboxes, "top")
			local bottomBlocked = isBlocked(hitboxes, "bottom")

			local prev = self.pathMap[row][col] or {
				up = true,
				down = true,
				left = true,
				right = true,
			}

			self.pathMap[row][col] = {
				up = prev.up and not topBlocked,
				down = prev.down and not bottomBlocked,
				left = prev.left and not leftBlocked,
				right = prev.right and not rightBlocked,
			}
		end
	end
end

function LevelManager:tk(coord)
    return string.format("%d_%d", coord[1], coord[2])
end

function LevelManager:setTileSet(image)
	self.tileset = TileSheet:new(image)
end

function LevelManager:addToLayer(layer, map, hitboxes, class)
	if hitboxes then
		self:buildPathMap(map, hitboxes)
	end
	table.insert(layer, TileLayer:new(self.params.world, self.tileset, map, hitboxes, class))
end

function LevelManager:createPlayer(r, c)
	self.player = Player:new(self.params.world)
	self.player.collider:setPosition(c * self.tileset.tileWidth, r * self.tileset.tileHeight)
	self.params.camera.x = c * self.tileset.tileWidth
	self.params.camera.y = r * self.tileset.tileHeight
	self.params.camera.target_x = c * self.tileset.tileWidth
	self.params.camera.target_y = r * self.tileset.tileHeight
end

function LevelManager:setLastWeaponToPlayer()
	if self.params.lastWeapon then
		local weapon = self.params.wm:createWeapon(self.params.lastWeapon.name)
		weapon.ammo = self.params.lastWeapon.ammo
		self.player:setWeapon(weapon)
	end
end

function LevelManager:createEnemy(image, r, c, behavior)
	local enemy = Enemy:new(self.params.world, image, r, c, self.pathMap, behavior)
	table.insert(self.enemies, enemy)
end

function LevelManager:setExitPos(r, c)
	self.exitPos = {r, c}
end

function LevelManager:setExitCollider(r, c, w, h)
	local tileW = self.tileset.tileWidth
	local tileH = self.tileset.tileHeight
	local world = self.params.world

	local x = c * tileW + w * tileW / 2
	local y = r * tileH + h * tileH / 2

	local collider = world:newRectangleCollider(x, y, w * tileW, h * tileH)
	collider:setType("static")
	collider:setFriction(0)
	collider:setCollisionClass("Exit")

	self.exitCollider = collider
end

function LevelManager:createDoor(pos, r, c, direction)
	local quad = self.tileset.tiles[pos[1]][pos[2]]
    local imageData = self.tileset.imageData
    local tileWidth = self.tileset.tileWidth
    local tileHeight = self.tileset.tileHeight

    local door = Door:new(self.params.world, self.tileset, quad, r - 1, c - 1, direction)
    table.insert(self.doors, door)
end

function LevelManager:drawDown(camera)
	camera:attach()
	
    for _, layer in ipairs(self.downLayers) do
        layer:draw()
    end
	
	camera:detach()
end

function LevelManager:drawUp(camera)
	camera:attach()
	
    for _, layer in ipairs(self.upLayers) do
        layer:draw()
    end
	
	camera:detach()
end

function LevelManager:drawEnemies(camera)
    for _, enemy in ipairs(self.enemies) do
        enemy:draw(self.params.camera)
	end
end

function LevelManager:drawDoors(camera)
    for _, door in ipairs(self.doors) do
        door:draw(self.params.camera)
	end
end

function LevelManager:drawExit(camera)
    if #self.enemies == 0 then
		camera:attach()
		
        self.exitArrow:draw(self.exitPos[1], self.exitPos[2])
		
		camera:detach()
	end
end

function LevelManager:switchToNextState()
	Gamestate.switch(self.nextState, self.params) 
end

function LevelManager:debugdraw()
	self.params.world:draw(0.4, self.params.camera, settings.SHOW_HITBOX == 1, settings.SHOW_AREAS == 1)
	for _, enemy in ipairs(self.enemies) do
		if settings.SHOW_AREAS == 1 then
			enemy:drawVisionCone(self.params.camera)
		end
		if settings.SHOW_PATHFIND == 1 and enemy.debugRays then
			enemy:drawPathfind(self.params.camera)
		end
	end
end

function LevelManager:defaultEnter(old_state, params)
	self.params = params
	self:load()
end

function LevelManager:defaultUpdate(dt, params)
	if self.player.collider:isDestroyed() and love.keyboard.isDown(options.controls.restart) then
		return self:switchToRestart()
	end

	if love.mouse.isDown(1) then
		if not self.player.collider:isDestroyed() and self.player.weapon and self.player.weapon.isAutomatic then
			self.player:tryShoot(self.params.camera, self.params.bm, self.params.world)
		end
    end

	for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        if enemy.collider:isDestroyed() then
            table.remove(self.enemies, i)
        else
            enemy:update(dt)
        end
    end

    if #self.enemies == 0 then
        self.exitArrow:update(dt)
		if self.player.collider:enter("Exit") then
			print("Saving last weapon")
			self.params.lastWeapon = self.player.weapon
			return self:switchToNextState()
		end
    end
	
	for _, door in ipairs(self.doors) do
		door:update(dt)
	end
	
    self.player:update(self.params.camera, self.params.world, dt)
	
	self.params.bm:update(dt)
	
	self.params.camera:update(dt)
    self.params.camera:follow(self.player.x, self.player.y)
	
    self.params.world:update(dt)
end

function LevelManager:defaultDraw(params)
	self.params.effect(function()
		love.graphics.clear(settings.FILL_COLOR)
		
		self:drawDown(self.params.camera)
	
		self.player:draw(self.params.camera)
		
		self:drawEnemies(self.params.camera)
		
		self.params.bm:draw(self.params.camera)
		
		self:drawDoors(self.params.camera)
		
		self:drawUp(self.params.camera)
		
		self:drawExit(self.params.camera)
		
		self.player:drawAmmo(self.params.wm)
		
		if self.player.collider:isDestroyed() then
			self.player:drawRestartText(self.params.fonts)
		end
		
		self:debugdraw()
		
		self.params.camera:draw()
		
		self.params.cursor:draw()
    end)
end

function LevelManager:defaultMousepressed(x, y, button)
    if button == 1 then
		if not self.player.collider:isDestroyed() and self.player.weapon and self.player.weapon.isAutomatic == false then
			self.player:tryShoot(self.params.camera, self.params.bm, self.params.world)
		end
    end
end

function LevelManager:defaultLeave()
    for _, layer in ipairs(self.downLayers) do
		layer:destroy()
    end
    for _, layer in ipairs(self.upLayers) do
		layer:destroy()
    end
	
    for _, enemy in ipairs(self.enemies) do
        if enemy.collider and not enemy.collider:isDestroyed() then
            enemy.collider:destroy()
        end
    end
	
	for _, door in ipairs(self.doors) do
		self.params.world:removeJoint(door.joint)
        if door.collider and not door.collider:isDestroyed() then
            door.collider:destroy()
        end
        if door.anchor and not door.anchor:isDestroyed() then
            door.anchor:destroy()
        end
    end
	
	self.params.bm:destroy()
	
	self.exitCollider:destroy()
	
	if not self.player.collider:isDestroyed() then
		self.player.collider:destroy()
	end
	
	self:reset()
end

return LevelManager