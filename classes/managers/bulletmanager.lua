local am = require "classes.managers.audiomanager"

local settings = require "config.settings"

local BulletManager = {
    bullets = {},
	bulletImage = love.graphics.newImage("assets/gfx/imgs/entities/bullet.png")
}
BulletManager.__index = BulletManager

function BulletManager:update(camera, dt)
    for i = #self.bullets, 1, -1 do
        local collider = self.bullets[i]

        if not collider:isDestroyed() then
            local cx, cy = collider:getPosition()
            local vx, vy = collider:getLinearVelocity()
            local speed = math.sqrt(vx * vx + vy * vy)

            local prevX = cx - vx * dt
            local prevY = cy - vy * dt
            local dxMove = cx - prevX
            local dyMove = cy - prevY

            local dirX, dirY = vx/speed, vy/speed
            local normX, normY = -dirY, dirX
            local r = settings.BULLET_RADIUS

            local p1x, p1y = prevX + normX * r, prevY + normY * r
            local p2x, p2y = prevX - normX * r, prevY - normY * r
            local p3x, p3y = p2x + dxMove, p2y + dyMove
            local p4x, p4y = p1x + dxMove, p1y + dyMove

            local polygon = { p1x, p1y, p2x, p2y, p3x, p3y, p4x, p4y }
            local hits = collider.world:queryPolygonArea(polygon, {
                "Enemy", "Player", "Bullet_Player", "Bullet_Enemy", "Wall", "Glass", "Door"
            })

            local closest, minDist2 = nil, math.huge
            for _, other in ipairs(hits) do
                if other ~= collider and not other:isDestroyed() then
                    local ox, oy = other:getPosition()
                    local dx, dy = ox - prevX, oy - prevY
                    local d2 = dx * dx + dy * dy
                    if d2 < minDist2 then
                        minDist2 = d2
                        closest = other
                    end
                end
            end

            local shouldDestroy = false

            if closest then
                local cls = closest.collision_class

                if cls == "Enemy" and collider.collision_class == "Bullet_Player" then
                    if closest.owner and not closest.owner.frozen then 
						closest.owner:kill() 
						shouldDestroy = true
					end

                elseif cls == "Player" and collider.collision_class == "Bullet_Enemy" then
                    if settings.GOD_MODE == 0 and closest.owner then
                        closest.owner:kill()
                    end
                    shouldDestroy = true

                -- elseif cls == "Bullet_Enemy" and collider.collision_class == "Bullet_Player" then
                    -- if not closest:isDestroyed() then closest:destroy() end
                    -- shouldDestroy = true

                elseif cls == "Wall" then
                    shouldDestroy = true
					
				elseif cls == "Glass" then
					if closest.owner and not closest.owner.broken then 
						closest.owner.broken = true
						am:play("assets/sfx/sounds/entities/glass.wav")
					end

                elseif cls == "Door" then
                    if closest.body then
                        local impulse = settings.BULLET_IMPULSE
                        closest.body:applyLinearImpulse(dirX * impulse, dirY * impulse)
                    end
                    shouldDestroy = true
                end
            end

            local dx, dy = cx - camera.x, cy - camera.y
            if dx * dx + dy * dy > 1000 * 1000 then
                shouldDestroy = true
            end

            if shouldDestroy then
                collider:destroy()
                table.remove(self.bullets, i)
            end
        end
    end
end

function BulletManager:draw(camera)
    camera:attach()

    local imgW, imgH = self.bulletImage:getWidth(), self.bulletImage:getHeight()

    for i = #self.bullets, 1, -1 do
        local collider = self.bullets[i]
        if not collider:isDestroyed() then
            local x, y = collider:getPosition()
            local dx, dy = x - camera.x, y - camera.y
            local dist = math.sqrt(dx * dx + dy * dy)

			local vx, vy = collider:getLinearVelocity()
			local angle = math.atan2(vy, vx) + math.pi / 2
			
			love.graphics.setColor(1, 1, 1, 1)
			love.graphics.draw(
				self.bulletImage,
				x, y,
				angle,
				0.3, 0.6,
				imgW / 2, imgH / 2
			)
			love.graphics.setColor(1, 1, 1, 1)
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
    collider:setGravityScale(0)
	collider:setSensor(true)
	collider:setBullet(true)
	
    table.insert(self.bullets, collider)
end

function BulletManager:hasBullets(bulletType)
	if not bulletType then
		return #self.bullets ~= 0
	end

    local className = "Bullet_" .. bulletType
	
    for i = 1, #self.bullets do
        local collider = self.bullets[i]
		
        if not collider:isDestroyed() and collider.collision_class == className then
            return true
        end
    end
	
    return false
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