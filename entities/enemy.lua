local settings = require "settings"

local Enemy = {}
Enemy.__index = Enemy

function Enemy:new(world, image, x, y, behavior, cycle, rotation, tileWidth, tileHeight)
    local self = setmetatable({}, Enemy)

    self.image = love.graphics.newImage(image)
	self.tileWidth = tileWidth or 16
	self.tileHeight = tileHeight or 16
    self.x = x * self.tileWidth or 0
    self.y = y * self.tileHeight or 0
    self.rotation = rotation or 0

    self.width = self.image:getWidth()
    self.height = self.image:getHeight()

    self.collider = world:newCircleCollider(self.x, self.y, settings.ENEMY_HITBOX_RADIUS)
    self.collider:setCollisionClass("Enemy")
    self.collider:setFixedRotation(true)
    self.collider:setType("kinematic")
    self.collider:setGravityScale(0)

    self.behavior = behavior or {}
	self.cycle = cycle or true
    self.step = 1
    self.timer = 0
    self.targetPos = nil

    return self
end

function Enemy:update(dt)
	if self.collider:isDestroyed() then return end

	local bx, by = self.collider:getPosition()
	self.x, self.y = bx, by

	local current = self.behavior[self.step]
	if not current then
		if self.cycle then
			self.step = 1
			self.timer = 0
			self.targetPos = nil
			current = self.behavior[self.step]
		else
			return
		end
	end

	local action = current[1]

	if action == "stay" then
		self.timer = self.timer + dt
		self.collider:setLinearVelocity(0, 0)
		if self.timer >= current[2] then
			self.timer = 0
			self.step = self.step + 1
		end

	elseif action == "turn" then
		local targetDeg = current[2]
		local time = current[3]

		local targetRad = math.rad(targetDeg)
		local diff = (targetRad - self.rotation + math.pi) % (2 * math.pi) - math.pi

		if not time or time == 0 then
			self.rotation = targetRad
			self.step = self.step + 1
		else
			if not self.turnStartRotation then
				self.turnStartRotation = self.rotation
				self.turnTimeElapsed = 0
			end

			self.turnTimeElapsed = self.turnTimeElapsed + dt
			local t = math.min(self.turnTimeElapsed / time, 1)
			self.rotation = self.turnStartRotation + diff * t

			if t >= 1 then
				self.rotation = targetRad
				self.turnStartRotation = nil
				self.turnTimeElapsed = nil
				self.step = self.step + 1
			end
		end


	elseif action == "walk" then
		local dx, dy
		if not self.targetPos then
			local row, col = current[2], current[3]
			self.targetPos = {
				x = col * self.tileWidth,
				y = row * self.tileHeight
			}
			
			dx = self.targetPos.x - self.x
			dy = self.targetPos.y - self.y
			self.rotation = math.atan2(dy, dx) + math.pi / 2
		end

		dx = self.targetPos.x - self.x
		dy = self.targetPos.y - self.y
		local dist = math.sqrt(dx * dx + dy * dy)

		if dist < 1 then
			self.collider:setLinearVelocity(0, 0)
			self.collider:setPosition(self.targetPos.x, self.targetPos.y)
			self.targetPos = nil
			self.step = self.step + 1
		else
			local speed = current[4] or settings.ENEMY_WALK_SPEED
			local vx = (dx / dist) * speed
			local vy = (dy / dist) * speed
			self.collider:setLinearVelocity(vx, vy)
		end
	end
end

function Enemy:draw(camera)
	if not self.collider:isDestroyed() then end
	
	camera:attach()

	love.graphics.draw(
		self.image,
		self.x, self.y,
		self.rotation,
		1, 1,
		self.width / 2, self.height / 2
	)

	camera:detach()
end

return Enemy
