local hf = require "classes.helpers.helpfunctions"

local scm = require "classes.managers.scoremanager"

local settings = require "config.settings"

local BulletManager = {
    bullets = {},
    bulletImage = love.graphics.newImage("assets/gfx/imgs/entities/bullet.png")
}
BulletManager.__index = BulletManager

local function isDestroyedSafe(c)
    if not c then return true end
    if type(c.isDestroyed) == "function" then
        return c:isDestroyed()
    end
    return false
end

function BulletManager:update(camera, dt)
    local bullets = self.bullets
    local maxDistSqCull = 1000 * 1000
    local worldFuncName = "rayCast"

    local camX, camY = camera.x, camera.y
    local screenW, screenH = canvas:getDimensions()

    for i = #bullets, 1, -1 do
        local entry = bullets[i]
        local collider = entry.collider

        if not collider or isDestroyedSafe(collider) then
            hf.removeByIndex(bullets, i)
        else
            local cx, cy = collider:getPosition()
            local vx, vy = collider:getLinearVelocity()
            local speedSq = vx * vx + vy * vy
            local px, py = entry.prevX or cx, entry.prevY or cy

            local dx = cx - px
            local dy = cy - py
            local moved2 = dx * dx + dy * dy

            local shouldDestroy = false

            local dcx = cx - camX
            local dcy = cy - camY
            if dcx * dcx + dcy * dcy > maxDistSqCull then
                shouldDestroy = true
            end

            if moved2 > 0 and not shouldDestroy then
                local mvLen = math.sqrt(moved2)
                local dirX, dirY
                if mvLen > 1e-4 then
                    dirX = dx / mvLen
                    dirY = dy / mvLen
                else
                    local ssp = speedSq > 0 and math.sqrt(speedSq) or 0
                    if ssp > 1e-4 then
                        dirX = vx / ssp
                        dirY = vy / ssp
                    else
                        dirX, dirY = 0, 0
                    end
                end

                local ox, oy = px, py
                local tx, ty = cx, cy

                local world = collider.world
                local bestFraction = 1
                local bestOther = nil
                local bestCls = nil
                local bestX, bestY

                if world and type(world[worldFuncName]) == "function" then
                    world:rayCast(ox, oy, tx, ty, function(fixture, x, y, xn, yn, fraction)
                        local other = fixture:getUserData()
                        if not other or other == collider or (other.isDestroyed and other:isDestroyed()) then
                            return -1
                        end

                        local cls = other.collision_class
                        local relevant = false
                        if cls == "EnemyShoulder" and (collider.collision_class == "Bullet_Player" or collider.collision_class == "Bullet") then relevant = true end
                        if cls == "Player" and (collider.collision_class == "Bullet_Enemy" or collider.collision_class == "Bullet") then relevant = true end
                        if cls == "Glass" or cls == "Door" or cls == "Wall" then relevant = true end

                        if not relevant then
                            return 1
                        end

                        if fraction < bestFraction then
                            bestFraction = fraction
                            bestOther = other
                            bestCls = cls
                            bestX, bestY = x, y
                        end

                        return 1
                    end)
                end

                if bestOther then
                    local cls = bestCls
                    local other = bestOther

                    if cls == "EnemyShoulder" then
                        if other.owner and not other.owner.frozen then
							if collider.collision_class == "Bullet_Player" then
								scm:add("kill", other.owner)
							end
                            other.owner:kill(math.atan2(vy, vx))
                        end
                        shouldDestroy = true

                    elseif cls == "Player" then
                        if (settings.GOD_MODE == 0 or settings.GOD_MODE == 2) then
                            if other.owner and not other.owner.isDashing then
                                other.owner:kill(math.atan2(vy, vx))
                                shouldDestroy = true
                            end
                        else
                            shouldDestroy = true
                        end

                    elseif cls == "Glass" and other.owner and not other.owner.broken then
                        other.owner:broke()
                    elseif cls == "Door" then
                        if other.body then
                            local impulse = settings.BULLET_IMPULSE
                            local ndx, ndy = 0, 0
                            local speed = math.sqrt(speedSq)
                            if speed > 1e-4 then
                                ndx, ndy = vx / speed, vy / speed
                            else
                                ndx = dx ~= 0 and dx / mvLen or 0
                                ndy = dy ~= 0 and dy / mvLen or 0
                            end
                            other.body:applyLinearImpulse(ndx * impulse, ndx * 0)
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
                hf.removeByIndex(bullets, i)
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
        if not isDestroyedSafe(collider) then
            local x, y = collider:getPosition()

            if x > camX - buffer and x < camX + screenW / zoom + buffer and
               y > camY - buffer and y < camY + screenH / zoom + buffer then

                local angle = collider:getAngle()
                love.graphics.draw(
                    self.bulletImage, x, y, angle,
                    0.3, 0.6,
                    self.bulletImage:getWidth() / 2, self.bulletImage:getHeight() / 2
                )
            end
        end
    end

    camera:detach()
end

function BulletManager:shoot(world, fromX, fromY, angle, owner, weapon, shootAngle, shootBullets, friendlyFire)
    local function createBullet(bulletAngle, speed)
        local dx = math.cos(bulletAngle - math.pi / 2)
        local dy = math.sin(bulletAngle - math.pi / 2)

        local bw = settings.BULLET_SIZE[1]
        local bh = settings.BULLET_SIZE[2]
		
		collider = world:newRectangleCollider(fromX, fromY, bw, bh)
		collider:setPosition(fromX, fromY)
        collider:setCollisionClass(friendlyFire and "Bullet" or "Bullet_" .. owner.name)
        collider:setLinearVelocity(dx * speed, dy * speed)
        collider:setType("dynamic")
        collider:setGravityScale(0)
        collider:setSensor(true)
        collider:setFixedRotation(true)
        collider:setAngle(bulletAngle)

        collider.weapon = weapon

        table.insert(self.bullets, { collider = collider, prevX = owner.x, prevY = owner.y, w = bw, h = bh })
    end

    if shootAngle and shootBullets then
        local halfSector = shootAngle / 2
        for i = 1, (shootBullets == 1 and 1 or shootBullets - 1) do
            local randomOffset = love.math.random() * shootAngle - halfSector
            local randomSpeedK = 0.6 + love.math.random() * 0.4

            createBullet(angle + math.rad(randomOffset), settings.BULLET_SPEED * randomSpeedK)
        end
    end

    if shootBullets ~= 1 then
        createBullet(angle, settings.BULLET_SPEED)
    end
end

function BulletManager:hasBullets(bulletType)
    if not bulletType then
        return #self.bullets ~= 0
    end

    local className = "Bullet_" .. bulletType

    for i = 1, #self.bullets do
        local entry = self.bullets[i]
        local collider = entry.collider

        if not isDestroyedSafe(collider) and collider.collision_class == className then
            return true
        end
    end

    return false
end

function BulletManager:destroy()
    for i = #self.bullets, 1, -1 do
        local entry = self.bullets[i]
        local collider = entry.collider
        if collider and not isDestroyedSafe(collider) then
            collider:destroy()
        end
        hf.removeByIndex(self.bullets, i)
    end
end

return BulletManager
