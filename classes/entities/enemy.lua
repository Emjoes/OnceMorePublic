local TileSheet = require "classes.helpers.tilesheet"
local SimpleAnimation = require "classes.helpers.simpleanimation"

local am = require "classes.managers.audiomanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local Enemy = {}
Enemy.__index = Enemy

function Enemy:new(world, number, r, c, map, behavior, cycle, rotation, tileWidth, tileHeight)
    local self = setmetatable({}, Enemy)
	
    self.width = 64
    self.height = 64
	
    self.scale = 0.75
	
	self.frameDurationWalk = 0.07
	
	self.name = "Enemy"
	self.number = "enemy_" .. string.format("%02d", number)
	self.imagesPath = "assets/gfx/imgs/entities/enemies/"

	self.legsAnimation = SimpleAnimation:new(self.imagesPath .. self.number .. "_legs.png", self.frameDurationWalk, self.width, self.height)
	self.bodySheet = TileSheet:new(self.imagesPath .. self.number .. "_bodies.png", self.width, self.height)

	self.bodyPos = settings.BODY_POSES.unarmed
	
	self.map = map
	
    self.tileWidth = tileWidth or 16
    self.tileHeight = tileHeight or 16
    self.x = (c - 0.5) * self.tileWidth
    self.y = (r - 0.5) * self.tileHeight
    self.rotation = rotation or 0
    self.legsRotation = 0
	
	self.walkSpeed = settings.ENEMY_WALK_SPEED
	self.runSpeed = settings.ENEMY_RUN_SPEED
	self.hearPlayerRadius = settings.ENEMY_HEAR_PLAYER_RADIUS
	self.hearBulletRadius = settings.ENEMY_HEAR_BULLET_RADIUS
	self.visionRadius = settings.ENEMY_VISION_RADIUS
	self.visionAngle = math.rad(settings.ENEMY_VISION_ANGLE)

    self.collider = world:newCircleCollider(self.x, self.y, settings.ENEMY_HITBOX_RADIUS)
    self.collider:setCollisionClass("Enemy")
    self.collider:setFixedRotation(true)
    self.collider:setType("dynamic")
    self.collider:setMass(0.5)
    self.collider:setGravityScale(0)
	self.collider.owner = self

    self.behavior = behavior or {}
    self.cycle = cycle or true
    self.step = 1
    self.timer = 0
	
	self.triggerPos = nil
    self.targetPos = nil
	self.goToTriggerDelay = settings.ENEMY_REACTION_TIME
	
    self.prevX = self.x
    self.prevY = self.y
	
    self.distanceTraveled = 0
    self.frameDistance = 4
	
    return self
end

function Enemy:computePathTo(target)
    local sx, sy = math.ceil(self.x / self.tileWidth), math.ceil(self.y / self.tileHeight)
    local tx, ty = math.ceil(target.x / self.tileWidth), math.ceil(target.y / self.tileHeight)
    return self:pathfind({ sy, sx }, { ty, tx })
end

function Enemy:pathfind(start, goal)
    local map = self.map
	
	local function isInsideMap(r, c)
        return map[r] and map[r][c]
    end

    local startInside = isInsideMap(start[1], start[2])
    local realStart = start

    if not startInside then
        local nearest = self:findNearestMapBorderCell(start[1], start[2])
        if nearest then
            realStart = nearest
        else
            return {}
        end
    end

    local directions = {
        { dr = -1, dc = 0, dir = "up", opp = "down" },
        { dr = 1, dc = 0, dir = "down", opp = "up" },
        { dr = 0, dc = -1, dir = "left", opp = "right" },
        { dr = 0, dc = 1, dir = "right", opp = "left" }
    }

    local function neighbors(row, col)
        local n = {}
        for _, d in ipairs(directions) do
            local newRow, newCol = row + d.dr, col + d.dc
            if map[row] and map[row][col] and map[newRow] and map[newRow][newCol] then
                if map[row][col][d.dir] and map[newRow][newCol][d.opp] then
                    table.insert(n, { newRow, newCol })
                end
            end
        end
        return n
    end

    local function hash(row, col)
        return row .. "," .. col
    end

    local frontier = { realStart }
    local cameFrom = {}
    local visited = {}

    cameFrom[hash(realStart[1], realStart[2])] = nil
    visited[hash(realStart[1], realStart[2])] = true

    while #frontier > 0 do
        local current = table.remove(frontier, 1)
        local row, col = current[1], current[2]

        if row == goal[1] and col == goal[2] then break end

        for _, next in ipairs(neighbors(row, col)) do
            local nextRow, nextCol = next[1], next[2]
            local key = hash(nextRow, nextCol)
            if not visited[key] then
                table.insert(frontier, { nextRow, nextCol })
                cameFrom[key] = { row, col }
                visited[key] = true
            end
        end
    end

    local path = {}
    local current = goal
    while current do
        table.insert(path, 1, current)
        current = cameFrom[hash(current[1], current[2])]
    end

    if #path == 0 or path[1][1] ~= realStart[1] or path[1][2] ~= realStart[2] then
        return {}
    end

    local function cellCenter(row, col)
        return (col - 0.5) * self.tileWidth, (row - 0.5) * self.tileHeight
    end
	
	if not startInside then
        table.insert(path, 1, start)
    end

    local optimized = {}
    table.insert(optimized, path[1])
    local i = 1

    self.debugRays = {}

    while i <= #path do
        local j = i + 1
        local best = i + 1

        local x1, y1 = cellCenter(path[i][1], path[i][2])

        while j <= #path do
            local x2, y2 = cellCenter(path[j][1], path[j][2])
            local hasObstacle = false

            table.insert(self.debugRays, { x1 = x1, y1 = y1, x2 = x2, y2 = y2, blocked = false })

            self.collider.world:rayCast(x1, y1, x2, y2, function(fixture)
				local collider = fixture:getUserData()
				local classes = { Wall = true, Glass = true, Door = true }
				if collider and classes[collider.collision_class] then
                    hasObstacle = true
                    return 0
                end
                return 1
            end)

            if hasObstacle then
                self.debugRays[#self.debugRays].blocked = true
                break
            end

            best = j
            j = j + 1
        end
		
		if path[best] then
			table.insert(optimized, path[best])
		end
        i = best
    end
	
    return optimized
end

function Enemy:findNearestMapBorderCell(row, col)
    local bestDist = math.huge
    local bestCell = nil

    for r = 1, #self.map do
        for c = 1, #self.map[1] do
            if self.map[r][c] then
                if r == 1 or r == #self.map or c == 1 or c == #self.map[1] then
                    local dx = c - col
                    local dy = r - row
                    local dist = dx * dx + dy * dy
                    if dist < bestDist then
                        bestDist = dist
                        bestCell = { r, c }
                    end
                end
            end
        end
    end
    return bestCell
end

function Enemy:animateLegs(vx, vy)
    self.legsRotation = math.atan2(vy, vx) + math.pi / 2
	
    local ddx = self.x - self.prevX
    local ddy = self.y - self.prevY
    self.distanceTraveled = self.distanceTraveled + math.sqrt(ddx * ddx + ddy * ddy)

    if self.distanceTraveled >= self.frameDistance then
        self.distanceTraveled = 0
        self.legsAnimation.currentFrame = (self.legsAnimation.currentFrame % #self.legsAnimation.frames) + 1
    end

    self.prevX = self.x
    self.prevY = self.y
end

function Enemy:makeWalk(current)
    local targetRow, targetCol = current[2], current[3]
    local targetX = (targetCol - 0.5) * self.tileWidth
    local targetY = (targetRow - 0.5) * self.tileHeight

    if not self.path then
        local hasObstacle = false
		
		if self.x == targetX and self.y == targetY then
			hasObstacle = false
		else
			self.collider.world:rayCast(self.x, self.y, targetX, targetY, function(fixture)
				local collider = fixture:getUserData()
				local classes = { Wall = true, Glass = true, Door = true }
				if collider and classes[collider.collision_class] then
					hasObstacle = true
					return 0
				end
				return 1
			end)
		end

        if hasObstacle then
            self.path = self:computePathTo({ x = targetX, y = targetY })
            self.pathStep = 2
        else
            self.path = nil
        end
    end

    if not self.path then
        local dx = targetX - self.x
        local dy = targetY - self.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist < 1 then
            self.collider:setLinearVelocity(0, 0)
			self.collider:setType("static")
			self.collider:setPosition(targetX, targetY)
            self.step = self.step + 1
            self.path = nil
        else
            local speed = current[4] or self.walkSpeed
            local vx = dx / dist * speed
            local vy = dy / dist * speed
            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self:animateLegs(vx, vy)
            self.rotation = math.atan2(dy, dx) + math.pi / 2
        end
        return
    end

    if self.path and self.pathStep <= #self.path then
        local tile = self.path[self.pathStep]
        local stepX = (tile[2] - 0.5) * self.tileWidth
        local stepY = (tile[1] - 0.5) * self.tileHeight
        local dx = stepX - self.x
        local dy = stepY - self.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist < 1 then
			self:stopMoving()
            self.pathStep = self.pathStep + 1
        else
            local speed = current[4] or self.walkSpeed
            local vx = dx / dist * speed
            local vy = dy / dist * speed
            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self:animateLegs(vx, vy)
            self.rotation = math.atan2(dy, dx) + math.pi / 2
        end
    else
        self.path = nil
        self.pathStep = nil
    end
end

function Enemy:makeTurn(current, dt)
    local targetDeg = current[2]
    local time = current[3]

    local targetRad = math.rad(targetDeg)
    local diff = (targetRad - self.rotation + math.pi) % (2 * math.pi) - math.pi

    if not time or time == 0 then
        self.rotation = targetRad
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
            self.step = self.step + 1
        end
    end
end

function Enemy:makeStay(current, dt)
    if current[2] == -1 then
        self:stopMoving()
        return
    end

    self.timer = self.timer + dt
    self:stopMoving()

    if self.timer >= current[2] then
        self.timer = 0
        self.step = self.step + 1
    end
end

function Enemy:checkHearingBullet()
	local x, y = self.collider:getPosition()
	local collisions = self.collider.world:queryCircleArea(x, y, self.hearBulletRadius, { "Bullet_Player" })

	for _, col in ipairs(collisions) do
		local class = col.collision_class
		local vx, vy = col:getLinearVelocity()
		local tx, ty = col:getPosition()
		
		local blocked = false
		self.collider.world:rayCast(x, y, tx, ty, function(fixture)
			local cdata = fixture:getUserData()
			local cls = cdata and cdata.collision_class
			if cls == "Wall" or cls == "Door" or cls == "Glass" then
				blocked = true
				return 0
			end
			return 1
		end)
		
		if (self.triggerType ~= "Player" or self.triggerReachedTime ~= nil) and self.lastHeardBullet ~= col and (not blocked or math.random(100) < settings.ENEMY_HEAR_CHANCE) then
			local cx, cy = self:limitBounds(tx, ty)
			self.triggerPos = { x = cx, y = cy }
			self.triggerType = "Bullet_Player"
			self.lastHeardBullet = col
			self.targetPos = nil

			local c, r = math.ceil(self.triggerPos.x / self.tileWidth), math.ceil(self.triggerPos.y / self.tileHeight)
			if self.path and self.path[#self.path] then
				local last = self.path[#self.path]
				local lastCol = math.ceil(last[1] / self.tileWidth)
				local lastRow = math.ceil(last[2] / self.tileHeight)

				if lastRow ~= r or lastCol ~= c then
					self.path = nil
					self.triggerReachedTime = nil
					self.targetPos = nil
				end
			end
		end
	end
end

function Enemy:checkHearingPlayer()
	local x, y = self.collider:getPosition()
	local collisions = self.collider.world:queryCircleArea(x, y, self.hearPlayerRadius, { "Player" })

	for _, col in ipairs(collisions) do
		local class = col.collision_class
		local vx, vy = col:getLinearVelocity()
		local tx, ty = col:getPosition()

		local blocked = false
		self.collider.world:rayCast(x, y, tx, ty, function(fixture)
			local cdata = fixture:getUserData()
			local cls = cdata and cdata.collision_class
			if cls == "Wall" or cls == "Door" or cls == "Glass" then
				blocked = true
				return 0
			end
			return 1
		end)
		
		if (vx ~= 0 or vy ~= 0) and not blocked then
			local cx, cy = self:limitBounds(tx, ty)
			self.triggerPos = { x = cx, y = cy }
			self.triggerType = "Player"
			self.lastHeardBullet = nil
			self.targetPos = nil

			local c, r = math.ceil(self.triggerPos.x / self.tileWidth), math.ceil(self.triggerPos.y / self.tileHeight)
			if self.path and self.path[#self.path] then
				local last = self.path[#self.path]
				local lastCol = math.ceil(last[1] / self.tileWidth)
				local lastRow = math.ceil(last[2] / self.tileHeight)

				if lastRow ~= r or lastCol ~= c then
					self.path = nil
					self.triggerReachedTime = nil
					self.targetPos = nil
				end
			end
		end
	end
end

function Enemy:limitBounds(cx, cy)
	local padding = 8
	
	local col = math.floor(cx / self.tileWidth) + 1
	local row = math.floor(cy / self.tileHeight) + 1

	local cell = self.map[row] and self.map[row][col]
	if not cell then return cx, cy end

	local left = (col - 1) * self.tileWidth
	local right = col * self.tileWidth
	local top = (row - 1) * self.tileHeight
	local bottom = row * self.tileHeight

	local newX, newY = cx, cy

	if not cell.left and newX < left + padding then
		newX = left + padding
	end
	if not cell.right and newX > right - padding then
		newX = right - padding
	end
	if not cell.up and newY < top + padding then
		newY = top + padding
	end
	if not cell.down and newY > bottom - padding then
		newY = bottom - padding
	end

	return newX, newY
end

function Enemy:checkVision()
	self.canShootPlayer = false

	local x, y = self.collider:getPosition()
	local viewAngle = self.rotation - math.pi / 2
	local halfFov = self.visionAngle / 2

	local results = self.collider.world:queryCircleArea(x, y, self.visionRadius, { "Player", "Bullet_Player" }, false)

	local closestPlayer = nil
	local closestBullet = nil

	for _, col in ipairs(results) do
		local cx, cy = col:getPosition()
		local dx, dy = cx - x, cy - y

		local angleTo = math.atan2(dy, dx)
		local diffAngle = math.abs((angleTo - viewAngle + math.pi) % (2 * math.pi) - math.pi)

		if diffAngle <= halfFov then
			local blocked = false
			self.collider.world:rayCast(x, y, cx, cy, function(fixture)
				local cls = fixture:getUserData() and fixture:getUserData().collision_class
				if cls == "Wall" or cls == "Glass" or cls == "Door" then
					blocked = true
					return 0
				end
				return 1
			end)

			if not blocked then
				if col.collision_class == "Player" then
					local tx, ty = self:limitBounds(cx, cy)
					closestPlayer = { x = tx, y = ty }
					break
				elseif col.collision_class == "Bullet_Player" and not closestPlayer and col ~= self.lastHeardBullet then
					local tx, ty = self:limitBounds(cx, cy)
					closestBullet = { x = tx, y = ty, col = col }
				end
			end
		end
	end

	if closestPlayer then
		local dist = (self.x - closestPlayer.x) ^ 2 + (self.y - closestPlayer.y) ^ 2
		self.canShootPlayer = dist <= settings.ENEMY_SHOOT_RADIUS ^ 2 
	
		self.triggerPos = closestPlayer
		self.triggerType = "Player"
		self.lastHeardBullet = nil
	elseif closestBullet then
		self.triggerPos = { x = closestBullet.x, y = closestBullet.y }
		self.triggerType = "Bullet_Player"
		self.lastHeardBullet = closestBullet.col
	end
	
	if self.triggerPos then
		local c, r = math.ceil(self.triggerPos.x / self.tileWidth), math.ceil(self.triggerPos.y / self.tileHeight)
		if self.path and self.path[#self.path] then
			local last = self.path[#self.path]
			local lastCol = math.ceil(last[1] / self.tileWidth)
			local lastRow = math.ceil(last[2] / self.tileHeight)

			if lastRow ~= r or lastCol ~= c then
				self.path = nil
				self.triggerReachedTime = nil
				self.targetPos = nil
			end
		end
	end
end

function Enemy:drawVisionCone(camera)
	if self:isAlive() then
		camera:attach()
		
		local x, y = self.collider:getPosition()
		local angle = self.rotation - math.pi / 2

		local radius = self.visionRadius
		local fov = self.visionAngle
		local segments = 32
		
		local lw = love.graphics.getLineWidth()
		love.graphics.setLineWidth(2 / camera.scale)

		love.graphics.setColor(1, 1, 1, 0.4)
		love.graphics.arc("line", x, y, radius, angle - fov / 2, angle + fov / 2, segments)
		love.graphics.setColor(1, 1, 1, 1)
		
		love.graphics.setLineWidth(lw)
		
		camera:detach()
	end
end

function Enemy:goToTrigger(dt)
    if not self.path and self.triggerPos then
        local tx, ty = self.triggerPos.x, self.triggerPos.y
        local hasObstacle = false
		
		if self.x == tx and self.y == ty then
			local hasObstacle = false
		else
			self.collider.world:rayCast(self.x, self.y, tx, ty, function(fixture)
				local class = fixture:getUserData() and fixture:getUserData().collision_class
				if class == "Wall" or class == "Door" or class == "Glass" then
					hasObstacle = true
					return 0
				end
				return 1
			end)
		end

        if hasObstacle then
            self.finalTarget = { x = tx, y = ty }
            self.path = self:computePathTo(self.finalTarget)
            self.pathStep = 2
        else
            self.targetPos = { x = tx, y = ty }
        end
    end

    if self.targetPos then
        local tx, ty = self.targetPos.x, self.targetPos.y
        local dx, dy = tx - self.x, ty - self.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist > 1 then
            local speed = self.runSpeed
            local vx = dx / dist * speed
            local vy = dy / dist * speed

            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self.rotation = math.atan2(dy, dx) + math.pi / 2
            self:animateLegs(vx, vy)

            self.triggerReachedTime = nil
        else
            self:stopMoving()
			
			if self.triggerReachedTime == nil then
				self.goToTriggerDelay = settings.ENEMY_REACTION_TIME
			end
			
            self.triggerReachedTime = (self.triggerReachedTime or 0) + dt

            if self.triggerReachedTime >= settings.ENEMY_TRIGGER_TIME then
                self:clearTrigger()
				self:clearTarget()
            end
        end

    elseif self.path and self.pathStep and self.pathStep <= #self.path then
        local tile = self.path[self.pathStep]
        local tx = (tile[2] - 0.5) * self.tileWidth
        local ty = (tile[1] - 0.5) * self.tileHeight
        local dx = tx - self.x
        local dy = ty - self.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist < 1 then
            self.pathStep = self.pathStep + 1
        else
            local speed = self.runSpeed
            local vx = dx / dist * speed
            local vy = dy / dist * speed

            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self.rotation = math.atan2(dy, dx) + math.pi / 2
            self:animateLegs(vx, vy)

            self.triggerReachedTime = nil
        end

    elseif self.finalTarget then
        self.targetPos = self.finalTarget
        self.finalTarget = nil
        self.path = nil
        self.pathStep = nil

    else
        self:stopMoving()
		self:clearTrigger()
		self:clearTarget()
    end
end

function Enemy:checkHearing()
	self:checkHearingBullet()
	self:checkHearingPlayer()
end

function Enemy:checkWeapon(dt)
	if self.weapon then
		self.weapon:update(dt)
		
		if not self.weapon:checkWall(world) then
			self:setBodyType(self.weapon.name)
		else
			self:setBodyType("unarmed")
		end
	end
end

function Enemy:clearTrigger()
	self.triggerPos = nil
	self.triggerType = nil
	self.triggerReachedTime = nil
	self.path = nil
	self.pathStep = nil
end

function Enemy:clearTarget()
	self.targetPos = nil
	self.step = 1
	self.timer = 0
end

function Enemy:stopMoving()
	self.collider:setLinearVelocity(0, 0)
	self.collider:setType("static")
	self.legsAnimation.currentFrame = 1
end

function Enemy:waitTrigger()
	self:stopMoving()
	self.triggerPos = {x = self.x, y = self.y}
end

function Enemy:update(player, params, state, dt)
    if self:isAlive() then
		self.x, self.y = self.collider:getPosition()
		
		if self.collider:enter("Player") then
			self:killPlayer(params.camera)
			if self:isKilled() then return end
		end
		
		self:checkWeapon(dt)
		
		if self.manualTarget then
			return self:manualMoving()
		end
		
		if state == "level" and not self.frozen then
			local lastTrigger = self.triggerPos
		
			self:checkHearing()
			self:checkVision()
			
			if self.canShootPlayer and self.weapon and not self.weapon:checkWall(params.world) then
				self.goToTriggerDelay = 0
				return self:tryShoot(player, params.camera, params.world)
			end
			
			if self.triggerPos then
				if lastTrigger == nil then
					self.goToTriggerDelay = settings.ENEMY_REACTION_TIME
				end
				
				local tx, ty = self.triggerPos.x, self.triggerPos.y
				local dx, dy = tx - self.x, ty - self.y
				local dist = math.sqrt(dx * dx + dy * dy)
				
				if self.goToTriggerDelay > 0 and dist > 1 then
					self.goToTriggerDelay = self.goToTriggerDelay - dt
				else
					if self.triggerType == "Player" and player:isKilled() then
						self:clearTrigger()
						self:clearTarget()
						return self:waitTrigger()
					else
						return self:goToTrigger(dt)
					end
				end
			end

			local current = self.behavior[self.step]
			if not current then
				if self.cycle then
					self:clearTarget()
					current = self.behavior[self.step]
				else
					return
				end
			end

			local action = current[1]

			if action == "stay" then
				self:makeStay(current, dt)
			elseif action == "turn" then
				self:makeTurn(current, dt)
			elseif action == "walk" then
				self:makeWalk(current)
			end
		end
	end
end

function Enemy:drawLegs(camera)
    if self:isAlive() then
		camera:attach()

		love.graphics.draw(
			self.legsAnimation.sheet.image,
			self.legsAnimation.frames[self.legsAnimation.currentFrame],
			self.x, self.y,
			self.legsRotation,
			self.scale, self.scale,
			self.width / 2, self.height / 2
		)

		camera:detach()
	end
end

function Enemy:drawBody(camera)
    if self:isAlive() then
		camera:attach()

		love.graphics.draw(
			self.bodySheet.image,
			self.bodySheet.tiles[self.bodyPos[1]][self.bodyPos[2]],
			self.x, self.y,
			self.rotation,
			self.scale, self.scale,
			self.width / 2, self.height / 2
		)

		camera:detach()
	end
end

function Enemy:drawPathfind(camera)
    camera:attach()
	
	local lw = love.graphics.getLineWidth()
	love.graphics.setLineWidth(2 / camera.scale)
		
	for _, ray in ipairs(self.debugRays) do
		love.graphics.setColor(ray.blocked and {1, 0, 0, 0.4} or {0, 1, 0, 0.4})
		love.graphics.line(ray.x1, ray.y1, ray.x2, ray.y2)
	end
	
	love.graphics.setLineWidth(lw)
	
	love.graphics.setColor(1, 1, 1)
	
    camera:detach()
end

function Enemy:setWeapon(weapon)
	self.weapon = weapon
	if weapon == nil then
		self.bodyPos = settings.BODY_POSES.unarmed
	else
		weapon.owner = self
		self.bodyPos = settings.BODY_POSES[weapon.name] or settings.BODY_POSES.pistol
	end
end

function Enemy:setNewWeapon(name)
	if name == nil then
		self:setWeapon(nil)
	else
		self:setWeapon(wm:createWeapon(name, self))
	end
	
	return self
end

function Enemy:tryShoot(player, camera, world)
	if not self.weapon or not player or not player:isAlive() then return end

	if self.weapon:canShoot(world) then
		self:stopMoving()
	
		local px, py = player.collider:getPosition()
		local ex, ey = self.collider:getPosition()

		local dx, dy = px - ex, py - ey
		self.rotation = math.atan2(dy, dx) + math.pi / 2

		self.weapon:tryShoot(camera, world)

		if self.weapon.ammo == 0 then
			self.weapon:drop()
			self:setWeapon(nil)
		end
	end
end

function Enemy:kill()
	self.collider:destroy()
	if self.weapon then
		self.weapon:drop()
	end
end

function Enemy:isAlive()
	return not self.collider:isDestroyed()
end

function Enemy:isKilled()
	return self.collider:isDestroyed()
end

function Enemy:manualTrigger(r, c, tr, reaction)
	local tx = (c - 0.5) * self.tileWidth
	local ty = (r - 0.5) * self.tileHeight

	local hasObstacle = false
	self.collider.world:rayCast(self.x, self.y, tx, ty, function(fixture)
		local class = fixture:getUserData() and fixture:getUserData().collision_class
		if class == "Wall" or class == "Door" or class == "Glass" then
			hasObstacle = true
			return 0
		end
		return 1
	end)

	self.triggerPos = { x = tx, y = ty }
	self.triggerType = tr
	self.lastHeardBullet = nil
	self.targetPos = nil
	self.finalTarget = nil
	
	if not reaction then
		self.goToTriggerDelay = 0
	end

	if hasObstacle then
		self.path = self:computePathTo(self.triggerPos)
		self.pathStep = 2
	else
		self.targetPos = { x = tx, y = ty }
	end
end

function Enemy:manualMove(r, c, speed, legsSpeed, wait)
	local tx = (c - 0.5) * self.tileWidth
	local ty = (r - 0.5) * self.tileHeight

	self.manualTarget = { x = tx, y = ty }
	self.manualSpeed = speed == "run" and self.runSpeed or speed == "walk" and self.walkSpeed or speed
	
	if legsSpeed then
		self.legsAnimation.frameDuration = legsSpeed
	end
	
	if wait then
		wait(function() return self.manualTarget == nil end)
	end
end

function Enemy:manualMoving()
	local tx, ty = self.manualTarget.x, self.manualTarget.y
	local dx, dy = tx - self.x, ty - self.y
	local dist = math.sqrt(dx * dx + dy * dy)

	if dist > 1 then
		local vx = dx / dist * self.manualSpeed
		local vy = dy / dist * self.manualSpeed

		self.collider:setLinearVelocity(vx, vy)
		self.collider:setType("dynamic")
		self.rotation = math.atan2(dy, dx) + math.pi / 2
		self:animateLegs(vx, vy)
	else
		self:stopMoving()
		self.manualTarget = nil
		self.manualSpeed = nil
		self.legsAnimation.frameDuration = self.frameDurationWalk
	end
end

function Enemy:killPlayer(camera)
	if options.video.shake == 1 then
		camera:shake(6, 0.25, options.video.fps)
	end
	
	am:play("assets/sfx/sounds/weapons/unarmed.wav")
	
	if settings.GOD_MODE == 1 then
		return self:kill()
	else 
		local data = self.collider:getEnterCollisionData("Player")
		if data.collider.owner:isAlive() then
			data.collider.owner:kill()
		end
	end
end

function Enemy:setPosition(r, c)
    local x = (c - 0.5) * self.tileWidth
    local y = (r - 0.5) * self.tileHeight

    self.x = x
    self.y = y
	
	if self:isAlive() then
		self.collider:setPosition(x, y)
        self.collider:setLinearVelocity(0, 0)
        self.collider:setType("static")
	end
end

function Enemy:setSpeed(walk, run)
	if walk then
		self.walkSpeed = walk
	end
	if run then
		self.runSpeed = run
	end
	
	return self
end

function Enemy:setFrozen(frozen)
	self.frozen = frozen
	
	return self
end

function Enemy:setBodyType(body)
	self.bodyPos = settings.BODY_POSES[body] or settings.BODY_POSES.pistol
	return self
end

return Enemy