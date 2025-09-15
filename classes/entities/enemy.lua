local TileSheet = require "classes.helpers.tilesheet"
local SimpleAnimation = require "classes.helpers.simpleanimation"

local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"
local cm = require "classes.managers.corpsemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local Enemy = {}
Enemy.__index = Enemy

-- Create logic
function Enemy:new(world, number, r, c, map, behavior, isNpc, cycle, rotation, tileWidth, tileHeight)
    local self = setmetatable({}, Enemy)
	
    self.width = 64
    self.height = 64
	
    self.scale = 0.75
	
	self.frameDurationWalk = 0.07
	
	self.isNpc = isNpc or false
	
	self.name = "Enemy"
	self.number = (self.isNpc and "npc_" or "enemy_") .. string.format("%02d", number)
	self.imagesPath = "assets/gfx/imgs/entities/" .. (self.isNpc and "npcs/" or "enemies/")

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
	self.shootRadius = settings.ENEMY_SHOOT_RADIUS
	self.visionAngle = math.rad(settings.ENEMY_VISION_ANGLE)

    self.collider = world:newCircleCollider(self.x, self.y, settings.ENEMY_HITBOX_RADIUS)
    self.collider:setCollisionClass("Enemy")
    self.collider:setFixedRotation(true)
    self.collider:setType("dynamic")
    self.collider:setMass(0.5)
    self.collider:setGravityScale(0)
	self.collider.owner = self
	
    self.shoulderCollider = world:newRectangleCollider(self.x, self.y, settings.ENEMY_SHOULDER_COLLIDER[1], settings.ENEMY_SHOULDER_COLLIDER[2])
    self.shoulderCollider:setCollisionClass("EnemyShoulder")
    self.shoulderCollider:setFixedRotation(false)
    self.shoulderCollider:setType("dynamic")
    self.shoulderCollider:setSensor(true)
    self.shoulderCollider:setGravityScale(0)
    self.shoulderCollider:setAngle(self.rotation)
    self.shoulderCollider.owner = self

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

-- Find path between enemy position and goal points
function Enemy:computePathTo(goal)
    local sx, sy = math.ceil(self.x / self.tileWidth), math.ceil(self.y / self.tileHeight)
    local tx, ty = math.ceil(goal.x / self.tileWidth), math.ceil(goal.y / self.tileHeight)
    return self:pathfind({ sy, sx }, { ty, tx })
end

-- Find path between start and goal points
function Enemy:pathfind(start, goal)
	local function findNearestCell(row, col)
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
	
	local function isInsideMap(r, c, map)
        return map[r] and map[r][c]
    end

    local function neighbors(row, col, map)
		local directions = {
			{ dr = -1, dc = 0, dir = "up", opp = "down" },
			{ dr = 1, dc = 0, dir = "down", opp = "up" },
			{ dr = 0, dc = -1, dir = "left", opp = "right" },
			{ dr = 0, dc = 1, dir = "right", opp = "left" }
		}
	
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

    local function cellCenter(row, col)
        return (col - 0.5) * self.tileWidth, (row - 0.5) * self.tileHeight
    end


    local map = self.map

    local startInside = isInsideMap(start[1], start[2], map)
    local realStart = start

    if not startInside then
        local nearest = findNearestCell(start[1], start[2], map)
        if nearest then
            realStart = nearest
        else
            return nil
        end
    end
	
	local goalInside = isInsideMap(goal[1], goal[2], map)
    local realGoal = goal

    if not goalInside then
        local nearest = findNearestCell(goal[1], goal[2], map)
        if nearest then
            realGoal = nearest
        else
            return nil
        end
    end

    local frontier = { realStart }
    local cameFrom = {}
    local visited = {}

    cameFrom[hash(realStart[1], realStart[2])] = nil
    visited[hash(realStart[1], realStart[2])] = true

    while #frontier > 0 do
        local current = table.remove(frontier, 1)
        local row, col = current[1], current[2]

        if row == realGoal[1] and col == realGoal[2] then break end

        for _, next in ipairs(neighbors(row, col, map)) do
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
    local current = realGoal
    while current do
        table.insert(path, 1, current)
        current = cameFrom[hash(current[1], current[2])]
    end
	
    if #path == 0 or path[1][1] ~= realStart[1] or path[1][2] ~= realStart[2] then
		return nil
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

            table.insert(self.debugRays, { x1 = x1, y1 = y1, x2 = x2, y2 = y2, blocked = false })

            if self:hasObstacle(x1, y1, x2, y2) then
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

-- Check enemy hearing of bullet and set trigger if found
function Enemy:checkHearingBullet()
	local x, y = self.collider:getPosition()
	local collisions = self.collider.world:queryCircleArea(x, y, self.hearBulletRadius, { "Bullet_Player" })

	for _, col in ipairs(collisions) do
		local class = col.collision_class
		local vx, vy = col:getLinearVelocity()
		local tx, ty = col:getPosition()
		local cx, cy = self:limitBounds(tx, ty)
		
		if (self.triggerType ~= "Player" or self.triggerReachedTime ~= nil) 
		        and self.lastHeardBullet ~= col 
		        and self:existsPath({ x = cx, y = cy })
		        and (not self:hasObstacle(x, y, tx, ty) or math.random(100) < settings.ENEMY_HEAR_CHANCE)
				and col.weapon and not col.weapon.silent then
			
			self.triggerPos = { x = cx, y = cy }
			self.triggerType = "Bullet_Player"
			self.lastHeardBullet = col
			self.targetPos = nil
		end
	end
	
	self:correctPath()
end

-- Check enemy hearing of player and set trigger if found
function Enemy:checkHearingPlayer()
	local x, y = self.collider:getPosition()
	local collisions = self.collider.world:queryCircleArea(x, y, self.alwaysTrigger and 2000 or self.hearPlayerRadius, { "Player" })

	for _, col in ipairs(collisions) do
		local class = col.collision_class
		local vx, vy = col:getLinearVelocity()
		local tx, ty = col:getPosition()
		local cx, cy = self:limitBounds(tx, ty)
		
		if (vx ~= 0 or vy ~= 0) 
		        and (not self:hasObstacle(x, y, tx, ty) or self.alwaysTrigger)
				and self:existsPath({ x = cx, y = cy }) then
			
			self.triggerPos = { x = cx, y = cy }
			self.triggerType = "Player"
			self.lastHeardBullet = nil
			self.targetPos = nil
		end
	end
	
	self:correctPath()
end

-- Check enemy hearing and set trigger if found
function Enemy:checkHearing()
	self:checkHearingBullet()
	self:checkHearingPlayer()
end

-- Check enemy vision and set trigger if found
function Enemy:checkVision()
	local lastCanShootPlayer = self.canShootPlayer
	
	self.canShootPlayer = false
	self.seeSomething = false

	local x, y = self.collider:getPosition()
	local viewAngle = self.rotation - math.pi / 2
	local halfFov = self.visionAngle / 2

	local results = self.collider.world:queryCircleArea(x, y, self.visionRadius, { "Player", "Bullet_Player" }, false)

	local closestPlayer = nil
	local closestBullet = nil

	for _, col in ipairs(results) do
		local cx, cy = col:getPosition()
		local dx, dy = cx - x, cy - y
		local tx, ty = self:limitBounds(cx, cy)

		local angleTo = math.atan2(dy, dx)
		local diffAngle = math.abs((angleTo - viewAngle + math.pi) % (2 * math.pi) - math.pi)

		if diffAngle <= halfFov and not self:hasObstacle(x, y, tx, ty, true) then
			if col.collision_class == "Player" then
				closestPlayer = { x = tx, y = ty }
				break
			elseif col.collision_class == "Bullet_Player" 
					and not closestPlayer 
					and col ~= self.lastHeardBullet 
					and col.weapon and not col.weapon.silent then
					
				closestBullet = { x = tx, y = ty, col = col }
			end
		end
	end

	if closestPlayer then
		local dist = (self.x - closestPlayer.x) ^ 2 + (self.y - closestPlayer.y) ^ 2
		
		local px, py = closestPlayer.x, closestPlayer.y
		local dx, dy = px - self.x, py - self.y
		local rotation = math.atan2(dy, dx) + math.pi / 2
		
		self.canShootPlayer = dist <= self.shootRadius ^ 2 and self.weapon and not self.weapon:checkWall(self.collider.world, rotation)
		
		if lastCanShootPlayer and not self.canShootPlayer then
			self:waitTrigger()
		end
		
		if self:existsPath(closestPlayer) then
			self.triggerPos = closestPlayer
			self.triggerType = "Player"
			self.lastHeardBullet = nil
			self.seeSomething = true
		end
	elseif closestBullet and self:existsPath(closestBullet) then
		self.triggerPos = { x = closestBullet.x, y = closestBullet.y }
		self.triggerType = "Bullet_Player"
		self.lastHeardBullet = closestBullet.col
		self.seeSomething = true
	end
	
	self:correctPath()
end

-- Check if path to position exists
function Enemy:existsPath(position)
    if self:hasObstacle(self.x, self.y, position.x, position.y) then
		if not self:computePathTo(position) then
			return false
		end
	end
	return true
end 

-- Generate new path if trigger position is in another cell
function Enemy:correctPath()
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

-- Update logic
function Enemy:update(player, params, state, start, dt)
    if self:isAlive() then
		self.x, self.y = self.collider:getPosition()
		
		self.shoulderCollider:setPosition(self.x, self.y)
		self.shoulderCollider:setAngle(self.rotation)
		
		if self.weapon and self.weapon.ammo == self.weapon.maxAmmo and self.shootOnceRadius then
			local dist = (self.x - player.x) ^ 2 + (self.y - player.y) ^ 2
			if dist <= self.shootOnceRadius * self.shootOnceRadius then
				self.weapon.cooldown = 0
				self.shootOnceRadius = nil
			end
		end
		
		if self.collider:enter("Player") then
			self:killPlayer(params.camera)
			if self:isKilled() then return end
		end
		
		self:checkWeapon(dt, state, params.world, params.camera)
		
		if self.manualTarget and (state == "scene" or not start) then
			return self:goToManual()
		end
		
		if state == "level" and not self.frozen and not start then
			local lastTrigger = self.triggerPos
			
			if not self.noChecking then
				self:checkHearing()
				self:checkVision()
			end
			
			if self.canShootPlayer then
				self.goToTriggerDelay = 0
				return self:tryShoot(player, params.camera, params.world)
			end
			
			if self.triggerPos then
				if not self.wasTriggered then
					self.wasTriggered = true
				end
			
				if lastTrigger == nil then
					self.goToTriggerDelay = self.seeSomething and 0 or settings.ENEMY_REACTION_TIME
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
			
			return self:goToTarget(dt)
		end
	end
end

-- Do manual movement
function Enemy:goToManual()
	local tx, ty = self.manualTarget.x, self.manualTarget.y
	local dx, dy = tx - self.x, ty - self.y
	local dist = math.sqrt(dx * dx + dy * dy)

	if dist > 1 then
		local vx = dx / dist * self.manualSpeed
		local vy = dy / dist * self.manualSpeed

		self.collider:setLinearVelocity(vx, vy)
		self.collider:setType("dynamic")
		self:animateLegs(vx, vy)
	else
		self:stopMoving()
		self.collider:setPosition(self.manualTarget.x, self.manualTarget.y)
		
		self.manualTarget = nil
		self.manualTarget = nil
		self.manualSpeed = nil
		self.legsAnimation.frameDuration = self.frameDurationWalk
	end
	
	if not self.fixedRotation then
		self.rotation = math.atan2(dy, dx) + math.pi / 2
	end
end

-- Do trigger movement
function Enemy:goToTrigger(dt)
    if not self.path and self.triggerPos then
        local tx, ty = self.triggerPos.x, self.triggerPos.y
		
        if self:hasObstacle(self.x, self.y, tx, ty) then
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
            local speed = self.weapon and self.weapon.walkPercent and self.runSpeed * self.weapon.walkPercent / 100 or self.runSpeed
            local vx = dx / dist * speed
            local vy = dy / dist * speed

            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self.rotation = math.atan2(dy, dx) + math.pi / 2
            self:animateLegs(vx, vy)

            self.triggerReachedTime = nil
        else
			self.collider:setPosition(tx, ty)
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
			self.collider:setPosition(tx, ty)
            self.pathStep = self.pathStep + 1
        else
            local speed = self.weapon and self.weapon.walkPercent and self.runSpeed * self.weapon.walkPercent / 100 or self.runSpeed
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

-- Do target movement
function Enemy:goToTarget(dt)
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

-- Make walk logic when moving to target
function Enemy:makeWalk(current)
    local targetRow, targetCol = current[2], current[3]
    local targetX = (targetCol - 0.5) * self.tileWidth
    local targetY = (targetRow - 0.5) * self.tileHeight

    if not self.path then
        if self:hasObstacle(self.x, self.y, targetX, targetY) then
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
            local speed = current[4] or self.weapon and self.weapon.walkPercent and self.walkSpeed * self.weapon.walkPercent / 100 or self.walkSpeed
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
            local speed = current[4] or self.weapon and self.weapon.walkPercent and self.walkSpeed * self.weapon.walkPercent / 100 or self.walkSpeed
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

-- Make turn logic when moving to target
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

-- Make stay logic when moving to target
function Enemy:makeStay(current, dt)
	if current[3] then
		self:setBodyType(current[3])
	end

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

-- Make animation of enemy legs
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

-- Draw enemy body
function Enemy:drawBody(camera)
    if self:isAlive() then
		camera:attach()
		
		local zoom = settings.ZOOM
		
		local screenW, screenH = canvas:getDimensions()
		local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
		local buffer = 16
		
		if self.x > camX - buffer and self.x < camX + screenW / zoom + buffer and
           self.y > camY - buffer and self.y < camY + screenH / zoom + buffer then

			love.graphics.draw(
				self.bodySheet.image,
				self.bodySheet.tiles[self.bodyPos[1]][self.bodyPos[2]],
				self.x, self.y,
				self.rotation,
				self.scale, self.scale,
				self.width / 2 - (self.bodyPos[3] or 0), self.height / 2 - (self.bodyPos[4] or 0)
			)
		end

		camera:detach()
	end
end

-- Draw enemy legs
function Enemy:drawLegs(camera)
    if self:isAlive() then
		camera:attach()

		local zoom = settings.ZOOM
		
		local screenW, screenH = canvas:getDimensions()
		local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
		local buffer = 16
		
		if self.x > camX - buffer and self.x < camX + screenW / zoom + buffer and
           self.y > camY - buffer and self.y < camY + screenH / zoom + buffer then
			   
			love.graphics.draw(
				self.legsAnimation.sheet.image,
				self.legsAnimation.frames[self.legsAnimation.currentFrame],
				self.x, self.y,
				self.legsRotation,
				self.scale, self.scale,
				self.width / 2, self.height / 2
			)
		end

		camera:detach()
	end
end

-- Draw pathfinding for debug
function Enemy:drawPathfind(camera)
    camera:attach()
	
	if self.debugRays then
		local lw = love.graphics.getLineWidth()
		love.graphics.setLineWidth(2 / camera.scale)
			
		for _, ray in ipairs(self.debugRays) do
			love.graphics.setColor(ray.blocked and {1, 0, 0, 0.4} or {0, 1, 0, 0.4})
			love.graphics.line(ray.x1, ray.y1, ray.x2, ray.y2)
		end
		
		love.graphics.setLineWidth(lw)
	end
	
	love.graphics.setColor(1, 1, 1)
	
    camera:detach()
end

function Enemy:drawPathmap(camera)
    camera:attach()
	
	if self.map then
        local tw, th = self.tileWidth or 32, self.tileHeight or 32

        for r = 1, #self.map do
            for c = 1, #self.map[1] do
                local cell = self.map[r][c]
                local baseX = (c - 1) * tw
                local baseY = (r - 1) * th

				local p = {}

				local x1, y1 = self:limitBounds(baseX + 1, baseY + 1)
				table.insert(p, { x = x1, y = y1 })
				local x2, y2 = self:limitBounds(baseX + tw - 1, baseY + 1)
				table.insert(p, { x = x2, y = y2 })
				local x3, y3 = self:limitBounds(baseX + tw - 1, baseY + th - 1)
				table.insert(p, { x = x3, y = y3 })
				local x4, y4 = self:limitBounds(baseX + 1, baseY + th - 1)
				table.insert(p, { x = x4, y = y4 })

				local minX = math.min(p[1].x, p[2].x, p[3].x, p[4].x)
				local maxX = math.max(p[1].x, p[2].x, p[3].x, p[4].x)
				local minY = math.min(p[1].y, p[2].y, p[3].y, p[4].y)
				local maxY = math.max(p[1].y, p[2].y, p[3].y, p[4].y)
				
				if maxX - minX > 2 or maxY - minY > 2 then
					love.graphics.setColor(0, 0.6, 0.2, 0.25)
					love.graphics.rectangle("fill", minX, minY, math.max(1, maxX - minX), math.max(1, maxY - minY))
					love.graphics.setColor(0, 0.6, 0.2, 0.5)
					love.graphics.rectangle("line", minX, minY, math.max(1, maxX - minX), math.max(1, maxY - minY))
				end
            end
        end
    end
	
	love.graphics.setColor(1, 1, 1)
	
    camera:detach()
end

-- Draw enemy vision cone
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

-- Get limit bounds for coords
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

-- Check and update weapon
function Enemy:checkWeapon(dt, state, world, camera)
	if self.weapon then
		self.weapon:update(dt, world, camera)
		
		if state == "level" then
			if not self.weapon:checkWall(world) then
				self:setBodyType(self.weapon.name)
			else
				self:setBodyType("unarmed")
			end
		elseif state == "scene" and self._lastState == "level" then
			if self.weapon then
				self:setBodyType(self.weapon.name)
			else
				self:setBodyType("unarmed")
			end
		end
	end
	
	self._lastState = state
end

-- Unset trigger position
function Enemy:clearTrigger()
	self.triggerPos = nil
	self.triggerType = nil
	self.triggerReachedTime = nil
	self.path = nil
	self.pathStep = nil
end

-- Unset target position
function Enemy:clearTarget()
	self.targetPos = nil
	self.step = 1
	self.timer = 0
end

-- Set enemy to wait time after reaching trigger
function Enemy:waitTrigger()
	self:stopMoving()
	self.triggerPos = {x = self.x, y = self.y}
end

-- Stop moving fully
function Enemy:stopMoving()
	if self:isAlive() then
		self.collider:setLinearVelocity(0, 0)
		self.collider:setType("static")
		self.legsAnimation.currentFrame = 1
	end
end

-- Set weapon to enemy by weapon instance
function Enemy:setWeapon(weapon)
	self.weapon = weapon
	if weapon == nil then
		self:setBodyType("unarmed")
	else
		weapon.owner = self
		self:setBodyType(weapon.name)
	end
end

-- Set new weapon to enemy by weapon name
function Enemy:setNewWeapon(name)
	if name == nil then
		self:setWeapon(nil)
	else
		self:setWeapon(wm:createWeapon(name, self))
	end
	
	return self
end

-- Set enemy rotation
function Enemy:setRotation(rotation)
	self.rotation = math.rad(rotation)
	
	return self
end

-- Try to shoot if weapon can shoot
function Enemy:tryShoot(player, camera, world)
	if not self.weapon or not player or not player:isAlive() then return end

	self:stopMoving()
	
	local px, py = player.collider:getPosition()
	local ex, ey = self.collider:getPosition()

	local dx, dy = px - ex, py - ey
	self.rotation = math.atan2(dy, dx) + math.pi / 2
	
	if self.weapon:canShoot(world) then
		self.weapon:tryShoot(camera, world)

		if self.weapon.ammo == 0 then
			self.weapon:drop()
			self:setWeapon(nil)
		end
	end
end

-- Shoots without any checks
function Enemy:shoot(camera, world, frendlyFire)
	self.weapon:shoot(camera, world, frendlyFire)
end

-- Kill enemy
function Enemy:kill(rotation)
	if self:isAlive() then
		if self.hp and self.hp > 0 then
			self.hp = self.hp - 1
		end
		
		if not self.hp or self.hp == 0 then
			if not self.bossName then
				if self._rememberKillRotation and rotation == "kill" then
					rotation = self._rememberKillRotation
				end
				
				if self.onKill then
					self.onKill()
				end

				cm:create(
					self.collider.world, "enemies/" .. self.number, 
					self.x, self.y, 
					rotation or (self.rotation + math.pi / 2)
				)
				
				self:destroy()
				
				if self.weapon then
					self.weapon:drop()
				end
			else
				self._rememberKillRotation = rotation
			end
		end
	end
end

-- Check if enemy is alive
function Enemy:isAlive()
	return not self.collider:isDestroyed()
end

-- Check if enemy is killed
function Enemy:isKilled()
	return self.collider:isDestroyed()
end

-- Kill player on contact
function Enemy:killPlayer(camera)
	if not self.frozen then
		if options.video.shake == 1 then
			camera:shake(6, 0.25, options.video.fps)
		end
		
		am:play("assets/sfx/sounds/weapons/unarmed.wav")
		
		local data = self.collider:getEnterCollisionData("Player")
		local collider = data.collider
		local player = collider.owner
		
		if settings.GOD_MODE == 1 or settings.GOD_MODE == 3 or self.cantKill then
			local dx, dy = self.x - player.x, self.y - player.y
			return self:kill(math.atan2(dy, dx))
		elseif player:isAlive() then
			local dx, dy = player.x - self.x, player.y - self.y
			player:kill(math.atan2(dy, dx))
		end
	end
end

-- Check if there is an obstacle between two points
function Enemy:hasObstacle(sx, sy, fx, fy, forSeeing)
	if sx == fx and sy == fy then
		return false
	end
	
	local obstacle = false
	
	self.collider.world:rayCast(sx, sy, fx, fy, function(fixture)
		local collider = fixture:getUserData()
		local class = collider.collision_class
		
		if class == "Wall" or class == "Door" or not forSeeing and class == "Glass" or not forSeeing and class == "Object" then
			obstacle = true
			return 0
		end
		
		return 1
	end)
	
	return obstacle
end

-- Manualy set trigger to enemy
function Enemy:manualTrigger(r, c, triggerType, reaction)
	local tx = (c - 0.5) * self.tileWidth
	local ty = (r - 0.5) * self.tileHeight

	self.triggerPos = { x = tx, y = ty }
	self.triggerType = triggerType
	self.lastHeardBullet = nil
	self.targetPos = nil
	self.finalTarget = nil
	
	if not reaction then
		self.goToTriggerDelay = 0
	end

	if self:hasObstacle(self.x, self.y, tx, ty) then
		self.path = self:computePathTo(self.triggerPos)
		self.pathStep = 2
	else
		self.targetPos = { x = tx, y = ty }
	end
end

-- Manualy set movement point to enemy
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

-- Manualy set enemy position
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
	
	return self
end

-- Set enemy walk and run speed
function Enemy:setSpeed(walk, run)
	if walk then
		self.walkSpeed = walk
	end
	if run then
		self.runSpeed = run
	end
	
	return self
end

-- Set if enemy should be frozen or not
function Enemy:setFrozen(frozen)
	self.frozen = frozen
	
	if frozen then
		self.collider:setType("static")
	else
		self.collider:setType("dynamic")
	end
	
	return self
end

-- Set enemy body type
function Enemy:setBodyType(body)
	if body == "weapon" and self.weapon then
		self.bodyPos = settings.BODY_POSES[self.weapon.name]
	else
		self.bodyPos = settings.BODY_POSES[body] or settings.BODY_POSES.pistol
	end
	return self
end

-- Removes enemy without corpse and dropping weapon
function Enemy:remove()
	if self:isAlive() then
		self.collider:destroy()
		
		if self.weapon then
			self.weapon = nil
		end
	end
end

-- Draws enemy behavior path for debug
function Enemy:drawBehavior()
	local startX, startY
	local endX, endY
	
	love.graphics.setColor(0.25, 0.25, 1)
	
	for _, bh in ipairs(self.behavior) do
		if bh[1] == "walk" then
			if endX and endY then
				startX, startY = endX, endY
			end
			endX, endY = bh[3] - 0.5, bh[2] - 0.5
			if startX and startY then
				love.graphics.line(startX * self.tileWidth, startY * self.tileHeight, endX * self.tileWidth, endY * self.tileHeight)
			end
		end
	end
	
	if self.cycle then
		startX, startY = self.behavior[1][3] - 0.5, self.behavior[1][2] - 0.5
		love.graphics.line(endX * self.tileWidth, endY * self.tileHeight, startX * self.tileWidth, startY * self.tileHeight)
	end
	
	love.graphics.setColor(1, 1, 1)
end

-- Sets if enemy need to check hearing and vision
function Enemy:setChecking(checking)
	self.noChecking = not checking
	self:clearTrigger()
	
	return self
end

-- Sets if enemy can kill by entering player
function Enemy:setKilling(killing)
	self.cantKill = not killing
	
	return self
end

-- Sets if enemy rotation has to be fixed
function Enemy:setFixedRotation(fixed)
	self.fixedRotation = fixed

	return self
end

-- Sets enemy vision and shoot radius
function Enemy:setRadius(radius)
	self.visionRadius = radius
	self.shootRadius = radius
	
	return self
end

-- Sets that enemy should be hitten multiple times
function Enemy:setHP(hp)
	self.hp = hp
	
	return self
end

-- Sets enemy to be always in trigger state
function Enemy:setAlwaysTriggered()
	self.alwaysTrigger = true
	
	return self
end

-- Sets enemy rotation
function Enemy:setRotation(rotation)
	self.rotation = math.rad(rotation)
	
	return self
end

-- Sets enemy as a boss and shows hp bar
function Enemy:setBoss(params)
    self.hp = params.hp
    self.maxHp = params.hp

    self.bossName = params.name
    self.bossColor = hf.hexToRgb(params.color)

    return self
end

-- Draws enemy hp bar
function Enemy:drawBoss(font)
    if not self.hp or not self.maxHp or not self.bossName or not self.bossColor then return end
	if self.hp == 0 then return end

    local screenW, screenH = canvas:getDimensions()

    local barW = math.min(800, screenW * 0.8)
    local barH = 18
    local x = (screenW - barW) / 2
    local y = 25
    local border = 3

    local hp = math.max(0, self.hp or 0)
    local maxHp = math.max(1, self.maxHp or 1)
    local frac = math.min(1, hp / maxHp)

    local bgR, bgG, bgB, bgA = 0, 0, 0, 1
    local emptyR, emptyG, emptyB, emptyA = 0.2, 0.2, 0.2, 1

    local nameColor = self.bossColor or {1, 1, 1, 1}
    local fillColor = self.bossColor or {1, 1, 1, 1}
    local fr, fg, fb, fa = fillColor[1] or 1, fillColor[2] or 1, fillColor[3] or 1, fillColor[4] or 1

    love.graphics.push()
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", x - border, y - border, barW + border * 2, barH + border * 2, 4, 4)

    love.graphics.setColor(emptyR, emptyG, emptyB, emptyA)
    love.graphics.rectangle("fill", x, y, barW, barH, 3, 3)

    local fillW = math.max(0, math.floor(barW * frac))
    if fillW > 0 then
        love.graphics.setColor(fr, fg, fb, fa)
        love.graphics.rectangle("fill", x, y, fillW, barH, 3, 3)
    end

    love.graphics.setColor(0, 0, 0, 0.08)
    love.graphics.rectangle("fill", x + fillW, y, barW - fillW, barH, 3, 3)

    local nameText = tostring(self.bossName)
    local nameW = font and font:getWidth(nameText) or 0
    local nameH = font and font:getHeight() or 0
    local nameX = (screenW - nameW) / 2
    local nameY = y + barH + 8

    love.graphics.setColor(nameColor[1] or 1, nameColor[2] or 1, nameColor[3] or 1, nameColor[4] or 1)
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(font)
	
    hf.drawOutlineText(nameText, nameX, nameY, 2)

    love.graphics.setColor(1, 1, 1, 1)
	love.graphics.setFont(prevFont)
	
    love.graphics.pop()
end

-- Destroys enemy colliders
function Enemy:destroy()
	if self:isAlive() then
		self.collider:destroy()
		self.shoulderCollider:destroy()
	end
end

return Enemy