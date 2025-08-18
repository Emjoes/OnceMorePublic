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

            local dirX, dirY = vx / speed, vy / speed
            local normX, normY = -dirY, dirX
            local r = settings.BULLET_RADIUS
            local rayLen = speed * dt

            local origins = {
                { cx + normX * r, cy + normY * r },
                { cx, cy },
                { cx - normX * r, cy - normY * r },
            }

            local closest, minDist2 = nil, math.huge

            for _, o in ipairs(origins) do
                local ox, oy = o[1], o[2]
                local tx, ty = ox + dirX * rayLen, oy + dirY * rayLen
                collider.world:rayCast(ox, oy, tx, ty, function(fixture, x, y, xn, yn, fraction)
                    local other = fixture:getUserData()
                    if not other or other == collider or other:isDestroyed() then
                        return -1
                    end

                    local cls = other.collision_class
					
                    local dx, dy = x - cx, y - cy
                    local d2 = dx * dx + dy * dy
                    if d2 < minDist2 then
                        minDist2 = d2
                        closest = other
                    end

                    if cls == "Wall" or cls == "Door" or cls == "Glass"
                       or cls == "Enemy" or cls == "Player"
                       or cls == "Bullet_Player" or cls == "Bullet_Enemy" then
                        return 0
                    end
                    return 1
                end)
            end

            local shouldDestroy = false
            if closest then
                local cls = closest.collision_class
                if cls == "Enemy" and (collider.collision_class == "Bullet_Player" or collider.collision_class == "Bullet") then
                    if closest.owner and not closest.owner.frozen then
                        closest.owner:kill(math.atan2(vy, vx))
                    end
                    shouldDestroy = true

                elseif cls == "Player" and (collider.collision_class == "Bullet_Enemy" or collider.collision_class == "Bullet") then
                    if (settings.GOD_MODE == 0 or settings.GOD_MODE == 2) and closest.owner then
                        closest.owner:kill(math.atan2(vy, vx))
                    end
                    shouldDestroy = true

                elseif cls == "Wall" then
                    shouldDestroy = true

                elseif cls == "Glass" then
                    if closest.owner and not closest.owner.broken then
                        closest.owner.broken = true
                        am:play("assets/sfx/sounds/entities/glass.wav")
						shouldDestroy = true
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
	
    local zoom = settings.ZOOM
	
    local screenW, screenH = canvas:getDimensions()
    local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
	local buffer = 16

	for i = #self.bullets, 1, -1 do
		local collider = self.bullets[i]
		if not collider:isDestroyed() then
			local x, y = collider:getPosition()

			if x > camX - buffer and x < camX + screenW / zoom + buffer and
			   y > camY - buffer and y < camY + screenH / zoom + buffer then
			   
				local vx, vy = collider:getLinearVelocity()
				local angle = math.atan2(vy, vx) + math.pi / 2
				love.graphics.draw(
					self.bulletImage, x, y, angle, 0.3, 0.6,
					self.bulletImage:getWidth() / 2, self.bulletImage:getHeight() / 2
				)
			end
		end
	end

    camera:detach()
end

function BulletManager:shoot(world, fromX, fromY, angle, owner, weapon, shootAngle, shootBullets)
    local function createBullet(bulletAngle, speed)
        local dx = math.cos(bulletAngle - math.pi / 2)
        local dy = math.sin(bulletAngle - math.pi / 2)

        local collider = world:newCircleCollider(fromX, fromY, 1)
        collider:setCollisionClass(owner ~= "" and "Bullet_" .. owner or "Bullet")
        collider:setLinearVelocity(dx * speed, dy * speed)
        collider:setType("dynamic")
        collider:setGravityScale(0)
        collider:setSensor(true)
        collider:setBullet(true)
		
		collider.weapon = weapon

        table.insert(self.bullets, collider)
    end
	
    if shootAngle and shootBullets then
        local halfSector = shootAngle / 2
        for i = 1, shootBullets - 1 do
            local randomOffset = love.math.random() * shootAngle - halfSector
			local randomSpeedK = 0.6 + love.math.random() * 0.4

            createBullet(angle + math.rad(randomOffset), settings.BULLET_SPEED * randomSpeedK)
        end
	end
	
	createBullet(angle, settings.BULLET_SPEED)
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