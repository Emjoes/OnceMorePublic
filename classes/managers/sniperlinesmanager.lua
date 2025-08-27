local Timer = require "libraries.hump.timer"

local SniperLinesManager = {}

local lines = {}
local physicsWorld = nil
local getBlockersFunc = function() return {} end

SniperLinesManager.color = {1, 1, 0, 0.6}
SniperLinesManager.lineWidth = 1

local function rayAABB(sx, sy, dx, dy, rx, ry, rw, rh)
    local eps = 1e-9
    local tx1 = (rx - sx) / (dx == 0 and eps or dx)
    local tx2 = (rx + rw - sx) / (dx == 0 and eps or dx)
    local tmin = math.min(tx1, tx2)
    local tmax = math.max(tx1, tx2)

    local ty1 = (ry - sy) / (dy == 0 and eps or dy)
    local ty2 = (ry + rh - sy) / (dy == 0 and eps or dy)
    local tymin = math.min(ty1, ty2)
    local tymax = math.max(ty1, ty2)

    local tnear = math.max(tmin, tymin)
    local tfar = math.min(tmax, tymax)

    if tfar >= 0 and tnear <= tfar then
        return tnear, tfar
    end
    return nil
end

local function rayCircle(sx, sy, dx, dy, cx, cy, r)
    local ox = sx - cx
    local oy = sy - cy
    local a = dx*dx + dy*dy
    local b = 2 * (dx*ox + dy*oy)
    local c = ox*ox + oy*oy - r*r
    local disc = b*b - 4*a*c
    if disc < 0 then return nil end
    local sqrtD = math.sqrt(disc)
    local t1 = (-b - sqrtD) / (2*a)
    local t2 = (-b + sqrtD) / (2*a)
    local t = nil
    if t1 >= 0 and t2 >= 0 then t = math.min(t1, t2)
    elseif t1 >= 0 then t = t1
    elseif t2 >= 0 then t = t2
    end
    return t
end

local function castRayToBlockersFallback(sx, sy, dx, dy, maxRange, blockers)
    local nearestT = nil
    local hitX, hitY = nil, nil
    for i = 1, #blockers do
        local b = blockers[i]
        if not b then goto cont end
        if b.shape == "rect" then
            local tnear, tfar = rayAABB(sx, sy, dx, dy, b.x, b.y, b.w, b.h)
            if tnear and tnear >= 0 and tnear <= maxRange then
                if (nearestT == nil) or (tnear < nearestT) then
                    nearestT = tnear
                    hitX = sx + dx * tnear
                    hitY = sy + dy * tnear
                end
            end
        elseif b.shape == "circle" then
            local t = rayCircle(sx, sy, dx, dy, b.x, b.y, b.r)
            if t and t >= 0 and t <= maxRange then
                if (nearestT == nil) or (t < nearestT) then
                    nearestT = t
                    hitX = sx + dx * t
                    hitY = sy + dy * t
                end
            end
        end
        ::cont::
    end
    if nearestT then
        return hitX, hitY, nearestT
    end
    return nil
end

local function castRayWorldNearestWithInfo(sx, sy, ex, ey)
    if not physicsWorld then return nil end

    local nearestFraction = 1.1
    local hitX, hitY = nil, nil
    local hitCollider = nil

    local function callback(fixture, x, y, nx, ny, fraction)
        local ok = false
        local userdata = fixture:getUserData()
        if userdata and userdata.collision_class then
            if userdata.collision_class == "Door" or userdata.collision_class == "Wall" or userdata.collision_class == "Enemy" then
                ok = true
            elseif userdata.collision_class == "Player" then
                if userdata.owner and not userdata.owner.isDashing then
                    ok = true
                end
            end
        end

        if ok and fraction < nearestFraction then
            nearestFraction = fraction
            hitX = x
            hitY = y
            hitCollider = userdata
            return fraction
        end
        return 1
    end

    physicsWorld:rayCast(sx, sy, ex, ey, callback)

    if hitX then
        return hitX, hitY, nearestFraction, hitCollider
    end
    return nil
end

function SniperLinesManager.init(world, blockersFunc)
    physicsWorld = world or nil
    getBlockersFunc = blockersFunc or getBlockersFunc
    for i = 1, #lines do lines[i].active = false end
    lines = {}
end

function SniperLinesManager.add(x1, x2, fixed, orientation, dir, time, shootCooldown)
    local a, b = x1, x2
    if a > b then a, b = b, a end

    local beamDir = (dir == -1) and -1 or 1
    local line = {
        a = a,
        b = b,
        fixed = fixed,
        orientation = orientation,
        sweepDir = 1,
        beamDir = beamDir,
        time = time or 0.8,
        pos = a,
        active = true,
        maxRange = 2000,
        hitX = nil,
        hitY = nil,
        shootCooldown = shootCooldown or 0.5,
	    tween = nil,
	    stopped = false,
	}

	local function startTween()
		if not line.active or line.stopped then return end
		
		local target = (line.sweepDir == 1) and line.b or line.a
		
		local t = Timer.tween(line.time, line, { pos = target }, "in-out-quad", function()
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
    table.insert(lines, line)
	
    return #lines
end

function SniperLinesManager.destroy()
    for i = 1, #lines do lines[i].active = false end
    lines = {}
end

function SniperLinesManager.update(dt, gm)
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

        if physicsWorld then
            local exWorld = sx + dx * line.maxRange
            local eyWorld = sy + dy * line.maxRange
            local hx, hy, fraction, collider = castRayWorldNearestWithInfo(sx, sy, exWorld, eyWorld)
            if hx and hy then
                hitX, hitY, hitFraction, hitCollider = hx, hy, fraction, collider
            end
        end

        if not hitX then
            local blockers = getBlockersFunc() or {}
            local bx, by, bt = castRayToBlockersFallback(sx, sy, dx, dy, line.maxRange, blockers)
            if bx and by then
                hitX, hitY, hitFraction = bx, by, bt
                hitCollider = nil
            end
        end

        if not hitX then
            hitX = sx + dx * line.maxRange
            hitY = sy + dy * line.maxRange
            hitFraction = nil
            hitCollider = nil
        end

        line.hitX = hitX
        line.hitY = hitY

		if hitCollider and hitCollider.collision_class == "Player"
		   and hitCollider.owner and not hitCollider.owner.isDashing and hitCollider.owner:isAlive() then
		   
			local player = hitCollider.owner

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
				player:kill(math.atan2(dy, dx))

				gm:shakeCamera()
				gm:playSound("weapons/rifle_sniper")

				if line.tween then
					Timer.cancel(line.tween)
					line.tween = nil
				end
			end
		end

        ::cont::
    end
end

function SniperLinesManager.draw(camera)
    camera:attach()

    love.graphics.push()
    love.graphics.setLineWidth(SniperLinesManager.lineWidth)
    love.graphics.setColor(unpack(SniperLinesManager.color))

    for i = 1, #lines do
        local line = lines[i]
        if not line or not line.active then goto cont end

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

return SniperLinesManager
