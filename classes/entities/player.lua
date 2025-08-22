local Timer = require "libraries.hump.timer"

local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"
local SimpleAnimation = require "classes.helpers.simpleanimation"
local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"
local cm = require "classes.managers.corpsemanager"
local pm = require "classes.managers.perkmanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local Player = {}
Player.__index = Player

function Player:new(world, x, y)
    local self = setmetatable({}, Player)
	
    self.width = 64
    self.height = 64
	
	self.scale = 0.75
	
	self.frameDurationWalk = 0.04
	
	self.name = "Player"
	self.number = "player_01"
	self.imagesPath = "assets/gfx/imgs/entities/players/"
    
	self.legsAnimation = SimpleAnimation:new(self.imagesPath .. self.number .. "_legs.png", self.frameDurationWalk, self.width, self.height)
    self.bodySheet = TileSheet:new(self.imagesPath .. self.number .. "_bodies.png", self.width, self.height)
	
	self:setBodyType("unarmed")

    self.tileWidth = 16
    self.tileHeight = 16
    self.x = x
    self.y = y
    self.rotation = 0
    self.legsRotation = 0

    self.collider = world:newCircleCollider(self.x, self.y, settings.PLAYER_HITBOX_RADIUS)
    self.collider:setCollisionClass(self.name)
    self.collider:setFixedRotation(true)
    self.collider:setType("dynamic")
    self.collider:setMass(0.3)
    self.collider:setGravityScale(0)
	self.collider.owner = self

    self.weapon = nil

    return self
end

function Player:update(camera, world, state, start, dt)
	if self:isAlive() then	
		self.x, self.y = self.collider:getPosition()
		
		if self.manualTarget then
			return self:manualMoving(dt)
		end
	
		if state == "level" then
			local moveX, moveY = 0, 0
			
			if not start then
				if love.keyboard.isDown(options.controls.up) then moveY = moveY - 1 end
				if love.keyboard.isDown(options.controls.down) then moveY = moveY + 1 end
				if love.keyboard.isDown(options.controls.left) then moveX = moveX - 1 end
				if love.keyboard.isDown(options.controls.right) then moveX = moveX + 1 end
			end
			
			self.collider:setType(moveX == 0 and moveY == 0 and "static" or "dynamic")

			local length = math.sqrt(moveX * moveX + moveY * moveY)
			local isMoving = length > 0

			if isMoving then
				self.legsAnimation.frameDuration = self.frameDurationWalk
				moveX = moveX / length
				moveY = moveY / length
				self.legsRotation = math.atan2(moveY, moveX) + math.pi / 2
				self.legsAnimation:update(dt)
			else
				self.legsAnimation.currentFrame = 1
				self.legsAnimation.timer = 0
			end

			local speed = settings.PLAYER_WALK_SPEED
			local vx, vy = moveX * speed, moveY * speed
			self.collider:setLinearVelocity(vx, vy)

			local mx, my = love.mouse.getPosition()
			local worldX, worldY = camera:toWorldCoords(mx, my)
			self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2
		end
			
		self:checkWeapon(dt, state)
	end
end

function Player:drawLegs(camera)
	if self:isAlive() then
		camera:attach()

		love.graphics.draw(
			self.legsAnimation.sheet.image,
			self.legsAnimation.frames[self.legsAnimation.currentFrame],
			self.x + (self.mx or 0), self.y + (self.my or 0),
			self.legsRotation,
			self.scale, self.scale,
			self.width / 2, self.height / 2
		)

		camera:detach()
	end
end

function Player:drawBody(camera)
	if self:isAlive() then
		camera:attach()
		
		love.graphics.draw(
			self.bodySheet.image,
			self.bodySheet.tiles[self.bodyPos[1]][self.bodyPos[2]],
			self.x + (self.mx or 0), self.y + (self.my or 0),
			self.rotation,
			self.scale, self.scale,
			self.width / 2 - (self.bodyPos[3] or 0), self.height / 2 - (self.bodyPos[4] or 0)
		)

		camera:detach()
	end
end

function Player:checkWeapon(dt, state)
	if self.weapon then
		self.weapon:update(dt)
		
		if state == "level" then
			if not self.weapon:checkWall(world) then
				self:setBodyType(self.weapon.name)
			else
				self:setBodyType("unarmed")
			end
		end
	end
end

function Player:setWeapon(weapon)
	self.weapon = weapon
	if weapon == nil then
		self:setBodyType("unarmed")
	else
		weapon.owner = self
		self:setBodyType(weapon.name)
	end
end

function Player:setNewWeapon(name)
	if name == nil then
		self:setWeapon(nil)
	else
		self:setWeapon(wm:createWeapon(name, self))
	end
end

function Player:setBodyType(body)
	if body == "weapon" and self.weapon then
		self.bodyPos = settings.BODY_POSES[self.weapon.name]
	else
		self.bodyPos = settings.BODY_POSES[body] or settings.BODY_POSES.pistol
	end
	return self
end

function Player:startShake(line, freq, scale)
	self.mx, self.my = 0, 0
	if line == "x" then
		self.mx = scale or 1
	else
		self.my = scale or 1
	end
	
	self.shakeTimer = Timer.every(freq or 0.1, function()
		self.mx = -self.mx
		self.my = -self.my
	end)
end

function Player:stopShake()
	if self.shakeTimer then
		Timer.cancel(self.shakeTimer)
		self.mx = 0
		self.my = 0
	end
end

function Player:tryShoot(camera, world)
	if self.weapon then
		self.weapon:tryShoot(camera, world)
	end
end

function Player:shoot(camera, world)
	if self.weapon then
		self.weapon:shoot(camera, world)
	end
end

function Player:drawHud(gm)
	if self:isAlive() then
		if self.weapon then
			local row = (wm.weaponIcons[self.weapon.name] or wm.weaponIcons.pistol)[1]
			local col = (wm.weaponIcons[self.weapon.name] or wm.weaponIcons.pistol)[2]
			
			if wm.weaponSheet.tiles[row] == nil or wm.weaponSheet.tiles[row][col] == nil then
				row = 1
				col = 1
			end

			local screenW, screenH = canvas:getDimensions()

			local text = string.format("%d/%d", self.weapon.ammo, self.weapon.maxAmmo)
			local font = love.graphics.getFont()
			local textW = font:getWidth(text)
			local textH = font:getHeight()
			
			local bounds = hf.getQuadBounds(wm.weaponSheet.imageData, wm.weaponSheet.tiles[row][col])
			local qx, qy, qw, qh = wm.weaponSheet.tiles[row][col]:getViewport()
			
			local scale = settings.WEAPON_DRAW_SCALE
			
			love.graphics.draw(
				wm.weaponSheet.image, 
				wm.weaponSheet.tiles[row][col], 
				settings.WEAPON_ICON_PADDING[1] - bounds.x * scale + qw / 2 * scale,
				screenH - settings.WEAPON_ICON_PADDING[2] * 2 - textH - (qh + bounds.height) * scale / 2 + qh / 2 * scale,
				math.rad((wm.weaponIcons[self.weapon.name] or wm.weaponIcons.pistol)[3] or 0),
				scale, scale,
				qw / 2, qh / 2
			)
			
			if self.weapon.maxAmmo ~= -1 then
				hf.drawOutlineText(
					text,
					settings.WEAPON_ICON_PADDING[1], 
					screenH - settings.WEAPON_ICON_PADDING[2] - textH,
					3
				)
			end
		end
		
		if gm.selectedStartPerk then
			local perkName = settings.LEVEL_PERKS[gm.selectedStartPerk][1]
			local row = pm.perkIcons[perkName][1]
			local col = pm.perkIcons[perkName][2]
			
			if pm.perkSheet.tiles[row] == nil or pm.perkSheet.tiles[row][col] == nil then
				row = 1
				col = 1
			end
			
			local bounds = hf.getQuadBounds(pm.perkSheet.imageData, pm.perkSheet.tiles[row][col])
			local qx, qy, qw, qh = wm.weaponSheet.tiles[row][col]:getViewport()
			
			local scale = settings.WEAPON_DRAW_SCALE
			
			love.graphics.draw(
				pm.perkSheet.image, 
				pm.perkSheet.tiles[row][col], 
				settings.WEAPON_ICON_PADDING[1] - bounds.x * scale + qw / 2 * scale,
				settings.WEAPON_ICON_PADDING[2] - bounds.y * scale + qh / 2 * scale,
				0,
				scale, scale,
				qw / 2, qh / 2
			)
		end
	end
end

function Player:drawCornerText(text, fonts)
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(fonts.pixel32)
	
	local font = love.graphics.getFont()
	local textW = font:getWidth(text)
	local textH = font:getHeight()

	local screenW, screenH = canvas:getDimensions()
	local padding = 16

	hf.drawOutlineText(
		text,
		screenW - textW - settings.WEAPON_ICON_PADDING[1],
		screenH - textH - settings.WEAPON_ICON_PADDING[2],
		3
	)
	
	love.graphics.setFont(prevFont)
end

function Player:mousepressed(x, y, button, gm)
	if self:isAlive() then
		if button == 1 then
			if self.weapon and self.weapon.maxAmmo == -1 then
				self.weapon:throw(self.rotation - math.pi / 2)
				self:setWeapon(nil)
				return
			end
		
			if self.weapon and self.weapon.isAutomatic == false then
				self:tryShoot(gm.params.camera, gm.params.world)
			end
		elseif button == 2 then
			local closestWeapon = self:findClosestWeapon()

			if closestWeapon then
				closestWeapon:pick(self)
				
				if self.weapon.name == "pistol" 
						and gm.selectedStartPerk 
						and settings.LEVEL_PERKS[gm.selectedStartPerk][1] == "pistol_silent" then
					
					gm:playSound("perks/pistol_silent")
					local ammo = self.weapon.ammo
					self.weapon = wm:createWeapon("pistol_silent", self)
					self.weapon.ammo = math.max(1, ammo)
				end
			elseif self.weapon then
				self.weapon:drop()
				self:setWeapon(nil)
			end
		end
	end
end

function Player:findClosestWeapon()
	local closestWeapon = nil
	local minDistSq = math.huge
	local pickRadius = settings.PLAYER_PICK_WEAPON_RADIUS 

	for _, weapon in ipairs(wm.droppedWeapons) do
		if weapon.dropX and weapon.dropY then
			local dx = self.x - weapon.dropX
			local dy = self.y - weapon.dropY
			local distSq = dx * dx + dy * dy

			if distSq < pickRadius * pickRadius and distSq < minDistSq then
				minDistSq = distSq
				closestWeapon = weapon
			end
		end
	end
	
	return closestWeapon
end

function Player:kill(rotation)
	if self:isAlive() then
		cm:create(
			self.collider.world, "players/" .. self.number, 
			self.x, self.y, 
			rotation or (self.rotation + math.pi / 2)
		)
	
		self.collider:destroy()
		
		if self.weapon then
			self.weapon:drop()
		end
	end
end

function Player:isAlive()
	return not self.collider:isDestroyed()
end

function Player:isKilled()
	return self.collider:isDestroyed()
end

function Player:manualMove(r, c, speed, legsSpeed, wait)
	local tx = (c - 0.5) * self.tileWidth
	local ty = (r - 0.5) * self.tileHeight

	self.manualTarget = { x = tx, y = ty }
	self.manualSpeed = speed == "walk" and settings.PLAYER_WALK_SPEED or speed
	
	if legsSpeed then
		self.legsAnimation.frameDuration = legsSpeed
	end
	
	if wait then
		wait(function() return self.manualTarget == nil end)
	end
end

function Player:manualMoving(dt)
	self.collider:setType("dynamic")
	
	local dx = self.manualTarget.x - self.x
	local dy = self.manualTarget.y - self.y
	local distSq = dx * dx + dy * dy
	local dist = math.sqrt(distSq)

	if dist < 1 then
		self.collider:setPosition(self.manualTarget.x, self.manualTarget.y)
		self.manualTarget = nil
		self:stopMoving()
		self.legsAnimation.frameDuration = self.frameDurationWalk
	else
		local dirX, dirY = dx / dist, dy / dist
		self.collider:setLinearVelocity(dirX * self.manualSpeed, dirY * self.manualSpeed)
		self.legsRotation = math.atan2(dirY, dirX) + math.pi / 2
		self.legsAnimation:update(dt)
	end
	
	self.rotation = math.atan2(dy, dx) + math.pi / 2
end

function Player:setPosition(r, c)
    local x = (c - 0.5) * self.tileWidth
    local y = (r - 0.5) * self.tileHeight

    self.x = x
    self.y = y
	
	if self:isAlive() then
		self.collider:setPosition(x, y)
	end
	
	self:stopMoving()
end

function Player:stopMoving()
	if self:isAlive() then
		self.collider:setType("static")
		self.collider:setLinearVelocity(0, 0)
		self.legsAnimation.currentFrame = 1
	end
end

return Player