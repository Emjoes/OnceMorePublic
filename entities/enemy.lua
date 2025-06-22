local TileSheet = require "classes.tilesheet"
local SimpleAnimation = require "classes.simpleanimation"
local settings = require "settings"

local Enemy = {}
Enemy.__index = Enemy

function Enemy:new(world, number, x, y, behavior, cycle, rotation, tileWidth, tileHeight)
    local self = setmetatable({}, Enemy)

    self.width = 64
    self.height = 64
	
    self.scale = 0.75
	
	self.frameDurationWalk = 0.07
	
	self.name = "Enemy"
	self.imagesPath = "assets/entities/enemies/enemy" .. number .. "/"

    self.legsAnimation = SimpleAnimation:new(self.imagesPath .. "enemy_legs.png", self.frameDurationWalk, self.width, self.height)
    self.bodySheet = TileSheet:new(self.imagesPath .. "enemy_bodies.png", self.width, self.height)
    
	self.bodyPos = settings.BODY_POSES.unarmed

    self.tileWidth = tileWidth or 16
    self.tileHeight = tileHeight or 16
    self.x = x * self.tileWidth or 0
    self.y = y * self.tileHeight or 0
    self.rotation = rotation or 0
    self.legsRotation = 0

    self.collider = world:newCircleCollider(self.x, self.y, settings.ENEMY_HITBOX_RADIUS)
    self.collider:setCollisionClass("Enemy")
    self.collider:setFixedRotation(true)
    self.collider:setType("dynamic")
    self.collider:setMass(0.5)
    self.collider:setGravityScale(0)

    self.behavior = behavior or {}
    self.cycle = cycle or true
    self.step = 1
    self.timer = 0
    self.targetPos = nil
    self.prevX = self.x
    self.prevY = self.y
    self.distanceTraveled = 0
    self.frameDistance = 4

    return self
end

function Enemy:update(dt)
    if self.collider:isDestroyed() then return end

    self.x, self.y = self.collider:getPosition()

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
        self.legsAnimation.currentFrame = 1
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

            self.legsRotation = math.atan2(vy, vx) + math.pi / 2

            local ddx = self.x - self.prevX
            local ddy = self.y - self.prevY
            self.distanceTraveled = self.distanceTraveled + math.sqrt(ddx * ddx + ddy * ddy)
            if self.distanceTraveled >= self.frameDistance then
                self.distanceTraveled = 0
                self.legsAnimation.currentFrame = (self.legsAnimation.currentFrame % #self.legsAnimation.frames) + 1
            end

            self.prevX = self.x
            self.prevY = self.y
        end
    end
end

function Enemy:draw(camera)
    if self.collider:isDestroyed() then return end

    camera:attach()

    love.graphics.draw(
        self.legsAnimation.sheet.image,
        self.legsAnimation.frames[self.legsAnimation.currentFrame],
        self.x, self.y,
        self.legsRotation,
        self.scale, self.scale,
        self.width / 2, self.height / 2
    )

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

function Enemy:setWeapon(weapon)
	self.weapon = weapon
	if weapon == nil then
		self.bodyPos = settings.BODY_POSES.unarmed
	else
		self.bodyPos = settings.BODY_POSES[weapon.name]
	end
end

return Enemy