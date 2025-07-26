local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"

local Player = require "classes.entities.player"
local Enemy = require "classes.entities.enemy"
local Glass = require "classes.entities.glass"
local Door = require "classes.entities.door"

local TileSheet = require "classes.helpers.tilesheet"
local TileLayer = require "classes.helpers.tilelayer"
local SimpleAnimation = require "classes.helpers.simpleanimation"
local SpriteSheet = require "classes.helpers.spritesheet"
local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"
local bm = require "classes.managers.bulletmanager"
local sm = require "classes.managers.savemanager"
local tm = require "classes.managers.textmanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"
local options = require "config.options"

options.load()

local GameManager = {}
GameManager.__index = GameManager

function GameManager:new(state)
    local self = setmetatable({}, GameManager)
	
	self.state = state
	self.startState = state
	
	self:reset()
	
    return self
end

function GameManager:reset()
	self.exitArrow = SimpleAnimation:new("assets/gfx/imgs/hud/arrow_down.png", 0.075)
	
	self.downLayers = {}
	self.upLayers = {}
	self.enemies = {}
	self.doors = {}
	self.glasses = {}
	
	self.entities = {}
	self.linesActive = false
    self.linesAttaching = false
    self.linesDetaching = false
    self.linesTimer = 0
    self.linesHeight = 0
	
	self.fadeOnLeave = true
	self.fadeOnLeaveTime = 0.2
	self.fadeOnLeaveWait = 0.1
	self.leaving = false

	self.blinkTimer = 0
	
	self.overlayColor = {0, 0, 0, 0}
	
	self.switchedComplete = false
end

function GameManager:defaultEnter(old_state, params)
	am:stop("assets/sfx/musics/levels/complete.wav")

	self.params = params
	
	if params.fade then
		self.isStartFading = true
		self.isStartWaiting = true
		Timer.after(params.fadeWait, function()
			params.camera:fade(params.fadeTime, {0, 0, 0, 0})
			self.isStartWaiting = false
			Timer.after(params.fadeTime, function()
				self.isStartFading = false
			end)
			params.fade = nil
			params.fadeTime = nil
			params.fadeWait = nil
			
			if type(self.load) == "function" then
				self:load()
			end
			self:script()
			
			if self.state == "level" then
				if self.player and settings.GOD_MODE == 1 then
					self.player:setNewWeapon("minigun")
				end
			end
			
			if not self.offStartMusic then
				self:playMusic()
			end
		end)
		return
	end

	self:script()
	
	if self.state == "level" then
		if self.player and settings.GOD_MODE == 1 then
			self.player:setNewWeapon("minigun")
		end
	end
	
	if not self.offStartMusic then
		self:playMusic()
	end
end

function GameManager:defaultUpdate(dt, params)
	self.params.camera:update(dt)

	if not self.isStartWaiting then
		if self.state == "level" and self.startAlpha then
			if self.startAlpha == 1 then
				self.blinkTimer = self.blinkTimer + dt
			end
			self:updateStartAlpha(dt)
		end
		
		if self.timer then
			self.timer:update(dt)
		end
		
		self.params.world:update(dt)
		bm:update(self.params.camera, dt)
		tm.update(dt)
		
		if self.spriteset then
			self.spriteset:update(dt)
		end
		
		if not self.leaving then
			self:updateLines(dt)
			
			for i = #self.enemies, 1, -1 do
				local enemy = self.enemies[i]
				if enemy:isKilled() then
					table.remove(self.enemies, i)
				else
					enemy:update(self.player, self.params, self.state, self.startName, dt)
				end
			end
			
			if self.player then
				self.player:update(self.params.camera, self.params.world, self.state, self.startName, dt)
			end
				
			for _, door in ipairs(self.doors) do
				door:update(dt)
			end
			
			if self.state == "level" then
				if not self.startName then
					if love.mouse.isDown(1) then
						if self.player:isAlive() and self.player.weapon and self.player.weapon.isAutomatic then
							self.player:tryShoot(self.params.camera, self.params.world)
						end
					end
				end

				if #self.enemies == 0 and not self.isStartFading then
					self.exitArrow:update(dt)
					if self.player and self.player.collider:enter("Exit") and not self.leaving then
						local vx, vy = self.player.collider:getLinearVelocity()
						if vx ~= 0 or vy ~= 0 then
							self.params.lastWeapon = self.player.weapon
							self:switchToNextState()
						end
					end
					if self.completeScene and not self.switchedComplete then
						self.switchedComplete = true
						self:playSound("other/complete")
						self:switchMusic("levels/complete")
					end
				end
				
				if self.player then
					self.params.camera:follow(self.player.x, self.player.y)
				end
			elseif self.state == "scene" then
				local screenW, screenH = love.graphics.getDimensions()
				
				if self.cameraFollowPlayer then
					self:setCameraPosition(self.player.x, self.player.y, true)
				else
					self:setCameraPosition(screenW / (2 * settings.ZOOM), screenH / (2 * settings.ZOOM))
				end
			elseif self.state == "ui" then
				self:updateSelectedButton()
			end
		end
	end
end

function GameManager:defaultDraw(params)
	if not self.isStartWaiting then
		love.graphics.clear(self.fillColor or self.fill or settings.FILL_COLOR_DAY)
		
		if self.state ~= "ui" then
			self:drawDown(self.params.camera)
				
			wm:drawDroppedWeapons(self.params.camera)
			
			if self.player then
				self.player:drawLegs(self.params.camera)
			end
			
			self:drawEnemiesLegs(self.params.camera)
			
			if self.player then
				self.player:drawBody(self.params.camera)
			end
				
			self:drawEnemiesBodies(self.params.camera)
				
			self:drawEntities(self.params.camera)
			
			bm:draw(self.params.camera)
			
			self:drawDoors(self.params.camera)
			
			self:drawGlasses(self.params.camera)
				
			self:drawUp(self.params.camera)

			self:drawExit(self.params.camera)
			
			if self.bigText then
				self:drawBigText()
			end
			
			if self.player and self.state == "level" then
				self.player:drawAmmo()
			end
				
			if self.player and self.player:isKilled() then
				local text = tm.upper(string.format(self:getGlobal("restart"), options.controls.restart))
				self.player:drawCornerText(text, self.params.fonts)
			end
			
			if self.player and self.player:isAlive() and #self.enemies == 0 then
				local text
				if self.completeScene then
					text = tm.upper(self:getGlobal("level_completed"))
				else
					text = tm.upper(self:getGlobal("stage_completed"))
				end
				self.player:drawCornerText(text, self.params.fonts)
			end
			
			self:drawOverlayColor()
			
			self:drawLines()
			
			tm.draw()
			
			self:drawStartName()
		else
			self:drawCaption()
			
			self:drawButtons()
			
			if self.identity == "main_menu" then
				self:drawBuildVersion()
			end
		end
	end
		
	self.params.camera:draw()

	if not self.isStartWaiting then
		self:debugdraw()

		if self.state ~= "scene" and not self.startName then
			self.params.cursor:draw()
		end
	end
end

function GameManager:defaultMousepressed(x, y, button)
	if not self.isStartWaiting then
		if self.state == "level" and not self.startName then
			self.player:mousepressed(x, y, button, self.params)
		elseif self.state == "scene" then
			tm.mousepressed(x, y, button)
		elseif self.state == "ui" then
			if button == 1 and self.buttonGroups and not self.globalTimer then
				local buttons = self.buttonGroups[self.activeGroup]
				
				for i = 1, #buttons do
					for j = 1, #buttons[i] do
						local buttonObj = buttons[i][j]
						local bx, by, bw, bh = buttonObj.x, buttonObj.y, buttonObj.w, buttonObj.h
						if x >= bx and x <= bx + bw and y >= by and y <= by + bh then
							self.selected = {i, j}
							buttonObj.action()
							break
						end
					end
				end
			end
		end
	end
end

function GameManager:defaultMousereleased(x, y, button)
    if self.state == "level" and self.startAlpha == 1 and not self.isStartFading then
        self.startName = false
		self:playSound("other/level_start")
        return
    end
end

function GameManager:defaultKeypressed(key)
	if not self.isStartWaiting then
		if key == "escape" and not self.leaving and self.identity ~= "main_menu" then
			self:setLevelComplete(false)
			self:setMusicContinue(self.identity == "options_menu")
			self:setNextState("main_menu")
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:switchToNextState()
		end
		
		if self.state == "level" and not self.startName then
			if key == options.controls.restart then
				if self.player:isKilled() then
					self:switchToRestart()
				elseif self.player:isAlive() and settings.GOD_MODE == 1 then
					if options.video.shake == 1 then
						self.params.camera:shake(6, 0.25, options.video.fps)
					end
					
					am:play("assets/sfx/sounds/weapons/unarmed.wav")
					
					self.player:kill()
				end
			end
		elseif self.state == "scene" then
			if key == options.controls.skip and not self.blockSkipping then
				if self.nextState and not self.leaving then
					return self:switchToNextState(true)
				end
				if not self.leaving then
					return self:switchToPrevState()
				end
			end
		elseif self.state == "ui" then
			if not self.globalTimer and self.buttonGroups then
				local buttons = self.buttonGroups[self.activeGroup]
				local button = buttons[self.selected[1]][self.selected[2]]
				
				if key == options.controls.up then
					if button.activeGroup and button.activeGroup.up then
						self.activeGroup = button.activeGroup.up
						self.selected = {1, 1}
					else
						self.selected[1] = (self.selected[1] - 2) % #buttons + 1
					end
				elseif key == options.controls.down then
					if button.activeGroup and button.activeGroup.down then
						self.activeGroup = button.activeGroup.down
						self.selected = {1, 1}
					else
						self.selected[1] = self.selected[1] % #buttons + 1
					end
				elseif key == options.controls.left then
					if button.activeGroup and button.activeGroup.left then
						self.activeGroup = button.activeGroup.left
						self.selected = {1, 1}
					else
						self.selected[2] = (self.selected[2] - 2) % #buttons[1] + 1
					end
				elseif key == options.controls.right then
					if button.activeGroup and button.activeGroup.right then
						self.activeGroup = button.activeGroup.right
						self.selected = {1, 1}
					else
						self.selected[2] = self.selected[2] % #buttons[1] + 1
					end
				elseif key == options.controls.confirm then
					local button = buttons[self.selected[1]][self.selected[2]]
					button.action()
				end
			end
		end
	end
end

function GameManager:defaultKeyreleased(key)
    if self.state == "level" and self.startAlpha == 1 and key ~= "escape" and not self.isStartFading then
        self.startName = false
		self:playSound("other/level_start")
        return
    end
end

function GameManager:defaultLeave()
	self:cancelGlobalTimer()

	for _, layer in ipairs(self.downLayers) do
		layer:destroy()
	end
	for _, layer in ipairs(self.upLayers) do
		layer:destroy()
	end
	
	for _, enemy in ipairs(self.enemies) do
		if enemy.collider and enemy:isAlive() then
			enemy.collider:destroy()
		end
	end
	
	for _, door in ipairs(self.doors) do
		self.params.world:removeJoint(door.joint)
		if door.collider and not door.collider:isDestroyed() then
			door.collider:destroy()
		end
		if door.anchor and not door.anchor:isDestroyed() then
			door.anchor:destroy()
		end
	end
	
	for _, glass in ipairs(self.glasses) do
		if glass.collider and not glass.collider:isDestroyed() then
			glass.collider:destroy()
		end
	end
	
	if self.invisibleWalls then
		for _, collider in ipairs(self.invisibleWalls) do
			if not collider:isDestroyed() then
				collider:destroy()
			end
		end
	end
	
	bm:destroy()
	
	if self.exitCollider then
		self.exitCollider:destroy()
	end
	
	if self.player and self.player:isAlive() then
		self.player.collider:destroy()
	end
	
	wm.droppedWeapons = {}
	
	if self.musicPath and self.musicStopOnLeave then
		self:stopMusic()
	end
	
	Timer.clear()
	tm.clear()
	
	self.buttonGroups = nil
	
	self:reset()
end

function GameManager:drawOverlayColor()
	if self.overlayColor then
		love.graphics.setColor(self.overlayColor)
		love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())
		love.graphics.setColor(1, 1, 1, 1)
	end
end

function GameManager:switchToRestart()
	local stop = self.musicStopOnLeave
	self.musicStopOnLeave = false
	
	self:leave()
	
	self.musicStopOnLeave = stop
	
	Gamestate.push(self.params.gamestates.scene_restart, self.params)
end

local Help = require "classes.helpers.helpfunctions"

function GameManager:buildPathMap(wallMap)
    local rows = #wallMap
    local cols = #wallMap[1]
    local tileSize = self.tileset.tileWidth
    local imageData = self.tileset.imageData

    local function isBlocked(hitboxes, side)
        for _, box in ipairs(hitboxes) do
            if side == "left"
            and box.x == 0 and box.h == tileSize then
                return true
            elseif side == "right"
            and box.x + box.w == tileSize and box.h == tileSize then
                return true
            elseif side == "top"
            and box.y == 0 and box.w == tileSize then
                return true
            elseif side == "bottom"
            and box.y + box.h == tileSize and box.w == tileSize then
                return true
            end
        end
        return false
    end

    self.pathMap = {}

    for row = 1, rows do
        self.pathMap[row] = {}
        for col = 1, cols do
            local coords = wallMap[row][col]
            local up, down, left, right = true, true, true, true

            if coords[1] ~= 0 and coords[2] ~= 0 then
                local quad = self.tileset.tiles[coords[1]][coords[2]]
                local mapper = hf.getEdgeRectsMapper(imageData, quad)
                local hitboxes = mapper(0, 0)

                left = not isBlocked(hitboxes, "left")
                right = not isBlocked(hitboxes, "right")
                up = not isBlocked(hitboxes, "top")
                down = not isBlocked(hitboxes, "bottom")
            end

            self.pathMap[row][col] = {
                up = up,
                down = down,
                left = left,
                right = right,
            }
        end
    end
end

function GameManager:tk(coord)
    return string.format("%d_%d", coord[1], coord[2])
end

function GameManager:drawBigText()
	local prevFont = love.graphics.getFont()
	local font = self.params.fonts.pixel128

	local screenWidth = love.graphics.getWidth()
	local screenHeight = love.graphics.getHeight()

	local lines = {}
	for line in self.bigText:gmatch("[^\n]+") do
		table.insert(lines, line)
	end

	local lineSpacing = 25
	local lineHeight = font:getHeight()
	local totalHeight = (#lines * lineHeight) + ((#lines - 1) * lineSpacing)

	local startY = (screenHeight - totalHeight) / 2

	love.graphics.setFont(font)

	for i, line in ipairs(lines) do
		local y = startY + (i - 1) * (lineHeight + lineSpacing)
		love.graphics.printf(line, 0, y, screenWidth, "center")
	end

	love.graphics.setFont(prevFont)
end

function GameManager:setTileSet(image)
	self.tileset = TileSheet:new(image)
end

function GameManager:setTileOffset(r, c)
	self.tileOffsetRow = r
	self.tileOffsetCol = c
end

function GameManager:setSpriteSet(path, tileW, tileH)
	self.spriteset = SpriteSheet:new(path, tileW, tileH)
end

function GameManager:setBigText(text)
	self.bigText = tm.upper(text)
end

function GameManager:createEntity(data, r, c, rotation)
	if type(data[1]) == "table" and type(data[1][1]) == "string" then
		for _, entry in ipairs(data) do
			self:createEntity(entry, r, c)
		end
		return
	end

	local entity = {
		name = data[1],
		frames = data[2],
		scale = data[3], 
		frameDuration = data[4],
		offsetX = data[5] or 0,
		offsetY = data[6] or 0,
		r = r or 0,
		c = c or 0,
		mx = 0,
		my = 0,
		rotation = rotation or 0
	}
	
	table.insert(self.entities, entity)
	
	if r and c then
		self:moveEntity(data, r, c)
	end
end

function GameManager:findEntity(data)
	local results = {}

	if type(data[1]) == "table" and type(data[1][1]) == "string" then
		for _, entry in ipairs(data) do
			local found = self:findEntity(entry)
			for _, e in ipairs(found) do
				table.insert(results, e)
			end
		end
	else
		local targetName = data[1]
		for _, entity in ipairs(self.entities) do
			if entity.name == targetName then
				table.insert(results, entity)
			end
		end
	end

	return results
end

function GameManager:moveEntity(data, r, c, t, curve)
	local entities = self:findEntity(data)

	for _, entity in ipairs(entities) do
		if t and t > 0 then
			Timer.tween(t, entity, { r = r, c = c }, curve or "in-out-quad")
		else
			entity.r = r
			entity.c = c
		end
	end
end

function GameManager:replaceEntity(ent1, ent2)
	local oldEntities = self:findEntity(ent1)
	if #oldEntities == 0 then return end

	local posR, posC = oldEntities[1].r, oldEntities[1].c

	for _, old in ipairs(oldEntities) do
		for i = #self.entities, 1, -1 do
			if self.entities[i] == old then
				table.remove(self.entities, i)
			end
		end
	end

	self:createEntity(ent2, posR, posC)
end

function GameManager:startShakeEntity(data, line, freq, scale)
	local entities = self:findEntity(data)

	for _, entity in ipairs(entities) do
		entity.mx, entity.my = 0, 0
		if line == "x" then
			entity.mx = scale or 1
		else
			entity.my = scale or 1
		end

		entity.shakeTimer = Timer.every(freq or 0.1, function()
			entity.mx = -entity.mx
			entity.my = -entity.my
		end)
	end
end

function GameManager:stopShakeEntity(data)
	local entities = self:findEntity(data)

	for _, entity in ipairs(entities) do
		if entity.shakeTimer then
			Timer.cancel(entity.shakeTimer)
			entity.mx = 0
			entity.my = 0
		end
	end
end

function GameManager:drawEntities(camera)
	camera:attach()

	for _, entity in ipairs(self.entities) do
		self.spriteset:draw(
			{ entity.name, entity.frames, entity.scale, entity.frameDuration },
			entity.r,
			entity.c,
			entity.mx,
			entity.my,
			entity.rotation,
			entity.offsetX,
			entity.offsetY
		)
	end
	
	camera:detach()
end

function GameManager:setDayTime(day)
	if day then
		self.fill = settings.FILL_COLOR_DAY
	else
		self.fill = settings.FILL_COLOR_NIGHT
	end
end

function GameManager:addToLayer(layer, map, class)
	if class == "Wall" then
		self:buildPathMap(map)
	end
	
	table.insert(layer, TileLayer:new(self.params.world, self.tileset, map, class))
end

function GameManager:createPlayer(r, c)
	local width = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local height = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16
	
	self.player = Player:new(self.params.world, (c - 0.5) * width, (r - 0.5) * height)
	
	if self.state == "level" then
		self:setCameraPosition((c - 0.5) * width, (r - 0.5) * height, true)
	end
	
	return self.player
end

function GameManager:setCameraPosition(x, y, force)
	if not self.cameraLockX and not self.cameraLockY or force then 
		self.params.camera.x = x
		self.params.camera.y = y
		self.params.camera.target_x = x
		self.params.camera.target_y = y
	end
end

function GameManager:lockCamera(r, c, t, inCoords, wait)
	if self.lastLockTimer then
		Timer.cancel(self.lastLockTimer)
	end

	local width = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local height = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16
	
	self.cameraLockX = inCoords and r or c * width
	self.cameraLockY = inCoords and c or r * height
	
	if t and t ~= 0 then
		self.lastLockTimer = Timer.tween(t, self.params.camera, {
			x = self.cameraLockX, 
			y = self.cameraLockY,
			target_x = self.cameraLockX, 
			target_y = self.cameraLockY, 
		})
		if wait then
			wait(t)
		end
	else
		self.params.camera.x = self.cameraLockX
		self.params.camera.y = self.cameraLockY
		self.params.camera.target_x = self.cameraLockX
		self.params.camera.target_y = self.cameraLockY
	end
end

function GameManager:zoomCamera(z, t)
	if self.lastZoomTimer then
		Timer.cancel(self.lastLockTimer)
	end
	
	if t and t ~= 0 then
		self.lastZoomTimer = Timer.tween(t, self.params.camera, {
			scale = z
		})
	else
		self.params.camera.scale = z
	end
end

function GameManager:fadeCamera(toColor, duration, wait, realCamera)
    local toCol = toColor[1] and toColor or toColor == "out" and {0, 0, 0, 0} or {0, 0, 0, 1}
	
    if realCamera then
        self.params.camera:fade(duration or 0.2, toCol)
	else
		if self.cameraTimer then
			Timer.cancel(self.cameraTimer)
		end
	
		local fromCol = { unpack(self.overlayColor) }
		local t = 0

		self.cameraTimer = Timer.during(duration or 0.2, function(dt)
			t = t + dt
			local s = math.min(t / (duration or 0.2), 1)
			for i = 1, 4 do
				self.overlayColor[i] = fromCol[i] + (toCol[i] - fromCol[i]) * s
			end
		end)
    end

    if wait then
        wait(duration or 0.2)
    end
end

function GameManager:setLastWeaponToPlayer()
	if self.params.lastWeapon then
		local weapon = wm:createWeapon(self.params.lastWeapon.name, self.player)
		weapon.ammo = self.params.lastWeapon.ammo
		self.player:setWeapon(weapon)
	end
end

function GameManager:createEnemy(image, r, c, behavior)
	local enemy = Enemy:new(self.params.world, image, r, c, self.pathMap, behavior)
	table.insert(self.enemies, enemy)
	return enemy
end

function GameManager:setExitArrow(r, c)
	self.exitPos = {r, c}
end

function GameManager:setExitCollider(r, c, w, h)
	local tileW = self.tileset.tileWidth
	local tileH = self.tileset.tileHeight
	local world = self.params.world

	local x = c * tileW + w * tileW / 2
	local y = r * tileH + h * tileH / 2

	local collider = world:newRectangleCollider(x, y, w * tileW, h * tileH)
	collider:setType("static")
	collider:setFriction(0)
	collider:setCollisionClass("Exit")

	self.exitCollider = collider
end

function GameManager:createDoor(pos, r, c, direction)
	local quad = self.tileset.tiles[pos[1]][pos[2]]
    local imageData = self.tileset.imageData
    local tileWidth = self.tileset.tileWidth
    local tileHeight = self.tileset.tileHeight

    local door = Door:new(self.params.world, self.tileset, quad, r - 1, c - 1, direction)
    table.insert(self.doors, door)
	
	return door
end

function GameManager:createGlass(pos1, pos2, r, c)
	local quad1 = self.tileset.tiles[pos1[1]][pos1[2]]
	local quad2 = self.tileset.tiles[pos2[1]][pos2[2]]
    local imageData = self.tileset.imageData
    local tileWidth = self.tileset.tileWidth
    local tileHeight = self.tileset.tileHeight

    local glass = Glass:new(self.params.world, self.tileset, quad1, quad2, r - 1, c - 1)
    table.insert(self.glasses, glass)
	
	if self.pathMap then
		if glass.orientation == "vertical" then
			self.pathMap[r][c].right = false
			self.pathMap[r][c + 1].left = false
		else
			self.pathMap[r][c + 1].down = false
			self.pathMap[r + 1][c + 1].up = false
		end
	end
	
	return glass
end

function GameManager:drawDown(camera)
	camera:attach()
	
    for _, layer in ipairs(self.downLayers) do
        layer:draw(self.tileOffsetRow or 0, self.tileOffsetCol or 0)
    end
	
	camera:detach()
end

function GameManager:drawUp(camera)
	camera:attach()
	
    for _, layer in ipairs(self.upLayers) do
        layer:draw(self.tileOffsetRow or 0, self.tileOffsetCol or 0)
    end
	
	camera:detach()
end

function GameManager:drawEnemiesLegs(camera)
    for _, enemy in ipairs(self.enemies) do
        enemy:drawLegs(self.params.camera)
	end
end

function GameManager:drawEnemiesBodies(camera)
    for _, enemy in ipairs(self.enemies) do
        enemy:drawBody(self.params.camera)
	end
end

function GameManager:drawDoors(camera)
    for _, door in ipairs(self.doors) do
        door:draw(self.params.camera)
	end
end

function GameManager:drawGlasses(camera)
    for _, glass in ipairs(self.glasses) do
        glass:draw(self.params.camera)
	end
end

function GameManager:drawExit(camera)
    if #self.enemies == 0 then
		camera:attach()
		
		if self.exitPos then
			self.exitArrow:draw(self.exitPos[1], self.exitPos[2])
		end
		
		camera:detach()
	end
end

function GameManager:switchToNextState(skipped)
	self.leaving = true
	
	if self.musicStopOnLeave or skipped then
		self:stopMusic()
	end
	
	if self.player and self.player:isAlive() then
		self.player:stopMoving()
	end
	
	if skipped then
		self.fadeOnLeave = true
		self.fadeOnLeaveTime = 0.2
		self.fadeOnLeaveWait = 0.1
		
		local current = self
		while current.nextState and current.nextState.state == "scene" and current.nextState.continueSkipping do
			current = current.nextState
		end
		self.nextState = current.nextState
		self.musicStopOnLeave = current.musicStopOnLeave
	end
	
	if self.fadeOnLeave then
		self.params.fade = true
		self.params.fadeTime = self.fadeOnLeaveTime
		self.params.fadeWait = self.fadeOnLeaveWait
		
		self.params.camera:fade(self.fadeOnLeaveTime, {0, 0, 0, 1}, function()
			if self.completeScene then
				sm:set("level", math.min(sm:get("level") + 1, settings.LEVEL_COUNT))
				self.params.nextState = self.nextState
				Timer.after(self.fadeOnLeaveWait, function() 
					am:stopAllSounds()
					Gamestate.switch(self.params.gamestates.scene_complete, self.params)
				end)
			else
				Timer.after(self.fadeOnLeaveWait, function() 
					am:stopAllSounds()
					Gamestate.switch(self.nextState, self.params)
				end)
			end
		end)
	else
		am:stopAllSounds()
		if self.completeScene then
			sm:set("level", sm:get("level") + 1)
			self.params.nextState = self.nextState
			Gamestate.switch(self.params.gamestates.scene_complete, self.params)
		else
			Gamestate.switch(self.nextState, self.params)
		end
	end
end

function GameManager:switchToPrevState()
	Gamestate.pop()
	Gamestate.current():enter(self, self.params)
end

function GameManager:debugdraw()
	self.params.world:draw(0.4, self.params.camera, settings.SHOW_HITBOX == 1, settings.SHOW_AREAS == 1)
	for _, enemy in ipairs(self.enemies) do
		if settings.SHOW_AREAS == 1 and self.player:isAlive() then
			enemy:drawVisionCone(self.params.camera)
		end
		if settings.SHOW_PATHFIND == 1 and enemy.debugRays then
			enemy:drawPathfind(self.params.camera)
		end
	end
end

function GameManager:attachLines(duration)
    if not self.linesActive and not self.linesAttaching then
        self.linesAttaching = true
        self.linesDetaching = false
        self.linesTimer = 0
        self.transitionDuration = duration ~= nil and duration or settings.SCENE_LINES_DURATION
    end
end

function GameManager:detachLines(duration)
    if self.linesActive and not self.linesDetaching then
        self.linesDetaching = true
        self.linesAttaching = false
        self.linesTimer = 0
        self.transitionDuration = duration ~= nil and duration or settings.SCENE_LINES_DURATION
    end
end

function GameManager:updateLines(dt)
	if self.linesAttaching then
        if self.transitionDuration == 0 then
            self.linesHeight = settings.SCENE_LINES_HEIGHT
            self.linesAttaching = false
            self.linesActive = true
        else
            self.linesTimer = self.linesTimer + dt
            local t = math.min(self.linesTimer / self.transitionDuration, 1)
            self.linesHeight = settings.SCENE_LINES_HEIGHT * t

            if t >= 1 then
                self.linesAttaching = false
                self.linesActive = true
            end
        end

    elseif self.linesDetaching then
        if self.transitionDuration == 0 then
            self.linesHeight = 0
            self.linesDetaching = false
            self.linesActive = false
        else
            self.linesTimer = self.linesTimer + dt
            local t = math.min(self.linesTimer / self.transitionDuration, 1)
            self.linesHeight = settings.SCENE_LINES_HEIGHT * (1 - t)

            if t >= 1 then
                self.linesDetaching = false
                self.linesActive = false
            end
        end
    end
end

function GameManager:drawLines()
	if self.linesHeight > 0 then
		love.graphics.setColor(0, 0, 0, 1)
		love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), self.linesHeight)
		love.graphics.rectangle("fill", 0, love.graphics.getHeight() - self.linesHeight, love.graphics.getWidth(), self.linesHeight)
		love.graphics.setColor(1, 1, 1, 1)
	end
end

function GameManager:setMusic(path)
	self.musicPath = "assets/sfx/musics/" .. path .. ".wav"
end

function GameManager:playMusic()
	if self.musicPath then
		am:play(self.musicPath, true)
	end
end

function GameManager:stopMusic()
	if self.musicPath then
		am:stop(self.musicPath)
	end
end

function GameManager:setNextState(state)
	self.nextState = self.params.gamestates[state]
end

function GameManager:loadNextState()
	self.nextState = self.params.nextState
end

function GameManager:setLevelComplete(complete)
	self.completeScene = complete
end

function GameManager:setFadeOnLeave(fade, t, wait)
	self.fadeOnLeave = fade
	self.fadeOnLeaveTime = t or 0.2
	self.fadeOnLeaveWait = wait or 0
end

function GameManager:createText(sceneName, wait)
	tm.load(sceneName, self.params.lang, self)
	if wait then
		self:waitText(wait)
	end
end

function GameManager:waitText(wait)
	wait(function() return tm.isFinished() end)
end

function GameManager:setFillColor(color)
	self.fillColor = color
end

function GameManager:setContinueSkipping(skip)
	self.continueSkipping = skip
end

function GameManager:playSound(sound, count, delay, wait)
	if not count then
		am:play("assets/sfx/sounds/" .. sound .. ".wav")
	else
		for i = 1, count do
			am:play("assets/sfx/sounds/" .. sound .. ".wav")
			if i < count then
				wait(delay)
			end
		end
	end
end

function GameManager:setState(state)
	self.state = state
	if state == "level" and self.player and settings.GOD_MODE == 1 then
		self.player:setNewWeapon("minigun")
	end
end

function GameManager:setMouse(r, c)
	local tileWidth = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local tileHeight = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16

	local x = c * tileWidth * settings.ZOOM - self.params.camera.x * settings.ZOOM + love.graphics.getWidth() / 2
	local y = r * tileHeight * settings.ZOOM - self.params.camera.y * settings.ZOOM + love.graphics.getHeight() / 2

	love.mouse.setPosition(x, y)
end

function GameManager:setBlockSkipping(skip)
	self.blockSkipping = skip
end

function GameManager:setCameraFollowPlayer(follow)
	self.cameraFollowPlayer = follow
end

function GameManager:setMusicOnStart(music)
	self.offStartMusic = not music
end

function GameManager:setMusicContinue(music)
	self.musicStopOnLeave = not music
end

function GameManager:switchMusic(music)
	self:stopMusic()
	self:setMusic(music)
	self:playMusic()
end

function GameManager:setProgress(progress)
	self.progress = progress
end

function GameManager:getProgress()
	return self.progress or 1
end

function GameManager:goProgress()
	self.progress = (self.progress or 1) + 1
end

function GameManager:resetAllDoors()
    for i, door in ipairs(self.doors) do
        self.doors[i] = door:reset(self.params.world)
    end
end

function GameManager:openDoor(ind)
	self.doors[ind] = self.doors[ind]:open()
	local r, c = self.doors[ind].initRow, self.doors[ind].initCol
	
	if self.pathMap then
		if self.doors[ind].orientation == "vertical" then
			self.pathMap[r + 1][c + 1].right = true
			self.pathMap[r + 1][c + 2].left = true
		else
			self.pathMap[r + 1][c + 2].down = true
			self.pathMap[r + 2][c + 2].up = true
		end
	end
	
	for _, enemy in ipairs(self.enemies) do
		enemy.map = self.pathMap
	end
end

function GameManager:closeDoor(ind)
	self.doors[ind] = self.doors[ind]:close()
	local r, c = self.doors[ind].initRow, self.doors[ind].initCol
	
	if self.pathMap then
		if self.doors[ind].orientation == "vertical" then
			self.pathMap[r + 1][c + 1].right = false
			self.pathMap[r + 1][c + 2].left = false
		else
			self.pathMap[r + 1][c + 2].down = false
			self.pathMap[r + 2][c + 2].up = false
		end
	end
	
	for _, enemy in ipairs(self.enemies) do
		enemy.map = self.pathMap
	end
end

function GameManager:setInvisibleWalls(r, c, h, w)
    local tileW = self.tileset.tileWidth
    local tileH = self.tileset.tileHeight
    local world = self.params.world

    self.invisibleWalls = self.invisibleWalls or {}

    for i = 0, w - 1 do
        local x = (c + i) * tileW + tileW / 2
        local y = r * tileH + tileH / 2
        local collider = world:newRectangleCollider(x, y, tileW, tileH)
        collider:setType("static")
        collider:setCollisionClass("InvWall")
        table.insert(self.invisibleWalls, collider)

        y = (r + h - 1) * tileH + tileH / 2
        collider = world:newRectangleCollider(x, y, tileW, tileH)
        collider:setType("static")
        collider:setCollisionClass("InvWall")
        table.insert(self.invisibleWalls, collider)
    end

    for j = 1, h - 2 do
        local x = c * tileW + tileW / 2
        local y = (r + j) * tileH + tileH / 2
        local collider = world:newRectangleCollider(x, y, tileW, tileH)
        collider:setType("static")
        collider:setCollisionClass("InvWall")
        table.insert(self.invisibleWalls, collider)

        x = (c + w - 1) * tileW + tileW / 2
        collider = world:newRectangleCollider(x, y, tileW, tileH)
        collider:setType("static")
        collider:setCollisionClass("InvWall")
        table.insert(self.invisibleWalls, collider)
    end
end

function GameManager:setGlobalTimer(func)
    if not self.timer then
        self.timer = Timer.new()
    end
    self:cancelGlobalTimer()
    self.timer:script(func)
	self.globalTimer = true
end

function GameManager:cancelGlobalTimer()
    if self.timer then
        self.timer:clear()
    end
    self.globalTimer = false
end

function GameManager:clearText()
	tm.clear()
end

function GameManager:hasBullets(bulletType)
	return bm:hasBullets(bulletType)
end

function GameManager:skipSceneStart(wait)
	self.skippingScene = true
	
	self:fadeCamera("in", 0.2, wait, true)
	wait(0.1)
	
	am:stopAllSounds()
	self:clearText()
end

function GameManager:skipSceneEnd(wait)
	self:fadeCamera("out", 0)
	
	wait(0.1)
	self:fadeCamera("out", 0.2, wait, true)
	
	self.skippingScene = false
end

function GameManager:addButtons(buttons, x, y, paddingX, paddingY, spacingX, spacingY, background)
	paddingX = paddingX or 15
	paddingY = paddingY or 15
	
	spacingX = spacingX or 10
	spacingY = spacingY or 10
	
	background = background or false

    local font = love.graphics.getFont()
    local buttonW, buttonH = 0, font:getHeight()
	
    for i = 1, #buttons do
		for j = 1, #buttons[i] do
			local w = font:getWidth(buttons[i][j].label)
			if w > buttonW then 
				buttonW = w 
			end
		end
    end
	
    local bw = buttonW + paddingX * 2
    local bh = buttonH + paddingY * 2
	local totalW = #buttons[1] * bw + (#buttons[1] - 1) * spacingX
    local totalH = #buttons * bh + (#buttons - 1) * spacingY

    for i = 1, #buttons do
		for j = 1, #buttons[i] do
			buttons[i][j].x = x - totalW / 2 + (j - 1) * (bw + spacingX)
			buttons[i][j].y = y - totalH / 2 + (i - 1) * (bh + spacingY)
			buttons[i][j].w = bw
			buttons[i][j].h = bh
			buttons[i][j].px = paddingX
			buttons[i][j].py = paddingY
			buttons[i][j].bg = background
		end
	end
	
	if not self.buttonGroups then
		self.buttonGroups = {}
		self.selected = {1, 1}
		self.activeGroup = 1  
	end

    table.insert(self.buttonGroups, buttons)
end

function GameManager:setActiveGroup(idx)
    if not self.buttonGroups or idx < 1 or idx > #self.buttonGroups then return end
	
    self.activeGroup = idx
    self.selected = {1, 1}
end

function GameManager:setCaption(caption, x, y)
	self.caption = caption
	self.captionPos = {x = x, y = y}
end

function GameManager:drawButtons()
	if not self.buttonGroups then return end
	
    for k = 1, #self.buttonGroups do
		local buttons = self.buttonGroups[k]
		for i = 1, #buttons do
			for j = 1, #buttons[i] do
				local btn = buttons[i][j]
				local color = (i == self.selected[1] and j == self.selected[2] and k == self.activeGroup) and {1, 1, 0} or {1, 1, 1}
				
				if btn.bg then
					love.graphics.setColor(0.5, 0.5, 0.5, 1)
					love.graphics.rectangle( "fill", btn.x, btn.y, btn.w, btn.h)
				end

				love.graphics.setColor(color)
				love.graphics.printf(btn.label, btn.x, btn.y + btn.py, btn.w, "center")
			end
		end
    end

    love.graphics.setColor(1, 1, 1)
end

function GameManager:updateSelectedButton()
	if not self.buttonGroups or self.globalTimer then return end

	local mx, my = love.mouse.getPosition()
	
	for k = 1, #self.buttonGroups do
		local buttons = self.buttonGroups[k]
		for i = 1, #buttons do
			for j = 1, #buttons[i] do
				local button = buttons[i][j]
				if button.x and button.y and button.w and button.h then
					if mx >= button.x and mx <= button.x + button.w and
					   my >= button.y and my <= button.y + button.h then
						self.selected = {i, j}
						self.activeGroup = k
						return
					end
				end
			end
		end
	end
end

function GameManager:drawCaption()
	if self.caption then
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(self.params.fonts.pixel96)

		local font = love.graphics.getFont()
		local textWidth = font:getWidth(self.caption)
		local textHeight = font:getHeight()

		local x = self.captionPos.x - textWidth / 2
		local y = self.captionPos.y - textHeight / 2

		love.graphics.print(self.caption, x, y)

		love.graphics.setFont(prevFont)
	end
end

function GameManager:setIdentity(identity)
	self.identity = identity
end

function GameManager:reload()
	self:setProgress()
end

function GameManager:reloadAllStates()
	for _, state in pairs(self.params.gamestates) do
		state:reload()
		state:cancelGlobalTimer()
		state:setState(state.startState)
	end
end

function GameManager:setStartName(text, color)
	self.startName = true
	self.startNameText = tm.upper(text)
	self.startNameColor = color or {0, 0, 0}
	self.startAlpha = 0
end

function GameManager:drawStartName()
	if self.state == "level" and self.startAlpha then
		local prevFont = love.graphics.getFont()
		local screenW, screenH = love.graphics.getDimensions()
		local font1 = self.params.fonts.pixel72
		local font2 = self.params.fonts.pixel32

		local rectH = 250
		local paddingY = 25
		local blackPaddingY = 5
		
		love.graphics.setColor(0, 0, 0, self.startAlpha / 4 * 3)
		love.graphics.rectangle("fill", 0, 0, screenW, screenH)
		love.graphics.setColor(0, 0, 0, self.startAlpha)
		love.graphics.rectangle("fill", 0, screenH / 2 - rectH / 2 - blackPaddingY, screenW, blackPaddingY)
		love.graphics.rectangle("fill", 0, screenH / 2 + rectH / 2, screenW, blackPaddingY)
		love.graphics.setColor(self.startNameColor[1], self.startNameColor[2], self.startNameColor[3], self.startAlpha)
		love.graphics.rectangle("fill", 0, screenH / 2 - rectH / 2, screenW, rectH)

		love.graphics.setColor(1, 1, 1, self.startAlpha)
		love.graphics.setFont(font1)
		local nameX = (screenW - font1:getWidth(self.startNameText)) / 2
		local nameY = (screenH - font1:getHeight()) / 2 - paddingY
		hf.drawOutlineText(self.startNameText, nameX, nameY, 0)

		local text = self:getGlobal("any_key")
		local showDuration = 0.8
		local hideDuration = 0.4
		local cycleDuration = showDuration + hideDuration
		local phase = self.blinkTimer % cycleDuration

		if phase < showDuration or self.startAlpha ~= 1 then
			love.graphics.setFont(font2)
			local hintX = (screenW - font2:getWidth(text)) / 2
			local hintY = nameY + font1:getHeight() + paddingY
			hf.drawOutlineText(text, hintX, hintY, 0)
		end

		love.graphics.setColor(1, 1, 1)
		love.graphics.setFont(prevFont)
	end
end

function GameManager:updateStartAlpha(dt)
	if self.startAlpha and not self.skippingScene and not self.isStartFading then
		local speed = 5

		if self.startName then
			self.startAlpha = math.min(1, self.startAlpha + dt * speed)
		else
			self.startAlpha = math.max(0, self.startAlpha - dt * speed)
		end
	
		if self.startAlpha == 0 then
			self.startAlpha = nil
		end
	end
end

function GameManager:drawBuildVersion()
	if settings.DEBUG == 0 then
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(self.params.fonts.pixel12)
		love.graphics.setColor(0.5, 0.5, 0.5, 0.5)
		
		local buildText = "Build " .. settings.VERSION
		local textWidth = self.params.fonts.pixel12:getWidth(buildText)
		love.graphics.print(buildText, love.graphics.getWidth() - textWidth - 10, 10)
		
		love.graphics.setFont(prevFont)
		love.graphics.setColor(1, 1, 1)
	end
end

function GameManager:getGlobal(name)
	return tm:getGlobal(name)
end

return GameManager