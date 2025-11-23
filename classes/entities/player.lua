local Player = {}
Player.__index = Player

function Player:new(world, x, y)
    local self = setmetatable({}, Player)
	
    self.width = 64
    self.height = 64
	
	self.scale = 0.75
	
	self.frameDurationWalk = 0.045
	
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
	
	self.alpha = 1
	self.isFalling = false
	
	self.collider:setPreSolve(function(col1, col2, contact)
		if col1.collision_class == "Player" and col2.collision_class == "Hole" then
			if self.gm.state == "level" and 
					not (self.isDashing and col2.isDashable) 
					and not self.isFalling and not self._startFalling then
				
				self._startFalling = true
			end
			contact:setEnabled(false)

		elseif col1.collision_class == "Player" and
			   (col2.collision_class == "Object"
				or col2.collision_class == "InvWall"
				or col2.collision_class == "Wall"
				or col2.collision_class == "Glass"
				or col2.collision_class == "Door" and col2.owner.name == "Autodoor"
				or col2.collision_class == "Door" and col2.owner.name == "Door" and col2.owner.closed
				or col2.collision_class == "Enemy") then

			if not self.isDashing then return end

			local nx, ny = contact:getNormal()
			local dx, dy = self.dash_dir_x, self.dash_dir_y

			local len = math.sqrt(dx * dx + dy * dy)
			if len == 0 then
				self:stopDashing()
				return
			end
			dx, dy = dx / len, dy / len

			local dot = nx * dx + ny * dy
			
			if dot < -0.5 then
				self:stopDashing()
			else
				contact:setEnabled(true)
			end
		end
	end)

    return self
end

function Player:update(camera, world, state, start, dt, timeScale)
	if self:isAlive() then
		if self._startFalling then
			self:startFalling()
		end
		
		if self.gm:isActiveSelectedPerk("dash") and self.isDashing then
			self:stopDashing()
		end
	
		self.x, self.y = self.collider:getPosition()
		
		if self.manualTarget then
			return self:manualMoving(dt)
		end

		for i = #self.trails, 1, -1 do
			local tr = self.trails[i]
			tr.age = tr.age + dt * timeScale
			tr.alpha = 1 - (tr.age / tr.life)
			if tr.alpha <= 0 then
				hf.removeByIndex(self.trails, i)
			end
		end

		if self.isFalling then return end

		if self.isDashing then
			self:checkWeapon(dt * math.min(timeScale * 2, 1), state, world, camera)
		
			local mx, my = love.mouse.getPosition()
			local worldX, worldY = camera:toWorldCoords(mx, my)
			
			if not self.fixedRotation then
				self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2 + self:getCorrectionAngle()
			end
			
			self:checkDashing()
			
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
				self.legsAnimation:update(dt * timeScale * ((1 - timeScale) / 3 * 2 + 1))
			else
				self.legsAnimation.currentFrame = 1
				self.legsAnimation.timer = 0
			end

			local speed = self:getSpeed()
			local vx, vy = moveX * speed, moveY * speed
			self.collider:setLinearVelocity(vx * ((1 - timeScale) / 3 * 2 + 1), vy * ((1 - timeScale) / 3 * 2 + 1))

			local mx, my = love.mouse.getPosition()
			local worldX, worldY = camera:toWorldCoords(mx, my)
			
			if not self.fixedRotation then
				self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2 + self:getCorrectionAngle()
			end
		end
		
		self:checkWeapon(dt * math.min(timeScale * 2, 1), state, world, camera)
	end
end

function Player:drawLegs(camera)
	if self:isAlive() and not self.hide then
		camera:attach()
		
		love.graphics.setColor(1, 1, 1, self.alpha or 1)

		love.graphics.draw(
			self.legsAnimation.sheet.image,
			self.legsAnimation.frames[self.legsAnimation.currentFrame],
			self.x + (self.mx or 0), self.y + (self.my or 0),
			self.legsRotation,
			self.scale, self.scale,
			self.width / 2, self.height / 2
		)
		
		love.graphics.setColor(1, 1, 1)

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
	
	love.graphics.setColor(1, 1, 1)
	
	camera:detach()
end

function Player:drawBody(camera)
	if self:isAlive() and not self.hide then
		self:drawTrails(camera)

		camera:attach()
		
		love.graphics.setColor(1, 1, 1, self.alpha or 1)

		love.graphics.draw(
			self.bodySheet.image,
			self.bodySheet.tiles[self.bodyPos[1]][self.bodyPos[2]],
			self.x + (self.mx or 0), self.y + (self.my or 0),
			self.rotation,
			self.scale, self.scale,
			self.width / 2 - (self.bodyPos[3] or 0), self.height / 2 - (self.bodyPos[4] or 0)
		)
		
		love.graphics.setColor(1, 1, 1)

		camera:detach()
	end
end

function Player:drawSniperLine(camera)
	if self.weapon and self.weapon.name == "rifle_sniper" 
			and self.weapon.hitX and self.weapon.hitY
			and self.weapon.startX and self.weapon.startY then
		
		camera:attach()
		
		local prevW = love.graphics.getLineWidth()
		love.graphics.setLineWidth(1)
		pl:setColor(4, 5, self.alpha or 1)
		
		love.graphics.line(self.weapon.startX, self.weapon.startY, self.weapon.hitX, self.weapon.hitY)
		
		love.graphics.setLineWidth(prevW)
		love.graphics.setColor(1, 1, 1)
		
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

function Player:mousepressed(x, y, button, gm)
	if self.isFalling then return end
	
	if self:isAlive() then
		if button == 1 and not gm.cantShootPlayer then
			if self.weapon and self.weapon.maxAmmo == -1 then
				self.weapon:throw(gm.params.camera)
				self:setWeapon(nil)
				return
			end
		
			if self.weapon then
				if self.weapon.ammo == 0 then
					self.gm:setWarningText("no_ammo")
				end
				if self.weapon.isAutomatic == false then
					self:tryShoot(gm.params.camera, gm.params.world)
				end
			end 
		elseif button == 2 and not gm.cantAimPlayer then
			if gm.state == "level" and not gm.startName
					and gm.player.weapon and gm.player.weapon.maxAmmo ~= -1 then
				
				self.isAiming = not self.isAiming
			end
		end
	end
end

function Player:findClosestWeapon()
	local closestWeapon = nil
	local minDistSq = math.huge
	local maxHasAmmo = -1
	local pickRadius = settings.PLAYER_PICK_WEAPON_RADIUS 

	for _, weapon in ipairs(wm.droppedWeapons) do
		if weapon.dropX and weapon.dropY then
			local dx = self.x - weapon.dropX
			local dy = self.y - weapon.dropY
			local distSq = dx * dx + dy * dy
			local hasAmmo = weapon.ammo > 0 and 1 or 0

			if distSq < pickRadius * pickRadius and (hasAmmo > maxHasAmmo or (hasAmmo == maxHasAmmo and distSq < minDistSq)) then
				minDistSq = distSq
				maxHasAmmo = hasAmmo
				closestWeapon = weapon
			end
		end
	end
	
	return closestWeapon
end

function Player:kill(rotation, withoutCorpse)
	if self:isAlive() and self.gm.state == "level" then
		cm:create(
			self.collider.world, "players/" .. self.number, 
			self.x, self.y, 
			rotation or (self.rotation + math.pi / 2)
		)
		
		scm:countDeath()
	
		self.collider:destroy()
		
		if self.weapon then
			self.weapon = nil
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
	
	self.manualTarget = { x = tx, y = ty, angle = math.atan2(self.y - ty, self.x - tx) - math.pi / 2 }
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
		self.x = self.manualTarget.x
		self.y = self.manualTarget.y
		self.manualTarget = nil
		self:stopMoving()
		self.legsAnimation.frameDuration = self.frameDurationWalk
	else
		local dirX, dirY = dx / dist, dy / dist
		self.collider:setLinearVelocity(dirX * self.manualSpeed, dirY * self.manualSpeed)
		self.legsRotation = math.atan2(dirY, dirX) + math.pi / 2
		self.legsAnimation:update(dt)
	end
	
	if not self.fixedRotation and self.manualTarget then
		self.rotation = self.manualTarget.angle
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
	
	table.insert(self.trails, 1, { x = self.x, y = self.y, rot = self.rotation, age = 0, life = self.trailLife, alpha = 1 })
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
	local desiredSpeed = dist / math.max(0.0001, t)

	local function getBodyPos()
		local bx, by
		if self.collider.getPosition then
			pcall(function() bx, by = self.collider:getPosition() end)
		end
		if (not bx or not by) and self.collider.getX then
			pcall(function() bx, by = self.collider:getX(), self.collider:getY() end)
		end
		if (not bx or not by) and self.x and self.y then
			bx, by = self.x, self.y
		end
		return bx or 0, by or 0
	end

	local startX, startY = getBodyPos()

	local targetX = startX + dirX * dist
	local targetY = startY + dirY * dist

	if self.collider.setType then
		self.collider:setType("dynamic")
	end

	if self.collider.setLinearVelocity then
		pcall(function()
			self.collider:setLinearVelocity(dirX * desiredSpeed, dirY * desiredSpeed)
		end)
	else
		local mass = 1
		if self.collider.getMass then
			pcall(function() mass = self.collider:getMass() end)
		end
		local curVx, curVy = 0, 0
		if self.collider.getLinearVelocity then
			pcall(function() curVx, curVy = self.collider:getLinearVelocity() end)
		end
		local impulseX = mass * (dirX * desiredSpeed - curVx)
		local impulseY = mass * (dirY * desiredSpeed - curVy)
		if self.collider.applyLinearImpulse then
			pcall(function() self.collider:applyLinearImpulse(impulseX, impulseY) end)
		end
	end

	self:startDashing()

	self.dash_start_x = startX
	self.dash_start_y = startY
	self.dash_target_x = targetX
	self.dash_target_y = targetY
	self.dash_dir_x = dirX
	self.dash_dir_y = dirY
	self.dash_dist = dist
	self.dash_desired_speed = desiredSpeed

	local trailCount = settings.PLAYER_DASH_TRAIL_COUNT
	self._dash_trail_count = trailCount
	self._dash_trail_spacing = dist / trailCount
	self._dash_last_trail_at = 0

	self.legsAnimation.currentFrame = 4
	self.legsRotation = self.rotation

	return true
end

function Player:keypressed(key, scancode)
	if key == options.controls.pick then
		local closestWeapon = self:findClosestWeapon()

		if closestWeapon then
			closestWeapon:pick(self)
			
			if options.game.aimOnPick == 1 then
				self.isAiming = closestWeapon.maxAmmo ~= -1
			end
		elseif self.weapon and not self.gm.cantDropWeapon then
			self.weapon:drop()
			self:setWeapon(nil)
		end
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

function Player:remove()
	if self:isAlive() then
		self.collider:destroy()
		
		if self.weapon then
			self.weapon = nil
		end
	end
end

function Player:startFalling()
	if not self:isAlive() then return end
	if self.isFalling then return end

	self.isFalling = true
	self._startFalling = false
	self:stopDashing()
	self.canDash = false

	self:stopMoving()

	local finalScale = 0.5
	local finalAlpha = 0

	local time = 0.5

	self.gm.timer:tween(time, self, { scale = finalScale, alpha = finalAlpha }, "in-out-quad", function()
		self.scale = finalScale
		self.alpha = finalAlpha
	
		if options.video.shake == 1 and self.gm then
			self.gm.params.camera:shake(6, 0.25, options.video.fps == 0 and 60 or options.video.fps)
		end
		
		am:play("assets/sfx/sounds/weapons/unarmed.ogg")
		
		self:remove()
	end)
end

function Player:getCorrectionAngle()
	if not self.weapon or self.gm.state ~= "level" then return 0 end

	local ax, ay = self.x, self.y
	local dx, dy = self.gm.params.camera:getMousePosition()
	local cx, cy = self.weapon:getStart(math.atan2(dy - ay, dx - ax) - math.pi / 2)

	if not ax or not ay or not cx or not cy or not dx or not dy then return 0 end

	local AC2 = (ax - cx) * (ax - cx) + (ay - cy) * (ay - cy)
	local AD2 = (ax - dx) * (ax - dx) + (ay - dy) * (ay - dy)
	if AC2 >= AD2 then
		return 0
	end

	local angleAD = math.atan2(dy - ay, dx - ax)
	local angleCD = math.atan2(dy - cy, dx - cx)

	local diff = angleCD - angleAD

	while diff > math.pi do diff = diff - 2 * math.pi end
	while diff <= -math.pi do diff = diff + 2 * math.pi end

	return -diff
end

function Player:getSlowCompensation()
	local slow = 1
	if self.gm and self.gm.slow and type(self.gm.slow.getDelay) == "function" then
		slow = tonumber(self.gm.slow:getDelay()) or 1
	end
	if slow <= 0 then slow = 1 end
	local compensation = 1
	if slow < 1 then
		compensation = 1 / slow
	end
	return compensation
end

function Player:checkDashing()
	local bx, by
	if self.collider.getPosition then
		pcall(function() bx, by = self.collider:getPosition() end)
	end
	if (not bx or not by) and self.collider.getX then
		pcall(function() bx, by = self.collider:getX(), self.collider:getY() end)
	end
	if (not bx or not by) and self.x and self.y then
		bx, by = self.x, self.y
	end

	bx = bx or 0; by = by or 0

	local dx = bx - (self.dash_start_x or 0)
	local dy = by - (self.dash_start_y or 0)
	local traveled = math.sqrt(dx*dx + dy*dy)

	if self._dash_trail_spacing and self._dash_trail_spacing > 0 then
		local shouldHave = math.floor(traveled / self._dash_trail_spacing)
		while (self._dash_last_trail_at or 0) < shouldHave do
			if type(self._spawnTrail) == "function" then
				pcall(function() self:_spawnTrail() end)
			end
			self._dash_last_trail_at = (self._dash_last_trail_at or 0) + 1
		end
	end

	if self.collider.setLinearVelocity and self.dash_dir_x and self.dash_dir_y and self.dash_desired_speed then
		pcall(function()
			self.collider:setLinearVelocity(self.dash_dir_x * self.dash_desired_speed, self.dash_dir_y * self.dash_desired_speed)
		end)
	end

	if traveled >= (self.dash_dist or 0) then
		self:stopDashing()

		if self.collider.setLinearVelocity then
			pcall(function() self.collider:setLinearVelocity(0, 0) end)
		else
			if self.collider.setLinearVelocity then
				pcall(function() self.collider:setLinearVelocity(0,0) end)
			end
		end

		self.dash_start_x = nil
		self.dash_start_y = nil
		self.dash_target_x = nil
		self.dash_target_y = nil
		self.dash_dir_x = nil
		self.dash_dir_y = nil
		self.dash_dist = nil
		self.dash_desired_speed = nil
		self._dash_last_trail_at = nil
		self._dash_trail_spacing = nil
	end
end

function Player:startDashing()
	if self:isAlive() then
		self.isDashing = true
		self.canDash = false
	end
end

function Player:stopDashing()
	if self:isAlive() then
		self.isDashing = false
		self.canDash = true
	end
end

function Player:upperDraw(draw)
	self.upDraw = draw
	
	return self
end

return Player