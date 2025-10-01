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

    self.isDashing = false
    self.canDash = true

    self.trails = {}
    self.trailTimer = nil
    self.trailLife = settings.PLAYER_DASH_TRAIL_LIFE

    return self
end

function Player:update(camera, world, state, start, dt)
	if self:isAlive() then	
		self.x, self.y = self.collider:getPosition()
		
		if self.manualTarget then
			return self:manualMoving(dt)
		end

		for i = #self.trails, 1, -1 do
			local tr = self.trails[i]
			tr.age = tr.age + dt
			tr.alpha = 1 - (tr.age / tr.life)
			if tr.alpha <= 0 then
				hf.removeByIndex(self.trails, i)
			end
		end

		if self.isDashing then
			self:checkWeapon(dt, state, world, camera)
		
			local mx, my = love.mouse.getPosition()
			local worldX, worldY = camera:toWorldCoords(mx, my)
			
			if not self.fixedRotation then
				self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2
			end
			
			return
		end
	
		if state == "level" then
			local moveX, moveY = 0, 0
			
			if not start and not self.gm.cantMovePlayer then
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

			local speed = self:getSpeed()
			local vx, vy = moveX * speed, moveY * speed
			self.collider:setLinearVelocity(vx, vy)

			local mx, my = love.mouse.getPosition()
			local worldX, worldY = camera:toWorldCoords(mx, my)
			
			if not self.fixedRotation then
				self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2
			end
		end
			
		self:checkWeapon(dt, state, world, camera)
	end
end

function Player:drawLegs(camera)
	if self:isAlive() and not self.hide then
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

function Player:drawTrails(camera)
	if #self.trails == 0 then return end
	if not self.bodyPos then return end

	camera:attach()
	
	for i = 1, #self.trails do
		local tr = self.trails[i]
		if tr.alpha and tr.alpha > 0 then
			love.graphics.setColor(1, 1, 1, tr.alpha)
			love.graphics.draw(
				self.bodySheet.image,
				self.bodySheet.tiles[settings.BODY_POSES.unarmed[1]][settings.BODY_POSES.unarmed[2]],
				tr.x, tr.y,
				tr.rot,
				self.scale, self.scale,
				self.width / 2, self.height / 2
			)
		end
	end
	
	love.graphics.setColor(1, 1, 1, 1)
	
	camera:detach()
end

function Player:drawBody(camera)
	if self:isAlive() and not self.hide then
		self:drawTrails(camera)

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

function Player:drawSniperLine(camera)
	if self.weapon and self.weapon.name == "rifle_sniper" 
			and self.weapon.hitX and self.weapon.hitY
			and self.weapon.startX and self.weapon.startY then
		
		camera:attach()
		
		love.graphics.setLineWidth(1)
		love.graphics.setColor(1, 1, 0, 0.6)
		love.graphics.line(self.weapon.startX, self.weapon.startY, self.weapon.hitX, self.weapon.hitY)
		love.graphics.setColor(1, 1, 1, 1)
		
		camera:detach()
	end
end

function Player:checkWeapon(dt, state, world, camera)
	if self.weapon then
		self.weapon:update(dt, world, camera)
		
		if state == "level" then
			if self.isDashing then
				return self:setBodyType("unarmed")
			end
		
			if not self.weapon:checkWall(world) then
				self:setBodyType(self.weapon.name)
			else
				self:setBodyType("unarmed")
			end
		elseif state == "scene" and self._lastState == "level" then
			if self.weapon then
				self:setBodyType(self.weapon.name)
			else
				self:setBodyType("unarmed")
			end
		end
	end
	
	self._lastState = state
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
	if self.isDashing then return end
	if self.weapon then
		self.weapon:tryShoot(camera, world)
	end
end

function Player:shoot(camera, world)
	if self.isDashing then return end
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
			
			if not gm:isActivePerk() then
				love.graphics.setColor(1, 1, 1, 0.3)
			end
			
			love.graphics.draw(
				pm.perkSheet.image, 
				pm.perkSheet.tiles[row][col], 
				settings.WEAPON_ICON_PADDING[1] - bounds.x * scale + qw / 2 * scale,
				settings.WEAPON_ICON_PADDING[2] - bounds.y * scale + qh / 2 * scale,
				0,
				scale, scale,
				qw / 2, qh / 2
			)
			
			if not gm:isActivePerk() then
				love.graphics.setColor(1, 1, 1, 1)
			end
		end
		
		gm:drawScore()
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
		if button == 1 and not gm.cantShootPlayer then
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
				
				if options.game.aimOnPick == 1 then
					self.isAiming = closestWeapon.maxAmmo ~= -1
				end
			elseif self.weapon and not gm.cantDropWeapon then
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
	
	if not self.fixedRotation then
		self.rotation = math.atan2(dy, dx) + math.pi / 2
	end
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
	
	return self
end

function Player:stopMoving()
	if self:isAlive() then
		self.collider:setType("static")
		self.collider:setLinearVelocity(0, 0)
		self.legsAnimation.currentFrame = 1
	end
end

function Player:_spawnTrail()
	if not self.bodyPos then return end
	
	local maxTrails = settings.PLAYER_DASH_TRAIL_COUNT
	table.insert(self.trails, 1, { x = self.x, y = self.y, rot = self.rotation, age = 0, life = self.trailLife, alpha = 1 })
	
	while #self.trails > maxTrails do
		hf.removeByIndex(self.trails, #self.trails)
	end
end

function Player:tryDash()
	if not self:isAlive() then return false end
	if not self.canDash then return false end
	if self.isDashing then return false end

	local moving = love.keyboard.isDown(options.controls.up, options.controls.down, options.controls.left, options.controls.right)

	local vx, vy = 0, 0
	local dirX, dirY

	if moving then
		vx, vy = self.collider:getLinearVelocity()
		local speedSq = vx * vx + vy * vy
		
		if speedSq > 1e-4 then
			local len = math.sqrt(speedSq)
			dirX, dirY = vx / len, vy / len
		else
			dirX = math.cos(self.rotation - math.pi / 2)
			dirY = math.sin(self.rotation - math.pi / 2)
			
			local l = math.sqrt(dirX * dirX + dirY * dirY)
			if l > 0 then dirX, dirY = dirX / l, dirY / l end
		end
	else
		dirX = math.cos(self.rotation - math.pi / 2)
		dirY = math.sin(self.rotation - math.pi / 2)
		
		local l = math.sqrt(dirX * dirX + dirY * dirY)
		if l > 0 then dirX, dirY = dirX / l, dirY / l end
	end

	local dist = settings.PLAYER_DASH_DISTANCE
	local t = settings.PLAYER_DASH_TIME
	local desiredSpeed = dist / t
	
	self.collider:setType("dynamic")

	local mass = self.collider:getMass()

	local curVx, curVy = self.collider:getLinearVelocity()
	
	local impulseX = mass * (dirX * desiredSpeed - curVx)
	local impulseY = mass * (dirY * desiredSpeed - curVy)
	
	self.collider:applyLinearImpulse(impulseX, impulseY)

	self.isDashing = true
	self.canDash = false
	
	self.legsAnimation.currentFrame = 4
	self.legsRotation = self.rotation

	self:_spawnTrail()
	local trailCount = math.max(1, settings.PLAYER_DASH_TRAIL or 5)
	local interval = (t / trailCount)
	self.trailTimer = Timer.every(interval, function() self:_spawnTrail() end)

	Timer.after(t, function()
		if not self:isAlive() then return end
		
		self.isDashing = false
		if self.trailTimer then Timer.cancel(self.trailTimer); self.trailTimer = nil end
		if self.collider and not self.collider:isDestroyed() then
			self.collider:setLinearVelocity(0, 0)
		end
		
		local cd = settings.PLAYER_DASH_COOLDOWN
		Timer.after(cd, function() self.canDash = true end)
	end)
	
	return true
end

function Player:keypressed(key, scancode)
	if key == options.controls.perk then
		self:tryDash()
	end
end

function Player:setFixedRotation(fixed)
	self.fixedRotation = fixed

	return self
end

function Player:setRotation(rotation)
	self.rotation = math.rad(rotation)

	return self
end

function Player:createCorpse(rotation)
	cm:create(
		self.collider.world, "players/" .. self.number, 
		self.x, self.y, 
		math.rad(rotation - 90) or -90
	)
end

function Player:setHide(hide)
	self.hide = hide
end

function Player:getSpeed()
	local s = self.weapon and self.weapon.walkPercent and settings.GOD_MODE <= 1 and settings.PLAYER_WALK_SPEED * self.weapon.walkPercent / 100 or settings.PLAYER_WALK_SPEED
	
	if self.gm:isStairsCell(self.gm:toCell(self.x, self.y)) then
		s = s * (100 - settings.STAIRS_SPEED_PERCENT) / 100
	end
	
	return s
end

return Player