local Timer = require "libraries.hump.timer"

local settings = require "config.settings"

local SniperLinesManager = {}

local lines = {}
local physicsWorld = nil
local getBlockersFunc = function() return {} end
local timer = Timer.new()

SniperLinesManager.color = {1, 1, 0, 0.6}
SniperLinesManager.lineWidth = 1

local function castRayWorldNearestWithInfo(sx, sy, ex, ey)
    if not physicsWorld then return nil end

    local nearestFraction = nil
    local hitX, hitY = nil, nil
    local hitCollider = nil

    local playerFraction = nil
    local playerHitX, playerHitY = nil, nil
    local playerCollider = nil

    local function callback(fixture, x, y, nx, ny, fraction)
        local userdata = fixture:getUserData()
        if userdata and userdata.collision_class then
            local cls = userdata.collision_class
            if cls == "Door" or cls == "Wall" then
                if nearestFraction == nil or fraction < nearestFraction then
                    nearestFraction = fraction
                    hitX = x
                    hitY = y
                    hitCollider = userdata
                end
                return fraction
            elseif cls == "Player" then
                if userdata.owner and not userdata.owner.isDashing then
                    if playerFraction == nil or fraction < playerFraction then
                        playerFraction = fraction
                        playerHitX = x
                        playerHitY = y
                        playerCollider = userdata
                    end
                end
                return 1
            end
        end
        return 1
    end

    physicsWorld:rayCast(sx, sy, ex, ey, callback)

    return hitX, hitY, nearestFraction, hitCollider, playerHitX, playerHitY, playerFraction, playerCollider
end

function SniperLinesManager.init(world, blockersFunc)
    physicsWorld = world or nil
    getBlockersFunc = blockersFunc or getBlockersFunc
    for i = 1, #lines do lines[i].active = false end
    lines = {}
    timer = Timer.new()
end

function SniperLinesManager.add(x1, x2, fixed, orientation, dir, time, timeExclude, shootCooldown)
    local a, b = x1, x2

    local beamDir = (dir == -1) and -1 or 1
    local line = {
        a = a,
        b = b,
        fixed = fixed,
        orientation = orientation,
        sweepDir = 1,
        beamDir = beamDir,
        baseTime = time or 0.8,
        pos = a,
        active = true,
        maxRange = 2000,
        hitX = nil,
        hitY = nil,
        shootCooldown = shootCooldown or 0.5,
        tween = nil,
        stopped = false,
        timeExclude = timeExclude,
    }

    if x1 ~= x2 then
        local function startTween()
            if not line.active or line.stopped then return end

            local target = (line.sweepDir == 1) and line.b or line.a
            local tweenTime = line.baseTime

            if tweenTime < 0.05 then tweenTime = 0.05 end

            local t = timer:tween(tweenTime, line, { pos = target }, "in-out-quad", function()
                if not line.active or line.stopped then
                    line.tween = nil
                    return
                end

                line.sweepDir = -line.sweepDir
                line.tween = nil

                startTween()
            end)

            line.tween = t
        end

        startTween()
    end

    table.insert(lines, line)

    return #lines
end

function SniperLinesManager.destroy()
    for i = 1, #lines do lines[i].active = false end
    lines = {}
    if timer then
        if type(timer.clear) == "function" then
            pcall(function() timer:clear() end)
        end
        timer = Timer.new()
    end
end

function SniperLinesManager.update(dt, gm)
    if timer and type(timer.update) == "function" then
        timer:update(dt)
    end

    for i = 1, #lines do
        local line = lines[i]
        if not line or not line.active then goto cont end

        local sx, sy, dx, dy
        if line.orientation == "horizontal" then
            sx = line.pos
            sy = line.fixed
            if line.beamDir >= 0 then dx, dy = 0, 1 else dx, dy = 0, -1 end
        else
            sx = line.fixed
            sy = line.pos
            if line.beamDir >= 0 then dx, dy = 1, 0 else dx, dy = -1, 0 end
        end

        local hitX, hitY = nil, nil
        local hitFraction = nil
        local hitCollider = nil

        local exWorld = sx + dx * line.maxRange
        local eyWorld = sy + dy * line.maxRange

        local hx, hy, fraction, collider, phx, phy, pf, pc = castRayWorldNearestWithInfo(sx, sy, exWorld, eyWorld)
        if hx and hy then
            hitX, hitY, hitFraction, hitCollider = hx, hy, fraction, collider
        else
            hitX = sx + dx * line.maxRange
            hitY = sy + dy * line.maxRange
            hitFraction = nil
            hitCollider = nil
        end

        line.hitX = hitX
        line.hitY = hitY

        if settings.GOD_MODE ~= 1 and settings.GOD_MODE ~= 3 and not gm.leaving and pc
                and pc.collision_class == "Player"
                and pc.owner and not pc.owner.isDashing and pc.owner:isAlive() then

            local playerBeforeObstacle = false
            if pf and (hitFraction == nil or pf < hitFraction) then
                playerBeforeObstacle = true
            end

            if playerBeforeObstacle then
                local player = pc.owner
                local tolerance = 2
                local closeEnough = false
                if line.orientation == "horizontal" then
                    if player.x and type(player.x) == "number" then
                        if math.abs(sx - player.x) <= tolerance then
                            closeEnough = true
                        end
                    end
                else
                    if player.y and type(player.y) == "number" then
                        if math.abs(sy - player.y) <= tolerance then
                            closeEnough = true
                        end
                    end
                end

                if closeEnough then
                    local glassBroken = false

                    physicsWorld:rayCast(sx, sy, phx, phy, function(fixture, x, y, nx, ny, fraction)
                        local ud = fixture:getUserData()

                        if ud and ud.collision_class == "Glass" and not ud.owner.broken then
                            ud.owner:broke(true)
                            glassBroken = true
                        end

                        return 1
                    end)

                    if glassBroken then
                        gm:playSound("entities/glass")
                    end

                    player:kill(math.atan2(dy, dx))

                    gm:shakeCamera()
                    gm:playSound("weapons/rifle_sniper")

                    if line.tween then
                        timer:cancel(line.tween)
                        line.tween = nil
                    end
                end
            end
        end

        ::cont::
    end
end

function SniperLinesManager.draw(camera, timeExclude)
    camera:attach()

    love.graphics.push()
    love.graphics.setLineWidth(SniperLinesManager.lineWidth)
    love.graphics.setColor(unpack(SniperLinesManager.color))

    for i = 1, #lines do
        local line = lines[i]

        if not line or not line.active then goto cont end

        local timeEx = false
        if line.timeExclude then
            timeEx = true
        end

        if timeEx ~= timeExclude then goto cont end

        local sx, sy
        if line.orientation == "horizontal" then
            sx = line.pos
            sy = line.fixed
        else
            sx = line.fixed
            sy = line.pos
        end

        local hx = line.hitX
        local hy = line.hitY

        if not hx or not hy then
            if line.orientation == "horizontal" then
                if line.beamDir >= 0 then hx, hy = sx, sy + line.maxRange else hx, hy = sx, sy - line.maxRange end
            else
                if line.beamDir >= 0 then hx, hy = sx + line.maxRange, sy else hx, hy = sx - line.maxRange, sy end
            end
        end

        love.graphics.line(sx, sy, hx, hy)
        ::cont::
    end

    love.graphics.setColor(1,1,1,1)
    love.graphics.pop()

    camera:detach()
end

function SniperLinesManager.hasLines()
    return #lines ~= 0
end

return SniperLinesManager
