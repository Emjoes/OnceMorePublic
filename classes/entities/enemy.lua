local TileSheet = require "classes.helpers.tilesheet"
local SimpleAnimation = require "classes.helpers.simpleanimation"

local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"
local bm = require "classes.managers.bulletmanager"
local cm = require "classes.managers.corpsemanager"
local scm = require "classes.managers.scoremanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

local Enemy = {}
Enemy.__index = Enemy

-- Create logic
function Enemy:new(world, number, r, c, behavior, isNpc, cycle, rotation, tileWidth, tileHeight)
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
	
	self.timeExclude = false
	
    return self
end

-- Finds path between enemy position and goal points
function Enemy:computePathTo(goal)
	if not self:existsPath(goal) then
		self:clearTrigger()
		self:clearTarget()
		return self:waitTrigger()
	end

    local sr, sc = math.ceil(self.y / self.tileHeight), math.ceil(self.x / self.tileWidth)
    local tr, tc = self:checkForObjects(math.ceil(goal.y / self.tileHeight), math.ceil(goal.x / self.tileWidth))
	
    return self:pathfind({ sr, sc }, { tr, tc })
end

-- Finds path between start and goal points
function Enemy:pathfind(start, goal)
	local sqrt2 = math.sqrt(2)

    local map = self.gm.pathMap
    local rows = #map
    local cols = #map[1]
	
	local function isDiagonalDir(dr, dc) 
		return math.abs(dr) == 1 and math.abs(dc) == 1
	end

    local function idx(r, c) 
		return (r - 1) * cols + c 
	end
	
    local function unidx(i)
        local r = math.floor((i - 1) / cols) + 1
        local c = i - (r - 1) * cols
        return r, c
    end

    local function isInsideMap(r, c)
        return r >= 1 and r <= rows and c >= 1 and c <= cols and map[r] and map[r][c]
    end

    local function heuristic(r1, c1, r2, c2)
        local dx = c1 - c2
        local dy = r1 - r2
        return math.sqrt(dx * dx + dy * dy)
    end

    local function visitNeighbors(r, c, cb)
        local nr, nc = r - 1, c - 1
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].upleft() and map[nr][nc].downright() then
            cb(nr, nc, sqrt2)
        end
		
        nr, nc = r + 1, c - 1
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].downleft() and map[nr][nc].upright() then
            cb(nr, nc, sqrt2)
        end
		
        nr, nc = r - 1, c + 1
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].upright() and map[nr][nc].downleft() then
            cb(nr, nc, sqrt2)
        end
		
        nr, nc = r + 1, c + 1
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].downright() and map[nr][nc].upleft() then
            cb(nr, nc, sqrt2)
        end
		
        nr, nc = r - 1, c
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].up and map[nr][nc].down then
            cb(nr, nc, 1)
        end
		
        nr, nc = r + 1, c
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].down and map[nr][nc].up then
            cb(nr, nc, 1)
        end
		
        nr, nc = r, c - 1
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].left and map[nr][nc].right then
            cb(nr, nc, 1)
        end
		
        nr, nc = r, c + 1
        if map[r] and map[r][c] and map[nr] and map[nr][nc] and map[r][c].right and map[nr][nc].left then
            cb(nr, nc, 1)
        end
    end

    if not self._pf_borderCells then
        local bc = {}
        for r = 1, rows do
            for c = 1, cols do
                if map[r] and map[r][c] then
                    if r == 1 or r == rows or c == 1 or c == cols then
                        bc[#bc+1] = {r, c}
                    end
                end
            end
        end
        self._pf_borderCells = bc
    end

    local sRow, sCol = start[1], start[2]
    local gRow, gCol = goal[1], goal[2]

    local startInside = isInsideMap(sRow, sCol)
    local realStart = {sRow, sCol}
    if not startInside then
        local near = self:findNearestCell(sRow, sCol)
        if not near then return nil end
        realStart = near
    end
	
    local goalInside = isInsideMap(gRow, gCol)
    local realGoal = {gRow, gCol}
    if not goalInside then
        local near = self:findNearestCell(gRow, gCol)
        if not near then return nil end
        realGoal = near
    end

    local startI = idx(realStart[1], realStart[2])
    local goalI = idx(realGoal[1], realGoal[2])
	
	local cameDir = {}
	cameDir[startI] = nil
	
	local DIR_KEY = function(dr, dc) return tostring(dr)..","..tostring(dc) end
	local DIAG_BONUS = 0.25

    local maxN = rows * cols
    local gScore = {}
    local fScore = {}
    local cameFrom = {}
    local closed = {}

    local heap = {}
    local heapSize = 0
	
    local function heapPush(val)
        heapSize = heapSize + 1
        heap[heapSize] = val
        local i = heapSize
        while i > 1 do
            local parent = math.floor(i / 2)
            if fScore[ heap[parent] ] <= fScore[ heap[i] ] then break end
            heap[parent], heap[i] = heap[i], heap[parent]
            i = parent
        end
    end
	
    local function heapPop()
        if heapSize == 0 then return nil end
        local root = heap[1]
        heap[1] = heap[heapSize]
        heap[heapSize] = nil
        heapSize = heapSize - 1
        local i = 1
        while true do
            local l = i * 2
            local r = l + 1
            local smallest = i
            if l <= heapSize and fScore[ heap[l] ] < fScore[ heap[smallest] ] then smallest = l end
            if r <= heapSize and fScore[ heap[r] ] < fScore[ heap[smallest] ] then smallest = r end
            if smallest == i then break end
            heap[i], heap[smallest] = heap[smallest], heap[i]
            i = smallest
        end
        return root
    end

    for i = 1, maxN do gScore[i] = nil; fScore[i] = nil; cameFrom[i] = nil; closed[i] = nil end
    gScore[startI] = 0
    fScore[startI] = heuristic(realStart[1], realStart[2], realGoal[1], realGoal[2])
    heapPush(startI)

    local found = false
    while heapSize > 0 do
        local current = heapPop()
        if current == goalI then
            found = true
            break
        end
        closed[current] = true
        local cr, cc = unidx(current)
		
        visitNeighbors(cr, cc, function(nr, nc, baseCost)
			local ni = idx(nr, nc)
			if closed[ni] then return end

			local dr = nr - cr
			local dc = nc - cc
			local curDirKey = DIR_KEY(dr, dc)

			local edgeCost = baseCost or 1

			local bonusApplied = false
			if cameFrom[current] and cameDir[current] then
				if cameDir[current] == curDirKey and isDiagonalDir(dr, dc) then
					edgeCost = math.max(0, edgeCost - DIAG_BONUS)
					bonusApplied = true
				end
			end

			local tentative = gScore[current] + edgeCost

			if not gScore[ni] or tentative < gScore[ni] then
				cameFrom[ni] = current
				gScore[ni] = tentative
				fScore[ni] = tentative + heuristic(nr, nc, realGoal[1], realGoal[2])

				cameDir[ni] = curDirKey

				heapPush(ni)
			end
		end)
    end

    if not found then
        return nil
    end

    local path = {}
    local cur = goalI
    while cur do
        local r, c = unidx(cur)
        path[#path + 1] = {r, c}
        cur = cameFrom[cur]
    end
	
    local n = #path
    for i = 1, math.floor(n / 2) do
        path[i], path[n - i + 1] = path[n - i + 1], path[i]
    end

    if not startInside then
        table.insert(path, 1, start)
    end
	
	return path
end

-- Finds nearest cell if it is out of map
function Enemy:findNearestCell(row, col)
    local function clamp(x, a, b)
		if x < a then return a end
		if x > b then return b end
		return x
	end

	local rows = #self.gm.pathMap
	local cols = #self.gm.pathMap[1]

	local cr = clamp(row, 1, rows)
	local cc = clamp(col, 1, cols)

	local ir = math.floor(cr + 0.5)
	local ic = math.floor(cc + 0.5)

	if ir < 1 then ir = 1 elseif ir > rows then ir = rows end
	if ic < 1 then ic = 1 elseif ic > cols then ic = cols end
	
	return {ir, ic}
end

-- Checks enemy hearing of bullet and set trigger if found
-- enemy:checkHearingBullet(player)
function Enemy:checkHearingBullet(player)
    if not self.triggerPos or self.triggerReachedTime ~= nil then
        local ex, ey = self.collider:getPosition()
        local r = self.hearBulletRadius
        local r2 = r * r

        for i = 1, #bm.bullets do
            local entry = bm.bullets[i]
            local col = entry.collider
			
            if col.collision_class == "Bullet_Player" and not (col.weapon and col.weapon.silent) then
				local bx, by = col:getPosition()
				local vx, vy = col:getLinearVelocity()

				local dx, dy = bx - ex, by - ey
				local dist2 = dx * dx + dy * dy
				
				if dist2 <= r2 and not self:hasObstacle(ex, ey, bx, by) then
					return self:setTriggerToPlayer(player)
				end
			end
        end
    end
end


-- Checks enemy hearing of player and set trigger if found
function Enemy:checkHearingPlayer(player)
	if player and player:isAlive() then
		if self.alwaysTrigger then
			return self:setTriggerToPlayer(player)
		end
		
		local x, y = self.x, self.y
		local vx, vy = player.collider:getLinearVelocity()
		
		local px, py = player.x, player.y
		local dx, dy = px - x, py - y
		local dist = dx ^ 2 + dy ^ 2
			
		if dist <= self.hearPlayerRadius ^ 2 and (vx ~= 0 or vy ~= 0) and not self:hasObstacle(x, y, player.x, player.y, nil, true) then
			return self:setTriggerToPlayer(player)
		end
	end
end

-- Checks enemy vision and set trigger if found
function Enemy:checkVisionPlayer(player)
	self.canShootPlayer = false
	self.seeSomething = false
	
	if player and player:isAlive() then
		local x, y = self.x, self.y
		local viewAngle = self.rotation - math.pi / 2
		local halfFov = self.visionAngle / 2
		
		local px, py = player.x, player.y
		local dx, dy = px - x, py - y
		local dist = dx ^ 2 + dy ^ 2
		
		local angleTo = math.atan2(dy, dx)
		local diffAngle = math.abs((angleTo - viewAngle + math.pi) % (2 * math.pi) - math.pi)

		if diffAngle <= halfFov and dist <= self.visionRadius ^ 2 and not self:hasObstacle(x, y, px, py, true) then
			self.canShootPlayer = dist <= self.shootRadius ^ 2 and self.weapon and not self.weapon:checkWall(self.collider.world, angleTo + math.pi / 2)
			self.seeSomething = true
			return self:setTriggerToPlayer(player)
		end
	end
end

-- Sets enemy trigger on player
function Enemy:setTriggerToPlayer(player)
	local cx, cy = self:limitBounds(player.x, player.y)
	local pos = {x = cx, y = cy}
	
	if self:existsPath(pos) then
		if self.path and (self.pathDesc ~= "trigger" or not self:hasObstacle(self.x, self.y, cx, cy)) then
			self.path = nil
			self.pathStep = nil
		end
		
		self.triggerPos = pos
		self.triggerType = "Player"
		self.triggerFastPos = nil
		
		return true
	end
	
	return false
end

-- Checks if path to position exists
function Enemy:existsPath(position)
	local map = self.gm.pathMap

	local s = self:findNearestCell(math.ceil(self.y / self.tileHeight), math.ceil(self.x / self.tileWidth))
	local t = self:findNearestCell(math.ceil(position.y / self.tileHeight), math.ceil(position.x / self.tileWidth))
	
    local sr, sc = s[1], s[2]
    local tr, tc = self:checkForObjects(t[1], t[2])
	
	if not tr or not map or not map[sr] or not map[sr][sc] or not map[tr] or not map[tr][tc] then
		return false
	end
	
	return self.gm:componentsConnected(self.gm.pathMap[sr][sc].component, self.gm.pathMap[tr][tc].component)
end 

-- Generates new path if trigger position is in another cell
function Enemy:correctPath()
	if self.triggerPos then
		local c, r = math.ceil(self.triggerPos.x / self.tileWidth), math.ceil(self.triggerPos.y / self.tileHeight)
		
		if self.path and self.path[#self.path] then
			local last = self.path[#self.path]
			if last[1] ~= r or last[2] ~= c then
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
			return self:goToManual(dt)
		end
		
		if state == "level" and not self.frozen and not start then
			local lastTrigger = self.triggerPos
			
			if not self.noChecking then
				local triggered = false
				if not triggered then triggered = self:checkVisionPlayer(player) end
				if not triggered then triggered = self:checkHearingPlayer(player) end
				if not triggered then triggered = self:checkHearingBullet(player) end
				if triggered then self:correctPath() end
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
			
			if not self.triggerReachedTime then
				return self:goToTarget(dt)
			end
		end
	end
end

-- Does manual movement
function Enemy:goToManual(dt)
	local tx, ty = self.manualTarget.x, self.manualTarget.y
	local dx, dy = tx - self.x, ty - self.y
	local dist = math.sqrt(dx * dx + dy * dy)

	if dist > 1 then
		local vx = dx / dist * self.manualSpeed * self.gm.timeDelay
		local vy = dy / dist * self.manualSpeed * self.gm.timeDelay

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

-- Does trigger movement
function Enemy:goToTrigger(dt)
    if not self.path or self.pathDesc ~= "trigger" then
        local tx, ty = self.triggerPos.x, self.triggerPos.y
		
        if self:hasObstacle(self.x, self.y, tx, ty) then
            self.finalTarget = { x = tx, y = ty }
            self.path = self:computePathTo(self.finalTarget)
            self.pathStep = 2
			self.pathDesc = "trigger"
        else
            self.triggerFastPos = { x = tx, y = ty }
        end
    end

    if self.triggerFastPos then
        local tx, ty = self.triggerFastPos.x, self.triggerFastPos.y
        local dx, dy = tx - self.x, ty - self.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist > 1 then
            local speed = self:getSpeed("run")
            local vx = dx / dist * speed * self.gm.timeDelay
            local vy = dy / dist * speed * self.gm.timeDelay

            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self.rotation = math.atan2(dy, dx) + math.pi / 2
            self:animateLegs(vx, vy)

            self.triggerReachedTime = nil
        else
            self:stopMoving()
			self.collider:setPosition(tx, ty)
			
			if self.onFindTrigger then
				self.onFindTrigger(self)
			end
			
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
		local prevTile = self.path[self.pathStep - 1]
        local tile = self.path[self.pathStep]
        local tx = (tile[2] - 0.5) * self.tileWidth
        local ty = (tile[1] - 0.5) * self.tileHeight
        local dx = tx - self.x
        local dy = ty - self.y
        local dist = math.sqrt(dx * dx + dy * dy)
		
        if dist < 1 then
			self:stopMoving(true)
			self.collider:setPosition(tx, ty)
            self.pathStep = self.pathStep + 1
        else
            local speed = self:getSpeed("run")
            local vx = dx / dist * speed * self.gm.timeDelay
            local vy = dy / dist * speed * self.gm.timeDelay

            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self.rotation = math.atan2(tile[1] - prevTile[1], tile[2] - prevTile[2]) + math.pi / 2
            self:animateLegs(vx, vy)

            self.triggerReachedTime = nil
        end

    elseif self.finalTarget then
        self.triggerFastPos = self.finalTarget
        self.finalTarget = nil
        self.path = nil
        self.pathStep = nil

    else
        self:stopMoving()
		
		if self.onFindTrigger then
			self.onFindTrigger(self)
		end
		
		self:clearTrigger()
		self:clearTarget()
    end
end

-- Does target movement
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
		self:makeWalk(current, dt)
	end
end

-- Makes walk logic when moving to target
function Enemy:makeWalk(current, dt)
    local targetRow, targetCol = current[2], current[3]
    local targetX = (targetCol - 0.5) * self.tileWidth
    local targetY = (targetRow - 0.5) * self.tileHeight

    if not self.path or self.pathDesc ~= "target" then
        if self:hasObstacle(self.x, self.y, targetX, targetY) then
            self.path = self:computePathTo({ x = targetX, y = targetY })
            self.pathStep = 2
			self.pathDesc = "target"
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
            local speed = current[4] or self:getSpeed("walk")
            local vx = dx / dist * speed * self.gm.timeDelay
            local vy = dy / dist * speed * self.gm.timeDelay
            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self:animateLegs(vx, vy)
            self.rotation = math.atan2(dy, dx) + math.pi / 2
        end
        return
    end

    if self.path and self.pathStep and self.pathStep <= #self.path then
        local prevTile = self.path[self.pathStep - 1]
        local tile = self.path[self.pathStep]
        local tx = (tile[2] - 0.5) * self.tileWidth
        local ty = (tile[1] - 0.5) * self.tileHeight
        local dx = tx - self.x
        local dy = ty - self.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist < 1 then
			self:stopMoving(true)
			self.collider:setPosition(tx, ty)
            self.pathStep = self.pathStep + 1
        else
            local speed = current[4] or self:getSpeed("walk")
            local vx = dx / dist * speed * self.gm.timeDelay
            local vy = dy / dist * speed * self.gm.timeDelay
			
            self.collider:setLinearVelocity(vx, vy)
			self.collider:setType("dynamic")
            self.rotation = math.atan2(tile[1] - prevTile[1], tile[2] - prevTile[2]) + math.pi / 2
            self:animateLegs(vx, vy)
        end
    else
        self.path = nil
        self.pathStep = nil
    end
end

-- Makes turn logic when moving to target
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

-- Makes stay logic when moving to target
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

-- Makes animation of enemy legs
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

-- Draws enemy body
function Enemy:drawBody(camera)
    if self:isAlive() and not self.hide then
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

-- Draws enemy legs
function Enemy:drawLegs(camera)
    if self:isAlive() and not self.hide then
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

-- Draws pathfinding for debug
function Enemy:drawPathfind(camera)
    if not self.path or #self.path == 0 then return end

    camera:attach()

    local prevLineWidth = love.graphics.getLineWidth()
    local prevColor = {love.graphics.getColor()}

    love.graphics.setLineWidth(8 / settings.ZOOM)

    pl:setColor(2, 3)
	
    for i = 1, #self.path - 1 do
        local from = self.path[i]
        local to = self.path[i + 1]

        local fromX = (from[2] - 0.5) * self.tileWidth
        local fromY = (from[1] - 0.5) * self.tileHeight
        local toX = (to[2] - 0.5) * self.tileWidth
        local toY = (to[1] - 0.5) * self.tileHeight

        love.graphics.line(fromX, fromY, toX, toY)
    end

    local radius = math.max(2, math.min(self.tileWidth or 16, self.tileHeight or 16) * 0.18)
    for i = 1, #self.path do
        local p = self.path[i]
        local cx = (p[2] - 0.5) * self.tileWidth
        local cy = (p[1] - 0.5) * self.tileHeight

        love.graphics.circle("fill", cx, cy, radius)
        love.graphics.circle("line", cx, cy, radius)
    end

    love.graphics.setLineWidth(prevLineWidth)
	
    love.graphics.setColor(1, 1, 1)

    camera:detach()
end

-- Draws enemy vision cone
function Enemy:drawVisionPlayer(camera)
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
		love.graphics.setColor(1, 1, 1)
		
		love.graphics.setLineWidth(lw)
		
		camera:detach()
	end
end

-- Draws enemy areas of hearing and vision
function Enemy:drawAreas(camera)
	self:drawHearingBullet(camera)
	self:drawHearingPlayer(camera)
	self:drawVisionPlayer(camera)
end

-- Draws area where enemy can hear the player
function Enemy:drawHearingPlayer(camera)
	if not self:isAlive() then return end
	if not self.collider then return end
	local radius = self.hearPlayerRadius
	if not radius or radius <= 0 then return end

	camera:attach()

	local x, y = self.collider:getPosition()

	local lw = love.graphics.getLineWidth()
	love.graphics.setLineWidth(2 / camera.scale)

	love.graphics.setColor(1, 1, 1, 0.4)
	love.graphics.circle("line", x, y, radius, 64)

	love.graphics.setColor(1, 1, 1)
	love.graphics.setLineWidth(lw)

	camera:detach()
end

-- Draws area where enemy can hear bullets
function Enemy:drawHearingBullet(camera)
	if not self:isAlive() then return end
	if not self.collider then return end
	local radius = self.hearBulletRadius
	if not radius or radius <= 0 then return end

	camera:attach()

	local x, y = self.collider:getPosition()

	local lw = love.graphics.getLineWidth()
	love.graphics.setLineWidth(2 / camera.scale)

	love.graphics.setColor(1, 1, 1, 0.4)
	love.graphics.circle("line", x, y, radius, 64)

	love.graphics.setColor(1, 1, 1)
	love.graphics.setLineWidth(lw)

	camera:detach()
end

-- Gets limit bounds for coords
function Enemy:limitBounds(cx, cy)
	local padding = 8
	
	local col = math.floor(cx / self.tileWidth) + 1
	local row = math.floor(cy / self.tileHeight) + 1

	local cell = self.gm.pathMap[row] and self.gm.pathMap[row][col]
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

-- Checks and updates weapon
function Enemy:checkWeapon(dt, state, world, camera)
	if self.weapon then
		self.weapon:update(dt, world, camera)
		
		if state == "level" or self.updateBody then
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

-- Unsets trigger position
function Enemy:clearTrigger()
	self.triggerPos = nil
	self.triggerType = nil
	self.triggerReachedTime = nil
	self.path = nil
	self.pathStep = nil
end

-- Unsets target position
function Enemy:clearTarget()
	self.targetPos = nil
	self.step = 1
	self.timer = 0
end

-- Sets enemy to wait time after reaching trigger
function Enemy:waitTrigger()
	self:stopMoving()
	self.triggerPos = {x = self.x, y = self.y}
end

-- Stops moving fully
function Enemy:stopMoving(withoutLegs)
	if self:isAlive() then
		self.collider:setLinearVelocity(0, 0)
		self.collider:setType("static")
		
		if not withoutLegs then
			self.legsAnimation.currentFrame = 1
		end
	end
end

-- Sets weapon to enemy by weapon instance
function Enemy:setWeapon(weapon)
	self.weapon = weapon
	if weapon == nil then
		self:setBodyType("unarmed")
	else
		weapon.owner = self
		self:setBodyType(weapon.name)
	end
end

-- Sets new weapon to enemy by weapon name
function Enemy:setNewWeapon(name)
	if name == nil then
		self:setWeapon(nil)
	else
		self:setWeapon(wm:createWeapon(name, self))
	end
	
	return self
end

-- Sets enemy rotation
function Enemy:setRotation(rotation)
	self.rotation = math.rad(rotation)
	
	return self
end

-- Tries to shoot if weapon can shoot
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
			if not self.holdWeapon then
				self.weapon:drop()
			end
			self:setWeapon(nil)
		end
	end
end

-- Shoots without any checks
function Enemy:shoot(camera, world, frendlyFire)
	self.weapon:shoot(camera, world, frendlyFire)
end

-- Kills enemy
function Enemy:kill(rotation, weapon)
	if self:isAlive() then
		if self.hp and self.hp > 0 then
			self.hp = math.max(self.hp - (weapon and weapon.damage or 1), 0)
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
					rotation or (self.rotation + math.pi / 2),
					nil, self.corpseVelocity
				)
				
				self:destroy()
				
				if self.weapon then
					if self.holdWeapon then
						self:setWeapon(nil)
					else
						self.weapon:drop()
					end
				end
			else
				self._rememberKillRotation = rotation
			end
		end
	end
end

-- Checks if enemy is alive
function Enemy:isAlive()
	return not self.collider:isDestroyed()
end

-- Checks if enemy is killed
function Enemy:isKilled()
	return self.collider:isDestroyed()
end

-- Kills player on contact
function Enemy:killPlayer(camera)
	if not self.frozen then
		if options.video.shake == 1 then
			camera:shake(6, 0.25, options.video.fps == 0 and 60 or options.video.fps)
		end
		
		am:play("assets/sfx/sounds/weapons/unarmed.ogg")
		
		local data = self.collider:getEnterCollisionData("Player")
		local collider = data.collider
		local player = collider.owner
		
		if settings.GOD_MODE == 1 or settings.GOD_MODE == 3 or self.cantKill then
			local dx, dy = self.x - player.x, self.y - player.y
			scm:add("kill", self)
			return self:kill(math.atan2(dy, dx))
		elseif player:isAlive() then
			local dx, dy = player.x - self.x, player.y - self.y
			player:kill(math.atan2(dy, dx))
		end
	end
end

-- Checks if there is an obstacle between two points
function Enemy:hasObstacle(sx, sy, fx, fy, forSeeing, withoutObjects)
	if sx == fx and sy == fy then
		return false
	end
	
	local obstacle = false
	
	self.collider.world:rayCast(sx, sy, fx, fy, function(fixture)
		local collider = fixture:getUserData()
		local class = collider.collision_class
		
		if class == "Wall" or class == "Door" then
			obstacle = true
			return 0
		end
		
		if not forSeeing and class == "Hole" then
			obstacle = true 
			return 0
		end
		
		if not forSeeing and class == "Glass" then
			obstacle = true 
			return 0
		end
		
		if not withoutObjects and class == "Object" and (not forSeeing or collider.owner.layer == "upper") then
			obstacle = true 
			return 0
		end
		
		return 1
	end)
	
	return obstacle
end

-- Sets manual trigger to enemy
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
		self.pathDesc = "trigger"
	else
		self.targetPos = { x = tx, y = ty }
	end
end

-- Sets manual movement point to enemy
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

-- Sets manual enemy position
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

-- Sets enemy walk and run speed
function Enemy:setSpeed(walk, run)
	if walk then
		self.walkSpeed = walk
	end
	if run then
		self.runSpeed = run
	end
	
	return self
end

-- Sets if enemy should be frozen or not
function Enemy:setFrozen(frozen)
	self.frozen = frozen
	
	if frozen then
		self.collider:setType("static")
	else
		self.collider:setType("dynamic")
	end
	
	return self
end

-- Sets enemy body type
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
		self.shoulderCollider:destroy()
		
		if self.weapon then
			self.weapon = nil
		end
	end
end

-- Draws enemy behavior path for debug
function Enemy:drawBehavior()
	local startX, startY
	local endX, endY
	
	pl:setColor(1, 3)
	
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

-- Destroys enemy colliders
function Enemy:destroy()
	if self:isAlive() then
		self.collider:destroy()
		self.shoulderCollider:destroy()
	end
end

-- Sets showing of enemy
function Enemy:setHide(hide)
	self.hide = hide
	
	return self
end

-- Sets if enemy body type needs to be self-updatable in scenes
function Enemy:setUpdateBodyType(update)
	self.updateBody = update
	
	return self
end

-- Gets current enemy speed
function Enemy:getSpeed(speed)
	local s
	if speed == "walk" then
		s = self.weapon and self.weapon.walkPercent and self.walkSpeed * self.weapon.walkPercent / 100 or self.walkSpeed
	elseif speed == "run" then
		s = self.weapon and self.weapon.walkPercent and self.runSpeed * self.weapon.walkPercent / 100 or self.runSpeed
	end
	
	if self.gm:isStairsCell(self.gm:toCell(self.x, self.y)) then
		s = s * (100 - settings.STAIRS_SPEED_PERCENT) / 100
	end
	
	return s
end

-- Finds nearest cell if trigger is close to object
function Enemy:checkForObjects(tr, tc)
	local map = self.gm.pathMap
	
	if not map[tr] or not map[tr][tc] then
		return tr, tc
	end
	
	if not (map[tr][tc].up or map[tr][tc].down or map[tr][tc].left or map[tr][tc].right) then
		if map[tr + 1] and map[tr + 1][tc] and map[tr + 1][tc].up then
			return tr + 1, tc
		elseif map[tr - 1] and map[tr - 1][tc] and map[tr - 1][tc].down then
			return tr - 1, tc
		elseif map[tr] and map[tr][tc + 1] and map[tr][tc + 1].left then
			return tr, tc + 1
		elseif map[tr] and map[tr][tc - 1] and map[tr][tc - 1].right then
			return tr, tc - 1
		else
			return nil
		end
	end
	
	return tr, tc
end

-- Sets enemy vision angle
function Enemy:setVisionAngle(angle)
	self.visionAngle = math.rad(angle)
	
	return self
end

-- Sets enemy hearing radius
function Enemy:setHearingRadius(radius)
	self.hearBulletRadius = radius
	self.hearPlayerRadius = radius
	
	return self
end

-- Draws off-screen marker pointing to enemy
function Enemy:drawMark()
    if not self.gm or not self.gm.player or not self.gm.player:isAlive() then return end
	if not (self.triggerPos and not self.triggerReachedTime and self.goToTriggerDelay <= 0) and not self.alwaysShowMark then return end
	
    local camera = self.gm.params.camera
    local zoom = settings.ZOOM

    local buffer_world = 24
    local pad_px = 24
    local drawScale = 3
	local clampX = 256
	local clampY = 192
	
    if not Enemy._markImage then
        Enemy._markImage = love.graphics.newImage("assets/gfx/imgs/hud/enemy_mark.png")
    end
    local marker = Enemy._markImage
    if not marker then return end

    local screenW, screenH = canvas:getDimensions()

    local camX, camY = camera.x, camera.y
    local halfW = (screenW / zoom) * 0.5
    local halfH = (screenH / zoom) * 0.5

    local ex, ey = self.x, self.y

    if ex >= camX - halfW - buffer_world and ex <= camX + halfW + buffer_world
       and ey >= camY - halfH - buffer_world and ey <= camY + halfH + buffer_world then
        return
    end

    local pad_world = pad_px / zoom

    local left   = camX - halfW + pad_world
    local right  = camX + halfW - pad_world
    local top    = camY - halfH + pad_world
    local bottom = camY + halfH - pad_world

    local dx = ex - camX
    local dy = ey - camY
    local ang = math.atan2(dy, dx)
    local cosA = math.cos(ang)
    local sinA = math.sin(ang)

    local candidates = {}

    local function tryVertical(X)
        if math.abs(cosA) < 1e-6 then return end
        local t = (X - camX) / cosA
        if t <= 0 then return end
        local y = camY + sinA * t
        if y >= top and y <= bottom then
            table.insert(candidates, {t = t, x = X, y = y})
        end
    end
	
    local function tryHorizontal(Y)
        if math.abs(sinA) < 1e-6 then return end
        local t = (Y - camY) / sinA
        if t <= 0 then return end
        local x = camX + cosA * t
        if x >= left and x <= right then
            table.insert(candidates, {t = t, x = x, y = Y})
        end
    end

    tryVertical(left)
    tryVertical(right)
    tryHorizontal(top)
    tryHorizontal(bottom)

    local posX, posY
    if #candidates > 0 then
        table.sort(candidates, function(a,b) return a.t < b.t end)
        posX = candidates[1].x
        posY = candidates[1].y
    else
        posX = math.max(left, math.min(right, ex))
        posY = math.max(top, math.min(bottom, ey))
    end

    local distLeft   = math.abs(posX - left)
    local distRight  = math.abs(posX - right)
    local distTop    = math.abs(posY - top)
    local distBottom = math.abs(posY - bottom)
    local minD = math.min(distLeft, distRight, distTop, distBottom)

    local rotationCardinal
    local eps = 1e-6
    if distLeft <= minD + eps then
        rotationCardinal = math.pi
    elseif distRight <= minD + eps then
        rotationCardinal = 0
    elseif distTop <= minD + eps then
        rotationCardinal = -math.pi / 2
    else
        rotationCardinal = math.pi / 2
    end

	local function clamp(x, mn, mx)
		return math.min(math.max(x, mn), mx)
	end

    local screenCx = screenW * 0.5
    local screenCy = screenH * 0.5

    local screenX = screenCx + (posX - camX) * zoom
	if rotationCardinal == -math.pi / 2 or rotationCardinal == math.pi / 2 then
		screenX = clamp(screenX, clampX, screenW - clampX)
	end

    local screenY = screenCy + (posY - camY) * zoom
	if rotationCardinal == math.pi or rotationCardinal == 0 then
		screenY = clamp(screenY, clampY, screenH - clampY)
	end

    love.graphics.push()
    love.graphics.origin()

    local mw, mh = marker:getWidth(), marker:getHeight()
    local rotation = rotationCardinal

    local alpha = 1
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.draw(marker, screenX, screenY, rotation, drawScale, drawScale, mw * 0.5, mh * 0.5)
    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.pop()
end

-- Sets callback function on finding trigger
function Enemy:setOnFindTrigger(func)
	self.onFindTrigger = func
	
	return self
end

-- Sets if enemy should drop weapon or not
function Enemy:setHoldWeapon(hold)
	self.holdWeapon = hold
	
	return self
end

-- Sets enemy corpse velocity
function Enemy:setCorpseVelocity(vel)
	self.corpseVelocity = vel
	
	return self
end

function Enemy:setAlwaysShowMark(show)
	self.alwaysShowMark = show
	
	return self
end

return Enemy