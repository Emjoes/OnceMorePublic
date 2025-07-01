local Timer = require "libraries.hump.timer"

local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"
local SimpleAnimation = require "classes.helpers.simpleanimation"
local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"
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

function Player:update(camera, world, dt)
	if self:isAlive() then	
		self.x, self.y = self.collider:getPosition()
		
		if self.collider:enter("Enemy") then
			if options.video.shake == 1 then
				camera:shake(6, 0.25, options.video.fps)
			end
			
			am:play("assets/sfx/sounds/weapons/unarmed.wav")
			
			if settings.GOD_MODE == 0 then
				return self:kill()
			else 
				local data = self.collider:getEnterCollisionData("Enemy")
				if data.collider.owner:isAlive() then
					data.collider.owner:kill()
				end
			end
		end
	
		local moveX, moveY = 0, 0
		
		if love.keyboard.isDown(options.controls.up) then moveY = moveY - 1 end
		if love.keyboard.isDown(options.controls.down) then moveY = moveY + 1 end
		if love.keyboard.isDown(options.controls.left) then moveX = moveX - 1 end
		if love.keyboard.isDown(options.controls.right) then moveX = moveX + 1 end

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
		
		self:checkWeapon(dt)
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
			self.width / 2, self.height / 2
		)

		camera:detach()
	end
end

function Player:checkWeapon(dt)
	if self.weapon then
		self.weapon:update(dt)
		
		if not self.weapon:checkWall(world) then
			self:setBodyType(self.weapon.name)
		else
			self:setBodyType("unarmed")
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
	self.bodyPos = settings.BODY_POSES[body] or settings.BODY_POSES.pistol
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

function Player:drawAmmo()
	if self.weapon then
		local row = (wm.weaponIcons[self.weapon.name] or wm.weaponIcons.pistol)[1]
		local col = (wm.weaponIcons[self.weapon.name] or wm.weaponIcons.pistol)[2]
		
		if wm.weaponSheet.tiles[row] == nil or wm.weaponSheet.tiles[row][col] == nil then
			row = 1
			col = 1
		end

		local screenW, screenH = love.graphics.getDimensions()

		local text = string.format("%d/%d", self.weapon.ammo, self.weapon.maxAmmo)
		local font = love.graphics.getFont()
		local textW = font:getWidth(text)
		local textH = font:getHeight()
		
		local bounds = hf.getQuadBounds(wm.weaponSheet.imageData, wm.weaponSheet.tiles[row][col])
		
		local scale = self.scale * settings.ZOOM / 1.5
		
		love.graphics.draw(
			wm.weaponSheet.image, 
			wm.weaponSheet.tiles[row][col], 
			settings.WEAPON_ICON_PADDING[1], screenH - settings.WEAPON_ICON_PADDING[2],
			0,
			scale, scale,
			0, self.height
		)

		hf.drawOutlineText(
			text,
			settings.WEAPON_ICON_PADDING[1] + settings.WEAPON_TEXT_PADDING + bounds.width * scale, 
			screenH - settings.WEAPON_ICON_PADDING[2] - textH / 2 - bounds.height * scale / 2,
			3
		)
	end
end

function Player:drawRestartText(fonts)
	local restartKey = options.controls.restart
	local text = string.upper(string.format("Press %s to restart", restartKey))
	
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(fonts.pixel32)
	
	local font = love.graphics.getFont()
	local textW = font:getWidth(text)
	local textH = font:getHeight()

	local screenW, screenH = love.graphics.getDimensions()
	local padding = 16

	hf.drawOutlineText(
		text,
		settings.WEAPON_ICON_PADDING[1],
		screenH - textH - settings.WEAPON_ICON_PADDING[2],
		3
	)
	
	love.graphics.setFont(prevFont)
end

function Player:mousepressed(x, y, button, params)
	if self:isAlive() then
		if button == 1 then
			if self:isAlive() and self.weapon and self.weapon.isAutomatic == false then
				self:tryShoot(params.camera, params.world)
			end
		elseif button == 2 then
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

			if closestWeapon then
				closestWeapon:pick(self)
			elseif self.weapon then
				self.weapon:drop()
				self:setWeapon(nil)
			end
		end
	end
end

function Player:kill()
	self.collider:destroy()
	if self.weapon then
		self.weapon:drop()
	end
end

function Player:isAlive()
	return not self.collider:isDestroyed()
end

function Player:isKilled()
	return self.collider:isDestroyed()
end

return Player