local settings = require "config.settings"

local BulletManager = {}
BulletManager.__index = BulletManager

function BulletManager:new()
    local self = setmetatable({}, BulletManager)

    self.bullets = {}

    return self
end

function BulletManager:update(dt)
    for i = #self.bullets, 1, -1 do
        local collider = self.bullets[i]

        if collider:isDestroyed() then
            table.remove(self.bullets, i)
        else
            local x, y = collider:getPosition()
            local dx, dy = x - love.graphics.getWidth() / 2, y - love.graphics.getHeight() / 2
            local dist = math.sqrt(dx * dx + dy * dy)

            if dist > 1000 then
                collider:destroy()
                table.remove(self.bullets, i)
            else
                if collider:enter("Enemy") and collider.collision_class == "Bullet_Player" then
                    local data = collider:getEnterCollisionData("Enemy")
					if not data.collider:isDestroyed() then
						data.collider:destroy()
					end
                    collider:destroy()
                    table.remove(self.bullets, i)
				elseif collider:enter("Player") and collider.collision_class == "Bullet_Enemy" then
                    local data = collider:getEnterCollisionData("Player")
					if not data.collider:isDestroyed() then
						data.collider:destroy()
					end
                    collider:destroy()
                    table.remove(self.bullets, i)
				elseif collider:enter("Bullet_Enemy") and collider.collision_class == "Bullet_Player" then	
                    local data = collider:getEnterCollisionData("Bullet_Enemy")
					if not data.collider:isDestroyed() then
						data.collider:destroy()
					end
                    collider:destroy()
                    table.remove(self.bullets, i)
                elseif collider:enter("Wall") or collider:enter("Glass") or collider:enter("Door") then
                    collider:destroy()
                    table.remove(self.bullets, i)
                end
            end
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

function BulletManager:shoot(world, fromX, fromY, angle, owner)
    local dx = math.cos(angle - math.pi / 2)
    local dy = math.sin(angle - math.pi / 2)

    local speed = settings.BULLET_SPEED
    local collider = world:newCircleCollider(fromX, fromY, 1)
    collider:setCollisionClass("Bullet_" .. owner)
    collider:setLinearVelocity(dx * speed, dy * speed)
    collider:setType("dynamic")
    collider:setMass(0.2)
    collider:setGravityScale(0)
	
    table.insert(self.bullets, collider)
end

function BulletManager:destroy()
	for i = #self.bullets, 1, -1 do
        local collider = self.bullets[i]
        if not collider:isDestroyed() then
			collider:destroy()
        end
		table.remove(self.bullets, i)
	end
end

return BulletManager