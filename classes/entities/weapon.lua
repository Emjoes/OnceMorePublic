local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"
local bm = require "classes.managers.bulletmanager"
local scm = require "classes.managers.scoremanager"

local settings = require "config.settings"
local options = require "config.options"

local Weapon = {}
Weapon.__index = Weapon

function Weapon:new(name, fireDelay, isAutomatic, ammo, offsetX, offsetY, owner, wm)
    local self = setmetatable({}, Weapon)

    self.name = name
    self.fireDelay = fireDelay
    self.isAutomatic = isAutomatic
    self.ammo = ammo
	self.maxAmmo = ammo
	self.offsetX = offsetX or 0
	self.offsetY = offsetY or 0
	self.owner = owner
	self.wm = wm
	self.isThrown = false

    self.cooldown = 0

    self.isSpinning = false
    self.spinningUp = false
    self.spinTimer = 0
    self.lastRequestTime = 0
    self.spinUpTime = settings.MINIGUN_SPINUP
    self.spinDownTimer = 0
    self.requestThreshold = settings.MINIGUN_THRESHOLD
	self.requestTimer = 1e6
	self.requested = false
	self.lastFriendly = nil

    return self
end

function Weapon:requestFire(friendly)
    self.requested = true
    self.requestTimer = 0
    self.lastFriendly = friendly
end

function Weapon:setAmmo(ammo)
	self.ammo = ammo
	return self
end

function Weapon:update(dt, world, camera)
	if self.cooldown > 0 then
		self.cooldown = math.max(0, self.cooldown - dt)
	end

	if self.isThrown then
		self.throwAng = (self.throwAng + dt * 1000) % 360
	
		local nextX = self.dropX + self.throwVX * dt
		local nextY = self.dropY + self.throwVY * dt

		local hit = false
		local hitCol
		
		if self.dropX ~= nextX or self.dropY ~= nextY then
			world:rayCast(self.dropX, self.dropY, nextX, nextY, function(fixture)
				local collider = fixture:getUserData()
				local class = collider.collision_class
				
				if collider and (class == "Wall" or class == "Door" or class == "EnemyShoulder" or class == "Glass" and not collider.owner.broken) then
					hit = true
					hitCol = collider
					return 0
				end
				return 1
			end)
		end
		
		local dx, dy = self.dropX - camera.x, self.dropY - camera.y
		local dist = dx * dx + dy * dy
		
		if hit or dist > 1000 * 1000 then
			if hitCol then
				if hitCol.collision_class == "EnemyShoulder" then
					am:play("assets/sfx/sounds/weapons/knife.ogg")
					scm:add("kill", hitCol.owner)
					hitCol.owner.gm.slow:addBonusTime(hitCol.owner)
					hitCol.owner:kill(math.atan2(self.throwVY, self.throwVX))
				elseif hitCol.collision_class == "Glass" and hitCol.owner and not hitCol.owner.broken then
					am:play("assets/sfx/sounds/entities/glass.ogg")
					hitCol.owner.broken = true
				end
			end
			
			self.isThrown = false
			self:undrop()
		else
			self.dropX = nextX
			self.dropY = nextY
		end
	end
	
	if self.name == "minigun" then
		if self.requested then
			self.requestTimer = self.requestTimer + dt
			if self.requestTimer > self.requestThreshold then
				self.requested = false
			end
		end

		local requestedNow = self.requested

		if self.spinningUp then
			self.spinTimer = self.spinTimer + dt
			if self.spinTimer >= self.spinUpTime then
				self.isSpinning = true
				self.spinningUp = false
				self.spinTimer = 0
				if requestedNow and self:canShoot(world) then
					self:shoot(camera, world, self.lastFriendly)
					self.spinDownTimer = 0
				end
			end
		end

		if requestedNow then
			self.spinDownTimer = 0
		else
			self.isSpinning = false
			self.spinningUp = false
			self.spinTimer = 0
			self.spinDownTimer = 0
			am:stopSounds("assets/sfx/sounds/weapons/minigun_start.ogg")
		end
	end

	if self.owner and self.owner.name == "Player" and self.name == "rifle_sniper" then
		local startX, startY, hitX, hitY = nil, nil, nil, nil
		
		if self:canShoot(world) then
			local rotation = self.owner.rotation - math.pi / 2
			local ox = self.offsetX
			local oy = self.offsetY
			local cosr = math.cos(self.owner.rotation)
			local sinr = math.sin(self.owner.rotation)
			local rox = ox * cosr - oy * sinr
			local roy = ox * sinr + oy * cosr

			local sx = self.owner.x + rox
			local sy = self.owner.y + roy

			local dx = math.cos(rotation)
			local dy = math.sin(rotation)

			local maxRange = 2000
			local ex = sx + dx * maxRange
			local ey = sy + dy * maxRange

			local nearestFraction = 1.1
			world:rayCast(sx, sy, ex, ey, function(fixture, x, y, nx, ny, fraction)
				local ok = false
				local userdata = fixture:getUserData()
				if userdata and userdata.collision_class then
					if userdata.collision_class == "Door" 
							or userdata.collision_class == "Wall"
							or userdata.collision_class == "Object" and userdata.owner.layer == "upper" then
							
						ok = true
					end
				end

				if ok and fraction < nearestFraction then
					nearestFraction = fraction
					hitX = x
					hitY = y
					return fraction
				end
				return 1
			end)

			if not hitX or not hitY then 
				hitX = ex
				hitY = ey 
			end
			
			startX = sx
			startY = sy
		end
		
		self.hitX = hitX
		self.hitY = hitY
		
		self.startX = startX
		self.startY = startY
	end
end

function Weapon:canShoot(world)
	if self.cooldown > 0 or self.ammo <= 0 then
		return false
	end

	return not self:checkWall(world)
end

function Weapon:checkWall(world, rotation)
	local cosR, sinR
	if rotation then
		cosR = math.cos(rotation)
		sinR = math.sin(rotation)
	elseif self.owner then
		cosR = math.cos(self.owner.rotation)
		sinR = math.sin(self.owner.rotation)
	else
		return true
	end
	
	local offsetX = self.offsetX * cosR - self.offsetY * sinR
	local offsetY = self.offsetX * sinR + self.offsetY * cosR

	local startX = self.owner.x
	local startY = self.owner.y
	local endX = startX + offsetX
	local endY = startY + offsetY

	if startX == endX and startY == endY then 
		return false 
	end

	local hit = false
	
	world:rayCast(startX, startY, endX, endY, function(fixture)
		local collider = fixture:getUserData()
		local class = collider.collision_class
		
		if collider 
				and (class == "Wall" or class == "Door" 
				or class == "Glass" and not collider.owner.broken
				or class == "Object" and collider.layer == "upper") then
				
			hit = true
			return 0
		end
		return 1
	end)

	return hit
end

function Weapon:tryShoot(camera, world, frendlyFire)
    if not self:canShoot(world) then return end

    self.lastFriendly = frendlyFire

    if self.name == "minigun" then
        self:requestFire(frendlyFire)

        if self.isSpinning then
            self:shoot(camera, world, frendlyFire)
            self.spinDownTimer = 0
        else
            if not self.spinningUp then
                self.spinningUp = true
                self.spinTimer = 0
                am:play("assets/sfx/sounds/weapons/minigun_start.ogg")
            end
        end
		
        return
    end

    self:shoot(camera, world, frendlyFire)
end

function Weapon:shoot(camera, world, frendlyFire)
	self.cooldown = self.fireDelay
	self.ammo = self.ammo - 1

	local startX, startY = self:getStart(self.owner.rotation)

	if options.video.shake == 1 and (self.owner.name == "Player" or self.name == "minigun") then
		if self.isAutomatic or self.fireDelay < 0.5 then
			camera:shake(3, 0.15, options.video.fps == 0 and 60 or options.video.fps)
		else
			camera:shake(6, 0.25, options.video.fps == 0 and 60 or options.video.fps)
		end
	end

	am:play("assets/sfx/sounds/weapons/" .. self.name .. ".ogg")

	if self.owner and self.owner.name == "Player" and self.name == "rifle_sniper"
			and self.hitX and self.hitY
			and self.startX and self.startY then

		local sx, sy = self.startX, self.startY
		local ex, ey = self.hitX, self.hitY
		local dx, dy = ex - sx, ey - sy
		local rotation = math.atan2(dy, dx)
		local glassFound = false
		
		local seenOwners = {}
		local hits = {}
		local destroyObject = nil

		world:rayCast(sx, sy, ex, ey, function(fixture, x, y, nx, ny, fraction)
			local ud = fixture:getUserData()
			if not ud then return -1 end
			
			local cls = ud.collision_class
			
			if cls == "Object" and ud.owner and ud.owner.layer == "upper" and ud.owner.onDestroy then
				destroyObject = ud.owner
				
				return 1
			end

			if cls == "Glass" then
				local owner = ud.owner
				if owner and not owner.broken then
					owner:broke(true)
					glassFound = owner
				end
				
				return 1
			end

			if cls == "EnemyShoulder" then
				local owner = ud.owner or ud
				if owner and not seenOwners[owner] then
					seenOwners[owner] = true
					table.insert(hits, {owner = owner, x = x, y = y, cls = cls})
				end
				
				return 1
			end

			return -1
		end)
		
		if not destroyObject then
			world:rayCast(self.owner.x, self.owner.y, sx, sy, function(fixture, x, y, nx, ny, fraction)
				local ud = fixture:getUserData()
				if not ud then return -1 end

				local cls = ud.collision_class
				
				if cls == "Object" and ud.owner and ud.owner.layer == "upper" and ud.owner.onDestroy then
					destroyObject = ud.owner
					
					return 1
				end
				
				if cls == "Glass" then
					local owner = ud.owner
					if owner and not owner.broken then
						owner:broke(true)
						glassFound = owner
					end
					
					return 1
				end

				if cls == "EnemyShoulder" then
					local owner = ud.owner or ud
					if owner and not seenOwners[owner] then
						seenOwners[owner] = true
						table.insert(hits, {owner = owner, x = x, y = y, cls = cls})
					end
					
					return 1
				end

				return -1
			end)
		end
		
		if destroyObject then
			destroyObject:destroy()
		end
		
		for _, h in ipairs(hits) do
			scm:add("kill", h.owner, self)
			h.owner.gm.slow:addBonusTime(h.owner)
			h.owner:kill(rotation, self)
		end

		if glassFound then
			glassFound:brokeSound()
		end
	else
		bm:shoot(world, startX, startY, self.owner.rotation, self.owner, self, self.shootAngle, self.shootBullets, frendlyFire)
	end

	if self.name == "minigun" then
		self.spinDownTimer = 0
	end
end

function Weapon:drop(r, c, tw, th, inCoords)
	if self.owner and self.owner:isAlive() then
		am:play("assets/sfx/sounds/weapons/drop.ogg")
	end
	
    self.dropX = inCoords and r or self.owner and self.owner.x or (c - 0.5) * (tw or 16)
    self.dropY = inCoords and c or self.owner and self.owner.y or (r - 0.5) * (th or 16)

	if self.owner then
		self.owner.weapon = nil
		self.owner = nil
	end

	table.insert(self.wm.droppedWeapons, self)
end

function Weapon:pick(owner, noSound)
    if not self.dropX or not self.dropY or self.isThrown then return false end
	
	if not noSound then
		am:play("assets/sfx/sounds/weapons/pick.ogg")
	end
	
	if owner.weapon then
		owner.weapon:drop()
	end

	owner:setWeapon(self)

	self.dropX = nil
	self.dropY = nil
	
	self.offsetX = (self.wm.weaponShifts[owner.number][self.name] or self.wm.weaponShifts[owner.number].pistol)[1]
	self.offsetY = (self.wm.weaponShifts[owner.number][self.name] or self.wm.weaponShifts[owner.number].pistol)[2]
	
	self:undrop()
end

function Weapon:undrop()
	for i = #self.wm.droppedWeapons, 1, -1 do
        if self.wm.droppedWeapons[i] == self then
            hf.removeByIndex(self.wm.droppedWeapons, i)
            break
        end
    end
end

function Weapon:drawDropped(camera, camX, camY, screenW, screenH, zoom, buffer)
    if not self.dropX or not self.dropY then return end
	
	local iconData = self.wm.weaponIcons[self.name] or self.wm.weaponIcons.pistol
	local row, col = iconData[1], iconData[2]
	local rotation = iconData[3] or 0

	if not self.wm.weaponSheet.tiles[row] or not self.wm.weaponSheet.tiles[row][col] then
		row, col = 1, 1
	end

    local quad = self.wm.weaponSheet.tiles[row][col]
	local image = self.wm.weaponSheet.image
	local ox = self.wm.weaponSheet.tileWidth / 2
	local oy = self.wm.weaponSheet.tileHeight / 2
	local scale = 0.25
	
	if self.dropX > camX - buffer and self.dropX < camX + screenW / zoom + buffer and
	   self.dropY > camY - buffer and self.dropY < camY + screenH / zoom + buffer then

		hf.drawOutlineImage(
			image, 
			quad, 
			self.dropX, self.dropY, 
			{
				name = self.name,
				width = self.fixedStrokeWidth or self.ammo ~= 0 and 2 or 0,
				color = { self.wm.dropColor[1], self.wm.dropColor[2], self.wm.dropColor[3], self.fixedAlpha or 1 },
				rotation = self.fixedRotation and math.rad(self.fixedRotation) or self.isThrown and math.rad(self.throwAng) or math.rad(rotation),
				sx = scale,
				sy = scale,
				ox = ox,
				oy = oy,
				camera = camera,
			}
		)
	end
end

function Weapon:throw()
	if not self.owner then return end
	
	local speed = settings.WEAPON_THROW_SPEED
	local angle = self.owner.rotation - math.pi / 2
	
	self:drop()
	
	self.isThrown = true
	self.throwVX = math.cos(angle) * speed
	self.throwVY = math.sin(angle) * speed
	self.throwAng = 0
end

function Weapon:getStart(rotation)
	if not self.owner then return end

	local cosR = math.cos(rotation)
	local sinR = math.sin(rotation)
	
	local offsetX, offsetY
	if self.name == "minigun" then
		self.offsetMinigun = ((self.offsetMinigun or -1) + 1) % 3
		offsetX = (self.offsetX + self.offsetMinigun) * cosR - self.offsetY * sinR
		offsetY = (self.offsetX + self.offsetMinigun) * sinR + self.offsetY * cosR
	else
		offsetX = self.offsetX * cosR - self.offsetY * sinR
		offsetY = self.offsetX * sinR + self.offsetY * cosR
	end

	local startX = self.owner.x + offsetX
	local startY = self.owner.y + offsetY
	
	return startX, startY
end

return Weapon