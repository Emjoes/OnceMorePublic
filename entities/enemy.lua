local TileSheet = require "classes.tilesheet"
local settings = require "settings"

local Enemy = {}
Enemy.__index = Enemy

function Enemy:new(world, imagePath, x, y, behavior, cycle, rotation, tileWidth, tileHeight)
    local self = setmetatable({}, Enemy)

    self.sheet = TileSheet:new(imagePath, 32, 32)
    self.frame = 1
    self.totalFrames = 12
    self.frameDistance = 4
    self.distanceTraveled = 0

    self.tileWidth = tileWidth or 16
    self.tileHeight = tileHeight or 16
    self.x = x * self.tileWidth or 0
    self.y = y * self.tileHeight or 0
    self.rotation = rotation or 0

    self.width = 32
    self.height = 32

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
    self.prevX = self.x
    self.prevY = self.y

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
        self.frame = 1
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
            self.frame = 1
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
                self.frame = 1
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

            local ddx = self.x - self.prevX
            local ddy = self.y - self.prevY
            self.distanceTraveled = self.distanceTraveled + math.sqrt(ddx * ddx + ddy * ddy)
            if self.distanceTraveled >= self.frameDistance then
                self.distanceTraveled = 0
                self.frame = (self.frame % self.totalFrames) + 1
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
        self.sheet.image,
        self.sheet.tiles[1][self.frame],
        self.x, self.y,
        self.rotation,
        0.75, 0.75,
        self.width / 2, self.height / 2
    )

    camera:detach()
end

return Enemy