local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"
local SimpleAnimation = require "classes.helpers.simpleanimation"
local hf = require "classes.helpers.helpfunctions"

local WeaponManager = require "classes.managers.weaponmanager"
local am = require "classes.managers.audiomanager"

local settings = require "config.settings"
local options = require "config.options"

local Player = {}
Player.__index = Player

function Player:new(world, x, y)
    local self = setmetatable({}, Player)
	
	self.wm = WeaponManager:new()
	
    self.width = 64
    self.height = 64
	
	self.scale = 0.75
	
	self.frameDurationWalk = 0.04
	
	self.name = "Player"
	self.imagesPath = "assets/gfx/imgs/entities/players/"
    
	self.legsAnimation = SimpleAnimation:new(self.imagesPath .. "player_01_legs.png", self.frameDurationWalk, self.width, self.height)
    self.bodySheet = TileSheet:new(self.imagesPath .. "player_01_bodies.png", self.width, self.height)
	
	self.bodyPos = settings.BODY_POSES.unarmed

    self.x = 0
    self.y = 0
    self.rotation = 0
    self.legsRotation = 0

    self.collider = world:newCircleCollider(self.x, self.y, settings.PLAYER_HITBOX_RADIUS)
    self.collider:setCollisionClass(self.name)
    self.collider:setFixedRotation(true)
    self.collider:setType("dynamic")
    self.collider:setMass(0.3)
    self.collider:setGravityScale(0)

    self.weapon = nil

    return self
end

function Player:update(camera, world, dt)
	if not self.collider:isDestroyed() then	
		if self.collider:enter("Enemy") then
			if options.video.shake == 1 then
				camera:shake(6, 0.25, options.video.fps)
			end
			am:play("assets/sfx/sounds/weapons/unarmed.wav")
			return self.collider:destroy()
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

		self.x, self.y = self.collider:getPosition()

		local mx, my = love.mouse.getPosition()
		local worldX, worldY = camera:toWorldCoords(mx, my)
		self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2
		
		if self.weapon then
			self.weapon:update(dt)
			
			if not self.weapon:checkWall(self, world) then
				self.bodyPos = settings.BODY_POSES[self.weapon.name] or settings.BODY_POSES.pistol
			else
				self.bodyPos = settings.BODY_POSES.unarmed
			end
		end
	end
end

function Player:drawLegs(camera)
	if not self.collider:isDestroyed() then
		camera:attach()

		love.graphics.draw(
			self.legsAnimation.sheet.image,
			self.legsAnimation.frames[self.legsAnimation.currentFrame],
			self.x, self.y,
			self.legsRotation,
			self.scale, self.scale,
			self.width / 2, self.height / 2
		)

		camera:detach()
	end
end

function Player:drawBody(camera)
	if not self.collider:isDestroyed() then
		camera:attach()
		
		love.graphics.draw(
			self.bodySheet.image,
			self.bodySheet.tiles[self.bodyPos[1]][self.bodyPos[2]],
			self.x, self.y,
			self.rotation,
			self.scale, self.scale,
			self.width / 2, self.height / 2
		)

		camera:detach()
	end
end

function Player:setWeapon(weapon)
	self.weapon = weapon
	if weapon == nil then
		self.bodyPos = settings.BODY_POSES.unarmed
	else
		self.bodyPos = settings.BODY_POSES[weapon.name] or settings.BODY_POSES.pistol
	end
end

function Player:setNewWeapon(name)
	if name == nil then
		self:setWeapon(nil)
	else
		self:setWeapon(self.wm:createWeapon(name, "player_01"))
	end
end

function Player:tryShoot(camera, bm, world)
	if self.weapon then
		self.weapon:tryShoot(camera, bm, world, self)
		if self.weapon.ammo == 0 then
			self:setWeapon(nil)
		end
	end
end

function Player:drawAmmo(wm)
	if self.weapon then
		local i = 1
		for k, v in pairs(wm.weaponPresets) do
			if k == self.weapon.name then
				break
			end
			i = i + 1
		end
		
		local framesPerRow = #wm.weaponSheet.tiles[1]
		local frameIndex = i

		local row = math.floor((frameIndex - 1) / framesPerRow) + 1
		local col = (frameIndex - 1) % framesPerRow + 1
		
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
		screenW - textW - settings.WEAPON_ICON_PADDING[1],
		screenH - textH - settings.WEAPON_ICON_PADDING[2],
		3
	)
	
	love.graphics.setFont(prevFont)
end

return Player