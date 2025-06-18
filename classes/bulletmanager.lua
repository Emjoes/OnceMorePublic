local settings = require "settings"

local BulletManager = {}
BulletManager.__index = BulletManager

function BulletManager:new(world)
    local self = setmetatable({}, BulletManager)

    self.cooldown = 0
    self.world = world
    self.bullets = {}

    return self
end

function BulletManager:update(dt)
    self.cooldown = math.max(0, self.cooldown - dt)

    for i = #self.bullets, 1, -1 do
        if self.bullets[i]:isDestroyed() then
            table.remove(self.bullets, i)
        end
    end
end

function BulletManager:draw(camera)
    camera:attach()

    local maxDist = 1000

    for i = #self.bullets, 1, -1 do
        local collider = self.bullets[i]
        if collider:isDestroyed() then
            table.remove(self.bullets, i)
        else
            local x, y = collider:getPosition()
            local dx, dy = x - camera.x, y - camera.y
            local dist = math.sqrt(dx * dx + dy * dy)

            if dist > maxDist then
                collider:destroy()
                table.remove(self.bullets, i)
            else
                love.graphics.circle("fill", x, y, 1)
            end
        end
    end

    camera:detach()
end


function BulletManager:shoot(fromX, fromY, toX, toY, owner)
    if self.cooldown > 0 then return end

    local dx, dy = toX - fromX, toY - fromY
    local dist = math.sqrt(dx * dx + dy * dy)
    dx, dy = dx / dist, dy / dist

    local speed = settings.BULLET_SPEED
    local collider = self.world:newCircleCollider(fromX, fromY, 1)
    collider:setCollisionClass("Bullet_" .. owner)
    collider:setLinearVelocity(dx * speed, dy * speed)
    collider:setType("dynamic")
    collider:setGravityScale(0)

    collider:setPreSolve(function(collider_1, collider_2, contact)
        collider_1:destroy()
		if collider_2.collision_class == "Enemy" then
			collider_2:destroy()
		end
    end)

    table.insert(self.bullets, collider)

    self.cooldown = settings.BULLET_DELAY
end

return BulletManager
