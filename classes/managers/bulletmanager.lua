local am = require "classes.managers.audiomanager"

local settings = require "config.settings"

local BulletManager = {
    bullets = {},
	bulletImage = love.graphics.newImage("assets/gfx/imgs/entities/bullet.png")
}
BulletManager.__index = BulletManager

function BulletManager:update(camera, dt)
    for i = #self.bullets, 1, -1 do
        local entry = self.bullets[i]
        local collider = entry.collider
        local bcls = collider.collision_class

        if not collider:isDestroyed() then
            local cx, cy = collider:getPosition()
            local vx, vy = collider:getLinearVelocity()
            local speed = math.sqrt(vx * vx + vy * vy)

            local px, py = entry.prevX or cx, entry.prevY or cy

            local dx = cx - px
            local dy = cy - py
            local moved2 = dx * dx + dy * dy

            local r = settings.BULLET_RADIUS

            local shouldDestroy = false

            local dcx, dcy = cx - camera.x, cy - camera.y
            if dcx * dcx + dcy * dcy > 1000 * 1000 then
                shouldDestroy = true
            end

            if moved2 > 0 and not shouldDestroy then
                local mvLen = math.sqrt(moved2)
                local dirX, dirY = 0, 0
                if mvLen > 1e-4 then
                    dirX, dirY = dx / mvLen, dy / mvLen
                else
                    local svx, svy = collider:getLinearVelocity()
                    local ssp = math.sqrt(svx * svx + svy * svy)
                    if ssp > 1e-4 then
                        dirX, dirY = svx / ssp, svy / ssp
                    end
                end

                local normX, normY = -dirY, dirX

                local origins = {
                    { px + normX * r, py + normY * r, cx + normX * r, cy + normY * r },
                    { px, py, cx, cy },
                    { px - normX * r, py - normY * r, cx - normX * r, cy - normY * r },
                }

                local globalMinFraction = 1
                local globalOther = nil
                local globalCls = nil
                local globalHitX, globalHitY = nil, nil

                for _, o in ipairs(origins) do
                    local ox, oy, tx, ty = o[1], o[2], o[3], o[4]

                    local minFractionOnRay = 1
                    local bestOtherOnRay = nil
                    local bestClsOnRay = nil
                    local bestXOnRay, bestYOnRay = nil, nil

                    collider.world:rayCast(ox, oy, tx, ty, function(fixture, x, y, xn, yn, fraction)
                        if fixture.isSensor and fixture:isSensor() then
                            return -1
                        end

                        local other = fixture:getUserData()
                        if not other or other == collider or (other.isDestroyed and other:isDestroyed()) then
                            return -1
                        end

                        local cls = other.collision_class
                        local relevant = false
                        if cls == "Enemy" and (bcls == "Bullet_Player" or bcls == "Bullet") then relevant = true end
                        if cls == "Player" and (bcls == "Bullet_Enemy" or bcls == "Bullet") then relevant = true end
                        if cls == "Glass" or cls == "Door" or cls == "Wall" then relevant = true end

                        if not relevant then
                            return 1
                        end

                        if fraction < minFractionOnRay then
                            minFractionOnRay = fraction
                            bestOtherOnRay = other
                            bestClsOnRay = cls
                            bestXOnRay, bestYOnRay = x, y
                        end

                        return fraction
                    end)

                    if bestOtherOnRay and minFractionOnRay < globalMinFraction then
                        globalMinFraction = minFractionOnRay
                        globalOther = bestOtherOnRay
                        globalCls = bestClsOnRay
                        globalHitX, globalHitY = bestXOnRay, bestYOnRay
                    end
                end

                if globalOther then
                    local cls = globalCls
                    local other = globalOther

                    if cls == "Enemy" then
                        if other.owner and not other.owner.frozen then
                            other.owner:kill(math.atan2(vy, vx))
                        end
                        shouldDestroy = true

                    elseif cls == "Player" then
                        if (settings.GOD_MODE == 0 or settings.GOD_MODE == 2) and other.owner then
                            other.owner:kill(math.atan2(vy, vx))
                        end
                        shouldDestroy = true

                    elseif cls == "Glass" and other.owner and not other.owner.broken then
						other.owner.broken = true
						am:play("assets/sfx/sounds/entities/glass.wav")
						shouldDestroy = true

                    elseif cls == "Door" then
                        if other.body then
                            local impulse = settings.BULLET_IMPULSE
                            local ndx, ndy = 0, 0
                            if speed > 1e-4 then
                                ndx, ndy = vx / speed, vy / speed
                            else
                                ndx = dx ~= 0 and dx / math.sqrt(moved2) or 0
                                ndy = dy ~= 0 and dy / math.sqrt(moved2) or 0
                            end
                            other.body:applyLinearImpulse(ndx * impulse, ndy * impulse)
                        end
                        shouldDestroy = true

                    elseif cls == "Wall" then
                        shouldDestroy = true
                    end
                end
            end

            if shouldDestroy then
                collider:destroy()
                table.remove(self.bullets, i)
            else
                entry.prevX = cx
                entry.prevY = cy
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
		local entry = self.bullets[i]
		local collider = entry.collider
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
		
		collider.weapon = weapon

        table.insert(self.bullets, { collider = collider, prevX = fromX, prevY = fromY })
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
        local entry = self.bullets[i]
        local collider = entry.collider
		
        if not collider:isDestroyed() and collider.collision_class == className then
            return true
        end
    end
	
    return false
end


function BulletManager:destroy()
	for i = #self.bullets, 1, -1 do
        local entry = self.bullets[i]
        local collider = entry.collider
        if not collider:isDestroyed() then
			collider:destroy()
        end
		table.remove(self.bullets, i)
	end
end

return BulletManager
