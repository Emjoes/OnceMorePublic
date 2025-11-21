local CorpseManager = {
    corpses = {},
    corpseImages = {},
    corpseImageDatas = {},
    corpseQuads = {},
    tileSize = 64,
    scale = 0.75,
}

local function getRectCorners(cx, cy, w, h, r)
    local hw, hh = w * 0.5, h * 0.5
    local c, s = math.cos(r), math.sin(r)
	
    local pts = {
        {-hw, -hh},
        { hw, -hh},
        { hw,  hh},
        {-hw,  hh},
    }

    local out = {}
    for i = 1, 4 do
        local lx, ly = pts[i][1], pts[i][2]
        local rx = cx + lx * c - ly * s
        local ry = cy + lx * s + ly * c
        out[i] = { x = rx, y = ry }
    end

    return out
end

local function getExtremeCorner(cx, cy, w, h, r, axis, mode)
    axis = axis and axis:lower() or "x"
    mode = mode and mode:lower() or "max"

    local corners = getRectCorners(cx, cy, w, h, r)
    local bestIdx = 1
    local bestVal = (axis == "y") and corners[1].y or corners[1].x

    for i = 2, 4 do
        local val = (axis == "y") and corners[i].y or corners[i].x
        if mode == "max" then
            if val > bestVal then
                bestVal = val
                bestIdx = i
            end
        else
            if val < bestVal then
                bestVal = val
                bestIdx = i
            end
        end
    end

    return bestVal
end

function CorpseManager:create(world, name, x, y, angle, inplace, speed, shader)
    if not self.corpseImages[name] then
        local path = "assets/gfx/imgs/entities/" .. name .. "_bodies.png"
        self.corpseImages[name] = imgs[path]
        self.corpseImageDatas[name] = imgsdata[path]
    end

    if not self.corpseQuads[name] then
        local pose = settings.BODY_POSES.corpse
        local quad = love.graphics.newQuad(
            (pose[2] - 1) * CorpseManager.tileSize, (pose[1] - 1) * CorpseManager.tileSize,
            CorpseManager.tileSize, CorpseManager.tileSize,
            self.corpseImages[name]:getDimensions()
        )
        self.corpseQuads[name] = quad
    end

    local corpse = {}
    local b = hf.getQuadBounds(self.corpseImageDatas[name], self.corpseQuads[name])
    local w, h = b.width * CorpseManager.scale, b.height * CorpseManager.scale

    corpse.name = name
    corpse.angle = angle + math.pi / 2
    corpse.image = self.corpseImages[name]
    corpse.quad = self.corpseQuads[name]
	corpse.shader = shader

    local dx, dy = 0, h / 2
    local offsetX = dx * math.cos(angle + math.pi / 2) - dy * math.sin(angle + math.pi / 2)
    local offsetY = dx * math.sin(angle + math.pi / 2) + dy * math.cos(angle + math.pi / 2)

    local cx = x - offsetX
    local cy = y - offsetY

    local ww = w / 2 - 2
    local hh = h / 2 - 2

    corpse.spawnX = x
    corpse.spawnY = y

    corpse.body = world:newRectangleCollider(
        inplace and x - ww or cx - ww,
        inplace and y - hh or cy - hh,
        ww * 2, hh * 2
    )
	corpse.width = ww * 2
	corpse.height = hh * 2

    corpse.body:setType("dynamic")
    corpse.body:setCollisionClass("Corpse")
    corpse.body:setFixedRotation(true)
    corpse.body:setLinearDamping(8)
    corpse.body:setRestitution(0.2)

    if not inplace then
        corpse.body:setLinearVelocity(
            (speed or settings.CORPSE_VELOCITY) * math.cos(angle),
            (speed or settings.CORPSE_VELOCITY) * math.sin(angle)
        )
    end
    corpse.body:setAngle(angle + math.pi / 2)

    corpse.body:setPreSolve(function(corpseCollider, other, contact)
        local otherClass = other.collision_class
        if otherClass == "Wall" 
				or otherClass == "Glass" 
				or otherClass == "Door" and other.owner.closed
				or otherClass == "Hole"	then
				
			contact:setEnabled(false)
        end
    end)
	
	self:checkEnters(corpse, true)

    table.insert(self.corpses, corpse)
	
    return corpse
end

function CorpseManager:isStopped(corpse)
	local vx, vy = corpse.body:getLinearVelocity()
	local av = corpse.body:getAngularVelocity()
	local speed = math.sqrt(vx * vx + vy * vy)

	return speed < 0.01 and math.abs(av) < 0.01
end

function CorpseManager:stopMovement(corpse)
	corpse.body:setLinearVelocity(0, 0)
	corpse.body:setAngularVelocity(0)
	corpse.body:setType("static")
	corpse.body:setActive(false)
end

function CorpseManager:update(dt)
    for _, corpse in ipairs(self.corpses) do
		if not self:isStopped(corpse) then
			self:checkEnters(corpse, false)
		elseif not corpse.body:getType() == "static" then
			self:stopMovement(corpse)
		end
    end
end

function CorpseManager:checkEnters(corpse, firstTime)
	local checkClasses = {"Wall", "Glass", "Door", "Hole", "Object"}

	local function checkEnter(corpse, other)
		if not (other.collision_class == "Door" and other.owner and other.owner.name == "Door" and not other.owner.closed
				or other.collision_class == "Door" and other.owner and other.owner.name == "Autodoor" and (other.owner.isOpen or not other.owner.forced)
				or other.collision_class == "Object" and other.owner and other.owner.layer == "lower") then

			local cx_now, cy_now = corpse.body:getPosition()
			local ox, oy, ohw, ohh = other:getX(), other:getY(), other.width, other.height
			if ox and oy and ohw and ohh then
				local shift = 1
				local horizontal = ohw >= ohh
				if ohw == ohh and other.corpseCheck ~= nil then
					horizontal = other.corpseCheck
				end
				
				local corner, edge, targetX, targetY 
				if horizontal then
					corner = getExtremeCorner(cx_now, cy_now, corpse.width, corpse.height, corpse.angle, "y", corpse.spawnY < oy and "max" or "min")
					edge = corpse.spawnY < oy and (oy - ohh / 2) or (oy + ohh / 2)
					targetX = cx_now
					targetY = cy_now + edge - corner + ((corpse.spawnY < oy) and -shift or shift)
				else
					corner = getExtremeCorner(cx_now, cy_now, corpse.width, corpse.height, corpse.angle, "x", corpse.spawnX < ox and "max" or "min")
					edge = corpse.spawnX < ox and (ox - ohw / 2) or (ox + ohw / 2)
					targetX = cx_now + edge - corner + ((corpse.spawnX < ox) and -shift or shift)
					targetY = cy_now
				end

				corpse.body:setPosition(targetX, targetY)
				self:stopMovement(corpse)
			end
		end
	end

	if firstTime then
		local c = getRectCorners(corpse.body:getX(), corpse.body:getY(), corpse.width, corpse.height, corpse.angle)
		local cols = corpse.body.world:queryPolygonArea({c[1].x, c[1].y, c[2].x, c[2].y, c[3].x, c[3].y, c[4].x, c[4].y}, checkClasses)
		
		for _, other in ipairs(cols) do
			checkEnter(corpse, other)
		end
	else
		for _, col in ipairs(checkClasses) do
			if corpse.body:enter(col) then
				local other = corpse.body:getEnterCollisionData(col).collider
				checkEnter(corpse, other)
			end
		end
	end
end

function CorpseManager:draw(camera, shader)
    camera:attach()

    local zoom = settings.ZOOM

    local screenW, screenH = canvas:getDimensions()
    local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
    local buffer = 16

    for _, corpse in ipairs(self.corpses) do
        local x, y = corpse.body:getPosition()
        local angle = corpse.body:getAngle()
		
		local shd = false
		if corpse.shader then
			shd = true
		end

        if shd == shader 
				and x > camX - buffer and x < camX + screenW / zoom + buffer
				and y > camY - buffer and y < camY + screenH / zoom + buffer then

            love.graphics.draw(
                corpse.image,
                corpse.quad,
                x, y,
                angle,
                CorpseManager.scale, CorpseManager.scale,
                CorpseManager.tileSize / 2, CorpseManager.tileSize / 2
            )
        end
    end

    camera:detach()
end

function CorpseManager:destroy()
    for _, corpse in ipairs(self.corpses) do
        if corpse.body and not corpse.body:isDestroyed() then
            corpse.body:destroy()
        end
    end
    self.corpses = {}
end

return CorpseManager
