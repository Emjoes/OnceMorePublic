local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"

local Player = require "classes.entities.player"
local Enemy = require "classes.entities.enemy"
local Door = require "classes.entities.door"

local TileSheet = require "classes.helpers.tilesheet"
local TileLayer = require "classes.helpers.tilelayer"
local SimpleAnimation = require "classes.helpers.simpleanimation"
local SpriteSheet = require "classes.helpers.spritesheet"

local am = require "classes.managers.audiomanager"
local bm = require "classes.managers.bulletmanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

options.load()

local GameManager = {}
GameManager.__index = GameManager

function GameManager:new(state)
    local self = setmetatable({}, GameManager)
	
	self.state = state
	
	self:reset()
	
    return self
end

function GameManager:reset()
	self.exitArrow = SimpleAnimation:new("assets/gfx/imgs/hud/arrow_down.png", 0.075)
	
	self.downLayers = {}
	self.upLayers = {}
	self.enemies = {}
	self.doors = {}
	
	self.entities = {}
	self.linesActive = false
    self.linesAttaching = false
    self.linesDetaching = false
    self.linesTimer = 0
    self.linesHeight = 0
	
	self.timers = {}
end

function GameManager:defaultEnter(old_state, params)
	self.params = params
	self:load()
end

function GameManager:defaultUpdate(dt, params)
	if self.state == "level" then
		if self.player:isKilled() and love.keyboard.isDown(options.controls.restart) then
			return self:switchToRestart()
		end

		if love.mouse.isDown(1) then
			if self.player:isAlive() and self.player.weapon and self.player.weapon.isAutomatic then
				self.player:tryShoot(self.params.camera, self.params.world)
			end
		end

		for i = #self.enemies, 1, -1 do
			local enemy = self.enemies[i]
			if enemy:isKilled() then
				table.remove(self.enemies, i)
			else
				enemy:update(dt, self.player, self.params)
			end
		end

		if #self.enemies == 0 then
			self.exitArrow:update(dt)
			if self.player.collider:enter("Exit") then
				self.params.lastWeapon = self.player.weapon
				return self:switchToNextState()
			end
		end
		
		for _, door in ipairs(self.doors) do
			door:update(dt)
		end
		
		self.player:update(self.params.camera, self.params.world, dt)
		
		bm:update(dt)
		
		self.params.camera:update(dt)
		self.params.camera:follow(self.player.x, self.player.y)
		
		self.params.world:update(dt)
	elseif self.state == "scene" then
		self:updateLines(dt)
		
		local screenW, screenH = love.graphics.getDimensions()
		self.params.camera:update(dt)
		self.params.camera.x = screenW / (2 * settings.ZOOM)
		self.params.camera.y = screenH / (2 * settings.ZOOM)
		
		self.params.world:update(dt)
	end
end

function GameManager:defaultDraw(params)
	if self.state == "level" then
		self.params.effect(function()
			love.graphics.clear(settings.FILL_COLOR)
			
			self:drawDown(self.params.camera)
			
			wm:drawDroppedWeapons(self.params.camera)
			
			self.player:drawLegs(self.params.camera)
			
			self:drawEnemiesLegs(self.params.camera)
		
			self.player:drawBody(self.params.camera)
			
			self:drawEnemiesBodies(self.params.camera)
			
			bm:draw(self.params.camera)
			
			self:drawDoors(self.params.camera)
			
			self:drawUp(self.params.camera)
			
			self:drawExit(self.params.camera)
			
			self.player:drawAmmo()
			
			if self.player:isKilled() then
				self.player:drawRestartText(self.params.fonts)
			end
			
			self:debugdraw()
			
			self.params.camera:draw()
			
			self.params.cursor:draw()
		end)
	elseif self.state == "scene" then
		self.params.effect(function()
			love.graphics.clear(settings.FILL_COLOR)
			
			self:drawEntities(self.params.camera)
			
			self:drawLines()
			
			self:debugdraw()
			
			self.params.camera:draw()
		end)
	end
end

function GameManager:defaultMousepressed(x, y, button)
	if self.state == "level" then
		self.player:mousepressed(x, y, button, self.params)
	end
end

function GameManager:defaultKeypressed(key)
	if self.state == "scene" then
		if key == options.controls.skip then
			for _, timer in ipairs(self.timers) do
				self:cancelTimer(timer)
			end
			if self.nextState then
				return self:switchToNextState()
			end
			return self:switchToPrevState()
		end
	end
end

function GameManager:defaultLeave()
	if self.state == "level" then
		for _, layer in ipairs(self.downLayers) do
			layer:destroy()
		end
		for _, layer in ipairs(self.upLayers) do
			layer:destroy()
		end
		
		for _, enemy in ipairs(self.enemies) do
			if enemy.collider and enemy:isAlive() then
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
		
		bm:destroy()
		
		self.exitCollider:destroy()
		
		if self.player:isAlive() then
			self.player.collider:destroy()
		end
		
		wm.droppedWeapons = {}
	end
	
	self:reset()
end

function GameManager:switchToRestart()
	self:leave()
	Gamestate.push(self.params.gamestates.scene_restart, self.params)
end

function GameManager:buildPathMap(wallMap, wallHitboxes)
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

function GameManager:tk(coord)
    return string.format("%d_%d", coord[1], coord[2])
end

function GameManager:setTileSet(image)
	self.tileset = TileSheet:new(image)
end

function GameManager:setSpriteSet(path, tileW, tileH)
	self.spriteset = SpriteSheet:new(path, tileW, tileH)
end

function GameManager:createEntity(data, r, c)
	table.insert(self.entities, { name = data[1], def = data[2], r = 0, c = 0 })
	if r and c then
		self:moveEntity(data, r, c)
	end
end

function GameManager:moveEntity(data, r, c)
	for _, entity in ipairs(self.entities) do
		if entity.name == data[1] then
			entity.r = r
			entity.c = c
			break
		end
	end
end

function GameManager:drawEntities(camera)
	camera:attach()

	for _, entity in ipairs(self.entities) do
		self.spriteset:draw(entity.def, entity.r, entity.c)
	end
	
	camera:detach()
end

function GameManager:addToLayer(layer, map, hitboxes, class)
	if hitboxes then
		self:buildPathMap(map, hitboxes)
	end
	table.insert(layer, TileLayer:new(self.params.world, self.tileset, map, hitboxes, class))
end

function GameManager:createPlayer(r, c)
	self.player = Player:new(self.params.world)
	self.player.collider:setPosition(c * self.tileset.tileWidth, r * self.tileset.tileHeight)
	self.params.camera.x = c * self.tileset.tileWidth
	self.params.camera.y = r * self.tileset.tileHeight
	self.params.camera.target_x = c * self.tileset.tileWidth
	self.params.camera.target_y = r * self.tileset.tileHeight
end

function GameManager:setLastWeaponToPlayer()
	if self.params.lastWeapon then
		local weapon = wm:createWeapon(self.params.lastWeapon.name, self.player)
		weapon.ammo = self.params.lastWeapon.ammo
		self.player:setWeapon(weapon)
	end
end

function GameManager:createEnemy(image, r, c, behavior)
	local enemy = Enemy:new(self.params.world, image, r, c, self.pathMap, behavior)
	table.insert(self.enemies, enemy)
	return enemy
end

function GameManager:setExitPos(r, c)
	self.exitPos = {r, c}
end

function GameManager:setExitCollider(r, c, w, h)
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

function GameManager:createDoor(pos, r, c, direction)
	local quad = self.tileset.tiles[pos[1]][pos[2]]
    local imageData = self.tileset.imageData
    local tileWidth = self.tileset.tileWidth
    local tileHeight = self.tileset.tileHeight

    local door = Door:new(self.params.world, self.tileset, quad, r - 1, c - 1, direction)
    table.insert(self.doors, door)
end

function GameManager:drawDown(camera)
	camera:attach()
	
    for _, layer in ipairs(self.downLayers) do
        layer:draw()
    end
	
	camera:detach()
end

function GameManager:drawUp(camera)
	camera:attach()
	
    for _, layer in ipairs(self.upLayers) do
        layer:draw()
    end
	
	camera:detach()
end

function GameManager:drawEnemiesLegs(camera)
    for _, enemy in ipairs(self.enemies) do
        enemy:drawLegs(self.params.camera)
	end
end

function GameManager:drawEnemiesBodies(camera)
    for _, enemy in ipairs(self.enemies) do
        enemy:drawBody(self.params.camera)
	end
end

function GameManager:drawDoors(camera)
    for _, door in ipairs(self.doors) do
        door:draw(self.params.camera)
	end
end

function GameManager:drawExit(camera)
    if #self.enemies == 0 then
		camera:attach()
		
        self.exitArrow:draw(self.exitPos[1], self.exitPos[2])
		
		camera:detach()
	end
end

function GameManager:switchToNextState()
	Gamestate.switch(self.nextState, self.params) 
end

function GameManager:switchToPrevState()
	Gamestate.pop()
	Gamestate.current():enter(self, self.params)
end

function GameManager:debugdraw()
	self.params.world:draw(0.4, self.params.camera, settings.SHOW_HITBOX == 1, settings.SHOW_AREAS == 1)
	for _, enemy in ipairs(self.enemies) do
		if settings.SHOW_AREAS == 1 and self.player:isAlive() then
			enemy:drawVisionCone(self.params.camera)
		end
		if settings.SHOW_PATHFIND == 1 and enemy.debugRays then
			enemy:drawPathfind(self.params.camera)
		end
	end
end

function GameManager:attachLines(duration)
    if not self.linesActive and not self.linesAttaching then
        self.linesAttaching = true
        self.linesDetaching = false
        self.linesTimer = 0
        self.transitionDuration = duration ~= nil and duration or settings.SCENE_LINES_DURATION
    end
end

function GameManager:detachLines(duration)
    if self.linesActive and not self.linesDetaching then
        self.linesDetaching = true
        self.linesAttaching = false
        self.linesTimer = 0
        self.transitionDuration = duration ~= nil and duration or settings.SCENE_LINES_DURATION
    end
end

function GameManager:addTimer(timer)
	table.insert(self.timers, timer)
end

function GameManager:cancelTimer(timer)
	Timer.cancel(timer)
end

function GameManager:updateLines(dt)
	if self.linesAttaching then
        if self.transitionDuration == 0 then
            self.linesHeight = settings.SCENE_LINES_HEIGHT
            self.linesAttaching = false
            self.linesActive = true
        else
            self.linesTimer = self.linesTimer + dt
            local t = math.min(self.linesTimer / self.transitionDuration, 1)
            self.linesHeight = settings.SCENE_LINES_HEIGHT * t

            if t >= 1 then
                self.linesAttaching = false
                self.linesActive = true
            end
        end

    elseif self.linesDetaching then
        if self.transitionDuration == 0 then
            self.linesHeight = 0
            self.linesDetaching = false
            self.linesActive = false
        else
            self.linesTimer = self.linesTimer + dt
            local t = math.min(self.linesTimer / self.transitionDuration, 1)
            self.linesHeight = settings.SCENE_LINES_HEIGHT * (1 - t)

            if t >= 1 then
                self.linesDetaching = false
                self.linesActive = false
            end
        end
    end
end

function GameManager:drawLines()
	if self.linesHeight > 0 then
		love.graphics.setColor(0, 0, 0, 1)
		love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), self.linesHeight)
		love.graphics.rectangle("fill", 0, love.graphics.getHeight() - self.linesHeight, love.graphics.getWidth(), self.linesHeight)
		love.graphics.setColor(1, 1, 1, 1)
	end
end

function GameManager:setMusic(path)
	if not self.music then
		self.music = path
		am:play(path, true)
	end
end

return GameManager