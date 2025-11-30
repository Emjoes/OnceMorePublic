local GameManager = {}
GameManager.__index = GameManager

function GameManager:new(state)
    local self = setmetatable({}, GameManager)
	
	self.timer = Timer.new()
	self.globTimer = Timer.new()
	self.holeTimer = Timer.new()
	self.slowTimer = Timer.new()
	self.warningTimer = Timer.new()
	
	self:setState(state)
	self.startState = state
	
	self.hudArrowLeft = imgs["assets/gfx/imgs/hud/arrow_left.png"]
	self.hudArrowRight = imgs["assets/gfx/imgs/hud/arrow_right.png"]
	self.hudLock = imgs["assets/gfx/imgs/hud/lock.png"]
	self.playerIcon = imgs["assets/gfx/imgs/hud/player_icon.png"]
	self.objectset = SpriteSheet:new("assets/gfx/imgs/entities/objects.png", 64, 64)
	self.om = om:new()
	self.om:setObjectSet(self.objectset)
	
	self.hudArrowLeft:setFilter("nearest", "nearest")
	self.hudArrowRight:setFilter("nearest", "nearest")
	self.hudLock:setFilter("nearest", "nearest")
	self.playerIcon:setFilter("nearest", "nearest")
	
	self.leaving = false
	
	self.screenW = canvas:getWidth()
	self.screenH = canvas:getHeight()
	
	self:reset()
	
    return self
end

function GameManager:reset()
	self.hud = hud:new(self)

	self.dress = suit:new()
	self.dress.theme = theme

	self.exitArrow = SimpleAnimation:new("assets/gfx/imgs/hud/arrow_down.png", 0.075)
	
	self.downLayers = {}
	self.upLayers = {}
	self.enemies = {}
	self.doors = {}
	self.glasses = {}
	self.holes = {}
	self.holeWarnings = {}
	
	self.entities = {}
	self.linesActive = false
    self.linesAttaching = false
    self.linesDetaching = false
    self.linesTimer = 0
    self.linesHeight = 0
	
	self.fadeOnLeave = true
	self.fadeOnLeaveTime = 0.2
	self.fadeOnLeaveWait = 0.1

	self.blinkTimer = 0
	
	self.overlayColor = {0, 0, 0, 0}
	
	self.hideEnemies = false
	
	self.switchedComplete = false
	
	self.isDay = true
	
	self.suicideAlpha = nil
	self.suicideAlphaStep = nil
	self.suicideAlphaStepTimer = nil
	self.suicideBackAlpha = nil
	self.suicideBackAlphaStep = nil
	
	self.cantDropWeapon = nil
	
	self.hintTag = nil
	self.lowerText = nil
	
	self.boss = nil
	
	self.warningText = nil
	
	self.buttons = {}
	self.labels = {}
	self.boxes = {}
	
	self.blackFogs = {}
	
	self.zoom = settings.ZOOM
	self.buffer = 16
	
	self.timeDelay = 1
	
	self.skipAlpha = 0
	
	self:setHint()
	self:setHintProgress()
end

function GameManager:defaultEnter(old_state, params)
	if self.state ~= "ui" then
		scm:loadFixed()
	end
	
	self.slow = slow:new(self, { 
		minDelay = 0.25, 
		tweenTime = 0.2, 
		maxTime = 3.0 + 1.0 * (math.floor((sm:get("level") - 1) / 2) + (sm:get("level") > 1 and 1 or 0)),
		tickTime = 1.0,
		tickTimeBig = 3.0,
	})

	self.leaving = false
	
	self.old_state = old_state
	
	local function afterScript()
		self:script()
		
		self:buildPathComponents()
		
		if self.startState == "level" and not self.startName then
			self:setEquipToPlayer()
		end
		
		if not self.offStartMusic then
			self:playMusic()
		end
	end

	local ok, res = pcall(function() return old_state and old_state.identity end)
	if ok and res and res ~= self.identity then
		self.prevIdentity = old_state.identity
	end
	
	if self.musicStopOnLeave == nil then
		self:setMusicContinue(true)
	end

	self.params = params
	
	self:setDayTime(true, 1)
	
	if params.fade then
		self.isStartFading = true
		self.isStartWaiting = true

		return Timer.after(params.fadeWait, function()
			params.camera:fade(params.fadeTime, {0, 0, 0, 0})
			self.isStartWaiting = false
			
			Timer.after(params.fadeTime, function()
				self.isStartFading = false
			end)
			
			params.fade = nil
			params.fadeTime = nil
			params.fadeWait = nil
			
			afterScript()
		end)
	end

	afterScript()
end

function GameManager:defaultUpdate(dt)
	dt = settings.DEBUG == 1 and love.keyboard.isDown("v") and dt * 4 or dt

    local realDT = settings.DEBUG == 1 and love.keyboard.isDown("p") and 0 or dt
	local timeDelay = self.timeDelay or 1
	local slowDelay = self.slow and self.slow:getDelay() or 1
    local timeScale = timeDelay == 0 and 1 or slowDelay 

    self._fixed_dt = self._fixed_dt or (1 / 120)
    self._max_steps = self._max_steps or 5
    self._accumulator = self._accumulator or 0
	
	if am and am.update then
		am:update(realDT)
	end
	
	if self.slow then
		if self.player and self.player:isAlive()
				and timeDelay == 1 and self.state == "level" and not self.startAlpha
				and not self.leaving and not self.isStartFading and not self.cantSlowPlayer then
				
			if love.mouse.isDown(2) 
					and ((self.slow._regenActiveTimer or 0) <= 0 or self.slow.timeLeft > 0.25) then
				
				self.slow:applyChange(1)
			else
				self.slow:applyChange(-1)
			end
			self.slow:update(realDT)
		else
			self.slow:setDelayImmediate(1)
		end
	end

    if self.identity ~= "console" then
        self.params.cursor:update(realDT * timeScale)
    end
	
    if not self.isStartWaiting then
		self.timer:update(realDT * timeScale)
		self.globTimer:update(realDT * timeScale)
		
		if self.state ~= "ui" then
			self.holeTimer:update(timeDelay == 0 and realDT * self.slow.minDelay or realDT * timeScale)
			self.slowTimer:update(realDT)
			self.warningTimer:update(realDT)
			for k, v in pairs(timers) do
				timers[k]:update(timeDelay == 0 and realDT * self.slow.minDelay or realDT * timeScale)
			end
		end
	end

    if not self.isStartWaiting then
        if self.state ~= "ui" then
            if self.player and not self.player.weapon and self.player.isAiming then
                self.player.isAiming = false
            end
			
            if self.state == "level" and self.startAlpha then
                if self.startAlpha == 1 then
                    self.blinkTimer = self.blinkTimer + realDT * timeScale
                end
                self:updateStartAlpha(realDT * timeScale)
                self:loadStartChoose()
            end
        end
    end

    self._accumulator = self._accumulator + realDT

    local steps = 0
    while self._accumulator >= self._fixed_dt and steps < self._max_steps do
        local stepDt = self._fixed_dt

        if not self.isStartWaiting then
            if self.state ~= "ui" then
                if self.params and self.params.world and self.params.world.update then
                    self.params.world:update(stepDt * timeScale)
                end
				
                if cm and cm.update then
                    cm:update(stepDt * timeScale)
                end

                if wm and wm.update then
                    wm:update(stepDt * timeScale, self.params.world, self.params.camera)
                end

                if bm and bm.update then
                    bm:update(self.params.camera, stepDt * timeScale)
                end

                if pm and pm.update then
                    pm:update(stepDt * math.min(timeScale * 2, 1))
                end
				
                if slm and slm.update then
                    slm.update(stepDt * timeScale, self)
                end
				
				if not self.leaving then
					if scm and scm.update then
						scm:update(stepDt * timeScale)
					end
					
					if self.enemies then
						for i = #self.enemies, 1, -1 do
							local enemy = self.enemies[i]
							if enemy:isKilled() then
								hf.removeByIndex(self.enemies, i)
							else
								enemy:update(self.player, self.params, self.state, self.startName, timeDelay == 0 and 0 or stepDt * timeScale)
							end
						end
					end

					if self.player then
						self.player:update(self.params.camera, self.params.world, self.state, self.startName, stepDt, timeScale)
					end

					if self.doors then
						for _, door in ipairs(self.doors) do
							door:update(stepDt, timeDelay)
						end
					end

					if self.state == "level" then
						if not self.startName then
							if love.mouse.isDown(1) then
								if self.player:isAlive() and self.player.weapon and self.player.weapon.isAutomatic and not self.cantShootPlayer then
									self.player:tryShoot(self.params.camera, self.params.world)
								end
							end
						end

						if not self:hasEnemies() and not self.isStartFading and not self.startName then
							self.exitArrow:update(stepDt * timeScale)
							if self.player and self.player.collider and self.player.collider:enter("Exit") and not self.leaving then
								local vx, vy = self.player.collider:getLinearVelocity()
								if vx ~= 0 or vy ~= 0 then
									self.params.lastWeapon = self.player.weapon
									self.params.lastPerk = self.selectedStartPerk
									if type(self.onSwitching) == "function" then
										self:onSwitching(self.player.collider:getEnterCollisionData("Exit"))
									end
									self._requestSwitch = true
								end
							end

							if self.completeScene and not self.switchedComplete then
								self.switchedComplete = true
								self:playSound("other/complete")
								self:switchMusic("levels/complete")
							end
						end

						if self.player then
							local mx, my = self.params.camera:toWorldCoords(love.mouse.getPosition())
							if self.player.isAiming then
								local sx = self.player.x + (mx - self.player.x) * settings.PLAYER_AIM_SCALE
								local sy = self.player.y + (my - self.player.y) * settings.PLAYER_AIM_SCALE
								self.params.camera:follow(sx, sy)
							else
								self.params.camera:follow(self.player.x + (self.cameraMoveX or 0), self.player.y + (self.cameraMoveY or 0))
							end
						end
					elseif self.state == "scene" then
						local screenW, screenH = canvas:getDimensions()
						if self.cameraFollowPlayer then
							local ox, oy = self:toCoords((self.cameraFollowRow or 0) + 0.5, (self.cameraFollowCol or 0) + 0.5)
							self:setCameraPosition(self.player.x + ox, self.player.y + oy, true)
						else
							self:setCameraPosition(screenW / (2 * settings.ZOOM), screenH / (2 * settings.ZOOM))
						end
					end
				end
            end
			
			if self.state ~= "ui" or self.identity == "level_completed" then
				self:updateLines(stepDt * timeScale)
			end
        end

		if self.params and self.params.camera and self.params.camera.update then
			self.params.camera:update(stepDt)
		end

        self._accumulator = self._accumulator - stepDt
        steps = steps + 1
    end
	
	if tm and tm.update and self.state ~= "ui" then
		tm.update(realDT)
	end

    if steps >= self._max_steps then
        self._accumulator = 0
    end

    if self._requestSwitch then
        self._requestSwitch = nil
        return self:switchToNextState()
    end

	self:loadUi()

    if self.spriteset and self.spriteset.update then
        self.spriteset:update(realDT)
    end

    self:updateSuicideScreen(realDT * timeScale)
end

function GameManager:defaultDraw()
    self.camX = self.params.camera.x - self.screenW / self.zoom / 2
	self.camY = self.params.camera.y - self.screenH / self.zoom / 2
	
	if not self.bossKillScreen then
		if not self.isStartWaiting then
			hf.timeDelayEffect(function()
				love.graphics.setColor(self.fillColor or self.fill or settings.FILL_COLOR_DAY)
				love.graphics.rectangle("fill", 0, 0, canvas:getWidth(), canvas:getHeight())
				love.graphics.setColor(1, 1, 1)
			end, self:getTimeRate())
			
			if self.state ~= "ui" then
				self.params.camera:attach(2)
				
				hf.timeDelayEffect(function()
					self:drawDown(self.params.camera)
				end, self:getTimeRate())
					
				if self.crane then
					self.crane:drawDown()
				end
					
				hf.timeDelayEffect(function()
					self:drawObjects(self.params.camera, "lower", false)
				end, self:getTimeRate())
				
				self:drawObjects(self.params.camera, "lower", true)
				
				if self:getTimeRate() ~= 0 then
					hf.drawTimeGrid(self.params.camera, 0.05 * self:getTimeRate())
				end
					
				hf.timeDelayEffect(function()
					cm:draw(self.params.camera, true)
				end, self:getTimeRate())
				
				cm:draw(self.params.camera, false)
					
				self.params.camera:detach(2)
				
				hf.timeDelayEffect(function()
					self:drawDroppedWeapons(self.params.camera, false, false)
				end, self:getTimeRate("dropped_weapons"))
				
				self:drawDroppedWeapons(self.params.camera, false, true)
						
				hf.timeDelayEffect(function()
					self:drawDroppedWeapons(self.params.camera, true, false)
				end, self:getTimeRate("thrown_weapons"))
				
				self:drawDroppedWeapons(self.params.camera, true, true)
				
				self.params.camera:attach(2)
						
				hf.timeDelayEffect(function()
					self:drawEntities(self.params.camera)
				end, self:getTimeRate())
				
				if self.player and not self.player.upDraw then
					self.player:drawLegs(self.params.camera)
				end
					
				hf.timeDelayEffect(function()
					self:drawEnemiesLegs(self.params.camera, false)
				end, self:getTimeRate("enemies"))
					
				self:drawEnemiesLegs(self.params.camera, true)
					
				hf.timeDelayEffect(function()
					self:drawGlasses(self.params.camera, true)
					
					self:drawObjects(self.params.camera, "middle", false)
				end, self:getTimeRate())
					
				self:drawObjects(self.params.camera, "middle", true)
					
				bm:draw(self.params.camera)
					
				hf.timeDelayEffect(function()
					self:drawEnemiesBodies(self.params.camera, false)
				end, self:getTimeRate("enemies"))
						
				self:drawEnemiesBodies(self.params.camera, true)
					
				if self.player and self.state == "level" then
					self.player:drawSniperLine(self.params.camera)
				end
				
				if self.player and not self.player.upDraw then
					self.player:drawBody(self.params.camera)
				end
					
				hf.timeDelayEffect(function()
					self:drawBlackFogsLower(self.params.camera)
					
					self:drawDoors(self.params.camera)
					
					self:drawGlasses(self.params.camera, false)
				end, self:getTimeRate())
				
				if self.state == "level" then
					slm.draw(self.params.camera)
				end
					
				hf.timeDelayEffect(function()
					self:drawObjects(self.params.camera, "upper", false)
				end, self:getTimeRate())
					
				self:drawObjects(self.params.camera, "upper", true)	
				
				hf.timeDelayEffect(function()
					self:drawUp(self.params.camera)
					
					self:drawBlackFogsUpper(self.params.camera)
				end, self:getTimeRate())
					
				if self.crane then
					self.crane:draw()
				end
				
				if self.player and self.player.upDraw then
					self.player:drawLegs(self.params.camera)
					self.player:drawBody(self.params.camera)
				end
				
				self:drawHoleWarnings()

				hf.timeDelayEffect(function()
					self:drawExit(self.params.camera)
				end, self:getTimeRate())
				
				self.params.camera:detach(2)
				
				if self.bigText then
					self:drawBigText()
				end
				
				if type(self.drawDemo) == "function" then
					self:drawDemo()
				end
					
				if self.player and self.player:isKilled() then
					self.lowerText = tm.upper(string.format(tostring(self:getGlobal("restart")), options.controls.restart))
				end
				
				if self.player and self.player:isAlive() and not self:hasEnemies() and not self.isStartFading and not self.startName then
					if self.completeScene or self.wasLevelComplete then
						self.lowerText = tm.upper(tostring(self:getGlobal("level_completed")))
					else
						self.lowerText = tm.upper(tostring(self:getGlobal("stage_completed")))
					end
				end
		
				self:drawSuicideScreen()
			end

			self:drawOverlayColor()
			if self.state ~= "ui" or self.identity == "level_completed" then
				self:drawLines()
			end
			
			if self.state ~= "ui" then
				if not self.suicideScreen then
					tm.draw(self.params.fonts.pixel16)
				end
				
				if self.state == "level" and not self.startName then
					self:drawHud()
				end
				
				self:drawStart()
			else
				if self.identity == "main_menu" then
					self:drawBuildVersion()
				end
			end
		end
		
		self:drawUi()
		
		self:drawEnemiesBehavior(self.params.camera)

		if not self.isStartWaiting then
			self:debugdraw()

			if self.state ~= "scene" or tm.hasCursor() then
				self.params.cursor:draw()
			end
		end
		
		self:drawBigOverlayColor()
			
		self.params.camera:draw()
	else
		if self.boss and self.boss:isAlive() and self.player and self.player:isAlive() then
			local mainCanvas = canvas
			local canvasW = mainCanvas:getWidth()
			local canvasH = mainCanvas:getHeight()
			local outlineColor = {1, 1, 1, 1}

			local tempCanvas = love.graphics.newCanvas(canvasW, canvasH)

			local prevCanvas = love.graphics.getCanvas()
			local prevShader = love.graphics.getShader()
			local prevBlendMode, prevAlphaMode = love.graphics.getBlendMode()

			love.graphics.setCanvas(tempCanvas)
			love.graphics.clear(0, 0, 0, 1)
			love.graphics.setBlendMode("alpha")

			love.graphics.setShader(hf.bossShader)
			hf.bossShader:send("outlineColor", outlineColor)

			love.graphics.setColor(1, 1, 1)
			self.boss:drawBody(self.params.camera)
			self.player:drawBody(self.params.camera)

			love.graphics.setShader(prevShader)
			love.graphics.setCanvas({prevCanvas, stencil = true})
			love.graphics.setBlendMode(prevBlendMode, prevAlphaMode)

			love.graphics.setColor(1, 1, 1)
			love.graphics.draw(tempCanvas, 0, 0)

			tempCanvas:release()
		end
	end
end

function GameManager:defaultMousepressed(x, y, button)
	if not self.isStartWaiting then
		if self.state == "level" and not self.startName then
			self.player:mousepressed(x, y, button, self)
		end
	end
end

function GameManager:defaultMousereleased(x, y, button)		
	local screenH, rectH = canvas:getHeight(), 250
	local boundsUp, boundsDown = screenH / 2 - rectH / 2, screenH / 2 + rectH / 2
    
	if boundsUp <= y and y <= boundsDown 
			and self.state == "level" 
			and self.startAlpha == 1 
			and not self.isStartFading 
			and button == 1 then
			
		if (self.selectedStartWeapon
				and sm:get("level") > settings.LEVEL_WEAPONS[self.selectedStartWeapon][2] 
				or self.identity == "level_01_01")
				and (self.selectedStartPerk
				and sm:get("level") > settings.LEVEL_PERKS[self.selectedStartPerk][2] 
				or self.identity == "level_01_01"
				or self.identity == "level_02_01") then
				
			self.startName = false
			
			if self.player then
				if settings.GOD_MODE >= 2 then
					self.player:setNewWeapon("minigun")
				elseif self.identity ~= "level_01_01" then
					self.player:setNewWeapon(settings.LEVEL_WEAPONS[self.selectedStartWeapon or 1][1])
				end
				
				if self.player.weapon and options.game.aimOnSwitch == 1 and self.player.weapon.maxAmmo ~= -1 then
					self.player.isAiming = true
				end
			end
			
			self:playSound("other/level_start")
			
			self.params.lastPerk = self.selectedStartPerk
		else
			self:playSound("other/level_cant_start")
		end
	elseif self.state == "scene" then
		tm.mousereleased(x, y, button)
    end
end

function GameManager:defaultKeypressed(key, scancode)
	if self.state == "level" and not self.startName and not self.leaving
			and self.player and self.player:isAlive() and not self.player.isFalling then
			
		if key == options.controls.perk then
			if self:isActiveSelectedPerk("dash") and self.player:tryDash() then
				self:playSound("perks/dash")
				pm:usePerk(settings.PLAYER_DASH_COOLDOWN)
			elseif self.selectedStartPerk and settings.LEVEL_PERKS[self.selectedStartPerk][1] == "dash" then
				self:setWarningText("no_perk")
			end
		end
		
		self.player:keypressed(key, scancode)
	end

	if not self.isStartFading then
		if not self.leaving then
			if (key == "escape" or key == options.controls.slow) and self.state == "level" and not self.startAlpha then
				if key == "escape" then
					return Gamestate.push(self.params.gamestates.pause_menu, self.params)
				elseif key == options.controls.slow
						and self.player and self.player:isAlive()
						and self.timeDelay == 1 and not self.cantSlowPlayer
						and self.slow and self.slow.timeLeft <= 0 then
					
					self:setWarningText("no_slow")
				end
			elseif scancode == "`" then
				return Gamestate.push(self.params.gamestates.console, self.params)
			elseif key == "z" and settings.DEBUG ~= 0 and self.state == "level" and not self.startAlpha then
				local countFrozen = 0
				for _, enemy in ipairs(self.enemies) do
					if enemy.frozen then
						countFrozen = countFrozen + 1
					end
				end
				
				if countFrozen == #self.enemies then
					for _, enemy in ipairs(self.enemies) do
						enemy:kill(0)
					end
				else
					for _, enemy in ipairs(self.enemies) do
						if not enemy.frozen then
							enemy:kill(0)
						end
					end
				end
			elseif key == "x" and settings.DEBUG ~= 0 and self.state == "level" and not self.startAlpha 
					and self.player and self.player:isAlive() then
				
				if self.player.weapon then
					self.player.weapon.ammo = self.player.weapon.maxAmmo
				end
				self.slow:addTime(self.slow.maxTime)
				pm.cooldown = 0
			end
		end
		
		if self.state == "level" and not self.startName then
			if key == options.controls.restart then
				if self.player:isKilled() then
					self:switchToRestart()
				elseif settings.DEBUG == 1 and self.player:isAlive() then
					self:shakeCamera()
					
					am:play("assets/sfx/sounds/weapons/unarmed.ogg")
					
					self.player:kill()
				end
			end
		elseif self.state == "scene" then
			if key == options.controls.skip and not self.blockSkipping or self.identity == "scene_end" then
				if self.nextState and not self.leaving then
					return self:switchToNextState(true)
				end
				if not self.leaving then
					return self:switchToPrevState()
				end
			end
		elseif self.state == "ui" then
			if not self.globalTimer then
				self.dress:keypressed(key, scancode)
			end
		end
	end
end

function GameManager:defaultKeyreleased(key)
	if key ~= options.controls.skip and self.state == "scene" 
			and self.linesActive and not self.bossKillScreen then
			
		self:updateSkipAlpha()
	elseif key == options.controls.aim and not self.cantAimPlayer then
		if self.state == "level" and not self.startName
				and self.player and self.player:isAlive()
				and self.player.weapon and self.player.weapon.maxAmmo ~= -1 then
			
			self.player.isAiming = not self.player.isAiming
		end
	end
end

function GameManager:defaultLeave()
	self:cancelGlobalTimer()
	
	self.timer:clear()
	self.holeTimer:clear()
	self.slowTimer:clear()
	self.warningTimer:clear()
	
	for k, v in pairs(timers) do
		timers[k]:clear()
		timers[k] = nil
	end
	
	self:clearExits()

	for _, layer in ipairs(self.downLayers) do
		layer:destroy()
	end
	for _, layer in ipairs(self.upLayers) do
		layer:destroy()
	end
	
	for _, enemy in ipairs(self.enemies) do
		enemy:destroy()
	end
	
	for _, door in ipairs(self.doors) do
		if door.joint then
			self.params.world:removeJoint(door.joint)
		end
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
	
	for _, hole in ipairs(self.holes) do
		if hole.collider and not hole.collider:isDestroyed() then
			hole.collider:destroy()
		end
	end
	
	self.om:destroy()
	
	if self.invisibleWalls then
		for _, collider in ipairs(self.invisibleWalls) do
			if not collider:isDestroyed() then
				collider:destroy()
			end
		end
	end
	
	if self.state ~= "ui" then
		bm:destroy()
		cm:destroy()
		slm.destroy()
		tm.clear()
		wm.droppedWeapons = {}
	end
	
	if self.exitCollider then
		self.exitCollider:destroy()
	end
	
	if self.player and self.player:isAlive() then
		self.player.collider:destroy()
	end
	
	if self.musicPath and self.musicStopOnLeave then
		self:stopMusic()
	end
	
	self:clearHoleWarnings()
	
	Timer.clear()
	
	self:reset()
end

function GameManager:drawOverlayColor()
	if self.overlayColor then
		love.graphics.setColor(self.overlayColor)
		love.graphics.rectangle("fill", 0, 0, canvas:getWidth(), canvas:getHeight())
		love.graphics.setColor(1, 1, 1)
	end
end

function GameManager:drawBigOverlayColor()
	if self.bigOverlayColor then
		love.graphics.setColor(self.bigOverlayColor)
		love.graphics.rectangle("fill", 0, 0, canvas:getWidth(), canvas:getHeight())
		love.graphics.setColor(1, 1, 1)
	end
end

function GameManager:switchToRestart()
	am:stop("assets/sfx/musics/levels/complete.ogg")

	local stop = self.musicStopOnLeave
	self.musicStopOnLeave = false
	
	self.params.lastDayTime = self.isDay
	
	self:leave()
	
	self.musicStopOnLeave = stop
	
	return Gamestate.push(self.params.gamestates.scene_restart, self.params)
end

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
            elseif side == "up"
            and box.y == 0 and box.w == tileSize then
                return true
            elseif side == "down"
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

                up = not isBlocked(hitboxes, "up")
                down = not isBlocked(hitboxes, "down")
                left = not isBlocked(hitboxes, "left")
                right = not isBlocked(hitboxes, "right")
            end

            self.pathMap[row][col] = {
                up = up,
                down = down,
                left = left,
                right = right,
                upleft = function() return false end,
                upright = function() return false end,
                downleft = function() return false end,
                downright = function() return false end,
                component = nil,
            }
        end
    end

    local function cellAt(r, c)
        return (r >= 1 and r <= rows and c >= 1 and c <= cols) and self.pathMap[r][c] or nil
    end

    for row = 1, rows do
        for col = 1, cols do
            local rr, cc = row, col

            self.pathMap[rr][cc].upleft = function()
                local cell = cellAt(rr, cc)
                if not cell then return false end
                if rr <= 1 or cc <= 1 then return false end
                local target = cellAt(rr - 1, cc - 1)
                return cell.up and cell.left and target and target.down and target.right
            end

            self.pathMap[rr][cc].upright = function()
                local cell = cellAt(rr, cc)
                if not cell then return false end
                if rr <= 1 or cc >= cols then return false end
                local target = cellAt(rr - 1, cc + 1)
                return cell.up and cell.right and target and target.down and target.left
            end

            self.pathMap[rr][cc].downleft = function()
                local cell = cellAt(rr, cc)
                if not cell then return false end
                if rr >= rows or cc <= 1 then return false end
                local target = cellAt(rr + 1, cc - 1)
                return cell.down and cell.left and target and target.up and target.right
            end

            self.pathMap[rr][cc].downright = function()
                local cell = cellAt(rr, cc)
                if not cell then return false end
                if rr >= rows or cc >= cols then return false end
                local target = cellAt(rr + 1, cc + 1)
                return cell.down and cell.right and target and target.up and target.left
            end
        end
    end
	
	self.om:setPathMap(self.pathMap)
end

function GameManager:buildPathComponents()
	if not self.pathMap then return end

    local rows = #self.pathMap
    local cols = #self.pathMap[1]
	
	local function cellAt(r, c)
        return (r >= 1 and r <= rows and c >= 1 and c <= cols) and self.pathMap[r][c] or nil
    end
	
    local compIdGrid = {}
    for y = 1, rows do compIdGrid[y] = {} end
    local components = {}
    local nextCompId = 1

    local function tryAddNeighbor(queue, cr, cc, nr, nc)
        if nr < 1 or nr > rows or nc < 1 or nc > cols then return end
        if compIdGrid[nr][nc] then return end
        local cur = cellAt(cr, cc)
        local nb = cellAt(nr, nc)
        if not cur or not nb then return end

        local can = false
        if nr == cr and nc == cc + 1 then
            if cur.right and nb.left then can = true end
        elseif nr == cr and nc == cc - 1 then
            if cur.left and nb.right then can = true end
        elseif nr == cr - 1 and nc == cc then
            if cur.up and nb.down then can = true end
        elseif nr == cr + 1 and nc == cc then
            if cur.down and nb.up then can = true end
        end

        if can then
            compIdGrid[nr][nc] = compIdGrid[cr][cc]
            table.insert(components[ compIdGrid[cr][cc] ].tiles, {r = nr, c = nc})
            table.insert(queue, {r = nr, c = nc})
        end
    end

    for r = 1, rows do
        for c = 1, cols do
            if not compIdGrid[r][c] then
                local id = nextCompId
                nextCompId = nextCompId + 1
                components[id] = { tiles = {} }

                local queue = { {r=r, c=c} }
                compIdGrid[r][c] = id
                table.insert(components[id].tiles, {r = r, c = c})

                while #queue > 0 do
                    local cur = table.remove(queue, 1)
                    local cr, cc = cur.r, cur.c

                    tryAddNeighbor(queue, cr, cc, cr, cc + 1)
                    tryAddNeighbor(queue, cr, cc, cr, cc - 1)
                    tryAddNeighbor(queue, cr, cc, cr - 1, cc)
                    tryAddNeighbor(queue, cr, cc, cr + 1, cc)
                end
            end
        end
    end

    for id, comp in pairs(components) do
        for _, t in ipairs(comp.tiles) do
            local r, c = t.r, t.c
            self.pathMap[r][c].component = id
        end
    end

    local potentialAdj = {}
    for id = 1, nextCompId - 1 do potentialAdj[id] = {} end

    for r = 1, rows do
        for c = 1, cols do
            local compA = self.pathMap[r][c].component
            local neighs = {
                {r, c+1}, {r+1, c},
            }
            for _, nbpos in ipairs(neighs) do
                local nr, nc = nbpos[1], nbpos[2]
                if nr >= 1 and nr <= rows and nc >= 1 and nc <= cols then
                    local compB = self.pathMap[nr][nc].component
                    if compB and compA and compA ~= compB then
                        potentialAdj[compA][compB] = true
                        potentialAdj[compB][compA] = true
                    end
                end
            end
        end
    end

    self.components = components
    self.compIdGrid = compIdGrid
    self.componentCount = nextCompId - 1
    self.componentPotentialAdj = potentialAdj
    self.componentGraph = {}
	
    for id = 1, self.componentCount do 
		self.componentGraph[id] = {} 
	end
end

function GameManager:setConnectionBetweenTiles(r1, c1, r2, c2, open)
    if not self.pathMap then return false end

    local rows, cols = #self.pathMap, #self.pathMap[1]
    if r1 < 1 or r1 > rows or r2 < 1 or r2 > rows or c1 < 1 or c1 > cols or c2 < 1 or c2 > cols then
        return false
    end

    local cellA = self.pathMap[r1][c1]
    local cellB = self.pathMap[r2][c2]
    if not cellA or not cellB then
        return false
    end

    local dr = r2 - r1
    local dc = c2 - c1
    if math.abs(dr) + math.abs(dc) ~= 1 then
        return false
    end

    if dr == 0 and dc == 1 then
        cellA.right = open
        cellB.left = open
    elseif dr == 0 and dc == -1 then
        cellA.left = open
        cellB.right = open
    elseif dr == 1 and dc == 0 then
        cellA.down = open
        cellB.up = open
    elseif dr == -1 and dc == 0 then
        cellA.up = open
        cellB.down = open
    end

    local compA = cellA.component
    local compB = cellB.component
    if compA and compB and compA ~= compB then
        if open then
			self:connectComponents(compA, compB)
        else
			self:disconnectComponents(compA, compB)
        end
    end

    return true
end

function GameManager:connectComponents(a, b)
    if not a or not b or a == b then return end
    self.componentGraph[a][b] = true
    self.componentGraph[b][a] = true
end

function GameManager:disconnectComponents(a, b)
    if not a or not b or a == b then return end
	
    self.componentGraph[a][b] = nil
    self.componentGraph[b][a] = nil
end

function GameManager:componentsConnected(a, b)
    if not a or not b then return false end
	
    if a == b then return true end
	
    local visited = {}
    local q = {a}
    visited[a] = true
    while #q > 0 do
        local cur = table.remove(q, 1)
        for neigh, _ in pairs(self.componentGraph[cur] or {}) do
            if not visited[neigh] then
                if neigh == b then 
					return true 
				end
				
                visited[neigh] = true
                table.insert(q, neigh)
            end
        end
    end
	
    return false
end

function GameManager:tk(coord)
    return string.format("%d_%d", coord[1], coord[2])
end

function GameManager:drawBigText()
	local prevFont = love.graphics.getFont()
	local font = self.params.fonts.pixel128

	local screenWidth = canvas:getWidth()
	local screenHeight = canvas:getHeight()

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

function GameManager:setSpriteOffset(r, c)
	self.spriteOffsetRow = r
	self.spriteOffsetCol = c
end

function GameManager:setBigText(text)
	self.bigText = tm.upper(tostring(text))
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
				hf.removeByIndex(self.entities, i)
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
			entity.r + (self.spriteOffsetRow or 0),
			entity.c + (self.spriteOffsetCol or 0),
			entity.mx,
			entity.my,
			entity.rotation,
			entity.offsetX,
			entity.offsetY
		)
	end
	
	camera:detach()
end

function GameManager:setDayTime(day, alpha)
	if day then
		self.isDay = true
		self.fill = {settings.FILL_COLOR_DAY[1], settings.FILL_COLOR_DAY[2], settings.FILL_COLOR_DAY[3], alpha or 1}
	else
		self.isDay = false
		self.fill = {settings.FILL_COLOR_NIGHT[1], settings.FILL_COLOR_NIGHT[2], settings.FILL_COLOR_NIGHT[3], alpha or 1}
	end
end

function GameManager:addToLayer(layer, map, class, stairs)
	if class == "Wall" then
		self:buildPathMap(map)
	end
	
	local lr = TileLayer:new(self.params.world, self.tileset, map, class, stairs)
	lr.gm = self
	table.insert(layer, lr)
	return lr
end

function GameManager:createPlayer(r, c)
	local width = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local height = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16
	
	self.player = Player:new(self.params.world, (c - 0.5) * width, (r - 0.5) * height)
	self.player.gm = self
	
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
		self.params.camera:setTo(self.cameraLockX, self.cameraLockY)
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
	
	duration = duration or 0.2
	
    if realCamera then
        self.params.camera:fade(duration, toCol)
	else
		if self.cameraTimer then
			Timer.cancel(self.cameraTimer)
		end
	
		local fromCol = { unpack(self.overlayColor) }
		local t = 0
		
		if duration == 0 then
			for i = 1, 4 do
				self.overlayColor[i] = toCol[i]
			end
		else
			self.cameraTimer = Timer.during(duration, function(dt)
				t = t + dt
				local s = math.min(t / duration, 1)
				for i = 1, 4 do
					self.overlayColor[i] = fromCol[i] + (toCol[i] - fromCol[i]) * s
				end
			end)
		end
    end

    if wait then
        wait(duration)
    end
end

function GameManager:setWeaponToPlayer()
	if self.player and self.player:isAlive() then
		if settings.GOD_MODE >= 2 then
			self.player:setNewWeapon("minigun")
			return
		end
		
		if self.identity ~= "level_01_01" then
			if self.wasStartName 
					and self.selectedStartWeapon 
					and sm:get("level") > settings.LEVEL_WEAPONS[self.selectedStartWeapon][2] then
					
				self.player:setNewWeapon(settings.LEVEL_WEAPONS[self.selectedStartWeapon][1])
			elseif self.params.lastWeapon then
				self:setLastWeaponToPlayer()
			elseif not self.prevIdentity and self.identity ~= "level_01_02" then
				self.player:setNewWeapon(settings.LEVEL_WEAPONS[math.min(sm:get("level"), settings.LEVEL_COUNT - 1)][1])
			else
				self.player:setNewWeapon("pistol")
				self.player.weapon.ammo = 1
			end
		end
		
		self:setMouseToPlayer()
		
		if self.player.weapon and options.game.aimOnSwitch == 1 and self.player.weapon.maxAmmo ~= -1 then
			self.player.isAiming = true
		end
	end
end

function GameManager:setLastWeaponToPlayer()
	if self.player and self.params.lastWeapon then
		if self.params.lastWeapon.ammo == 0 then
			self.params.lastWeapon.ammo = 1
		end
		
		local weapon = wm:createWeapon(self.params.lastWeapon.name, self.player)
		weapon.ammo = self.params.lastWeapon.ammo
		self.player:setWeapon(weapon)
	end
end

function GameManager:setPerkToPlayer()
	if self.player and self.identity ~= "level_01_01" and self.identity ~= "level_01_02" and self.params.lastPerk then
		self.selectedStartPerk = self.params.lastPerk
	elseif self.identity ~= "level_01_01" and self.identity ~= "level_01_02" and
			self.identity ~= "level_02_01" and self.identity ~= "level_02_02" and self.identity ~= "level_02_03" then
		self.selectedStartPerk = math.min(sm:get("level"), settings.LEVEL_COUNT - 2)
	end
	pm.cooldown = 0
end

function GameManager:setEquipToPlayer()
	self:setWeaponToPlayer()
	self:setPerkToPlayer()
end

function GameManager:createEnemy(image, r, c, behavior)
	local enemy = Enemy:new(self.params.world, image, r, c, behavior)
	enemy.gm = self
	enemy:loadStatic()
	table.insert(self.enemies, enemy)
	return enemy
end

function GameManager:createNpc(image, r, c, behavior)
	local enemy = Enemy:new(self.params.world, image, r, c, behavior, true)
	enemy.gm = self
	table.insert(self.enemies, enemy)
	return enemy
end

function GameManager:setExitArrow(r, c)
    self.exitPositions = self.exitPositions or {}

    table.insert(self.exitPositions, {r, c})
end

function GameManager:setExitCollider(r, c, w, h)
    local tileW = self.tileset.tileWidth
    local tileH = self.tileset.tileHeight
    local world = self.params.world

    self.exitColliders = self.exitColliders or {}

    local x = c * tileW + w * tileW / 2
    local y = r * tileH + h * tileH / 2

    local collider = world:newRectangleCollider(x, y, w * tileW, h * tileH)
    collider:setType("static")
    collider:setFriction(0)
    collider:setCollisionClass("Exit")
	collider.r = r
	collider.c = c

    table.insert(self.exitColliders, collider)
end

function GameManager:clearExits()
    if self.exitColliders then
        for i = #self.exitColliders, 1, -1 do
            local c = self.exitColliders[i]
            if c then
                if c.destroy then
                    pcall(function() c:destroy() end)
                elseif c.remove then
                    pcall(function() c:remove() end)
                end
            end
            self.exitColliders[i] = nil
        end
    end

    self.exitColliders = {}

    if self.exitPositions then
        for i = #self.exitPositions, 1, -1 do self.exitPositions[i] = nil end
    end
	
    self.exitPositions = {}
end

function GameManager:createDoor(pos, r, c, direction)
	local function setConnection(r1, c1, r2, c2)
		if self.pathMap[r1] and self.pathMap[r1][c1] == nil then
			self.pathMap[r1][c1].byDoor = false
		end
		
		self:setConnectionBetweenTiles(r1, c1, r2, c2, self.pathMap[r1][c1].byDoor)
		
		self.pathMap[r1][c1].byDoor = not self.pathMap[r1][c1].byDoor
	end

	local quad = self.tileset.tiles[pos[1]][pos[2]]
    local imageData = self.tileset.imageData
    local tileWidth = self.tileset.tileWidth
    local tileHeight = self.tileset.tileHeight

    local door = Door:new(self.params.world, self.tileset, quad, r - 1, c - 1, direction)
	door.gm = self
    table.insert(self.doors, door)
	
	if self.pathMap then
		if door.orientation == "vertical" then
			if c ~= #self.pathMap[1] - 1 then
				setConnection(r, c + 1, r + 1, c + 1)
				setConnection(r - 1, c + 1, r, c + 1)
			end
			if c ~= 1 then
				setConnection(r, c, r + 1, c)
				setConnection(r - 1, c, r, c)
			end
		else
			if r ~= #self.pathMap - 1 then
				setConnection(r + 1, c + 2, r + 1, c + 1)
				setConnection(r + 1, c + 1, r + 1, c)
			end
			if r ~= 1 then
				setConnection(r, c + 2, r, c + 1)
				setConnection(r, c + 1, r, c)
			end
		end
	end
	
	return door
end

function GameManager:createAutodoor(pos, r, c, direction)
	local quad = self.tileset.tiles[pos[1]][pos[2]]
    local imageData = self.tileset.imageData
    local tileWidth = self.tileset.tileWidth
    local tileHeight = self.tileset.tileHeight

    local door = Autodoor:new(self.params.world, self.tileset, quad, r - 1, c - 1, direction)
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
	glass.broken = self.params.rememberedGlasses and self.params.rememberedGlasses[(r - 1) .. "_" .. (c - 1)] or false
	table.insert(self.glasses, glass)
	
	if glass.orientation == "vertical" then
		self:setConnectionBetweenTiles(r, c, r, c + 1, false)
	else
		self:setConnectionBetweenTiles(r, c + 1, r + 1, c + 1, false)
	end
	
	return glass
end

function GameManager:drawDown(camera)
	camera:attach()
	
    for _, layer in ipairs(self.downLayers) do
        layer:draw(self.params.camera, self.tileOffsetRow or 0, self.tileOffsetCol or 0,
				self.camX, self.camY, self.screenW, self.screenH, self.zoom, self.buffer)
    end
	
	camera:detach()
end

function GameManager:drawUp(camera)
	camera:attach()
	
    for _, layer in ipairs(self.upLayers) do
	
        layer:draw(self.params.camera, self.tileOffsetRow or 0, self.tileOffsetCol or 0,
				self.camX, self.camY, self.screenW, self.screenH, self.zoom, self.buffer)
    end
	
	camera:detach()
end

function GameManager:drawEnemiesLegs(camera, timeExclude)
	if not self.hideEnemies then
		for _, enemy in ipairs(self.enemies) do
			if timeExclude == enemy.timeExclude then
				enemy:drawLegs(self.params.camera)
			end
		end
	end
end

function GameManager:drawEnemiesBodies(camera, timeExclude)
	if not self.hideEnemies then
		for _, enemy in ipairs(self.enemies) do
			if timeExclude == enemy.timeExclude then
				enemy:drawBody(self.params.camera)
			end
		end
	end
end

function GameManager:drawDoors(camera)
	camera:attach()
	
    for _, door in ipairs(self.doors) do
        door:draw(self.camX, self.camY, self.screenW, self.screenH, self.zoom, self.buffer)
	end
	
	camera:detach()
end

function GameManager:drawGlasses(camera, broken)
	camera:attach()
	
    for _, glass in ipairs(self.glasses) do
		if glass.broken == broken then
			glass:draw(self.camX, self.camY, self.screenW, self.screenH, self.zoom, self.buffer)
		end
	end

	camera:detach()
end

function GameManager:drawExit(camera)
    if self.state == "level" and not self:hasEnemies() then
		camera:attach()
		
		for _, arrow in ipairs(self.exitPositions) do
			self.exitArrow:draw(self.params.camera, arrow[1], arrow[2])
		end
		
		camera:detach()
	end
end

function GameManager:switchToNextState(skipped)
	self.leaving = true
	
	if self.musicStopOnLeave or (skipped and self.identity ~= "scene_end") then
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
	
	local switchFunc = function(wait)
		if wait then
			wait(self.fadeOnLeaveWait)
		end
		
		if self.identity == "level_completed" then
			scm:reload()
		else
			scm:fix()
		end
		
		am:stopAllSounds()
		
		if self.completeScene then
			local lvl, stage = self.identity:match("^level_(%d+)_(%d+)$")
			local curLevel = tonumber(lvl)
		
			sm:set("level", math.max(curLevel + 1, sm:get("level")))
			self.params.nextState = self.nextState
			self.params.lastDayTime = self.isDay
			self.params.lastLevel = curLevel
			
			local high = self.identity:match("^(.-)_%d+$") .. "_highscore"
			if sm:get(high, 0) < scm:getTotalScore() then
				sm:set(high, scm:getTotalScore())
			end
			
			local grade = self.identity:match("^(.-)_%d+$") .. "_grade"
			local curGrade = scm:getGrade(curLevel)
			local maxGrade = sm:get(grade)
			if not maxGrade or scm:gradeIsBetter(curGrade, maxGrade) then
				sm:set(grade, curGrade)
			end
			
			ga:send({
				level = curLevel,
				grade = curGrade,
			})
			
			return Gamestate.switch(self.params.gamestates.level_completed, self.params)
		end
		
		return Gamestate.switch(self.nextState, self.params)
	end
	
	if self.fadeOnLeave then
		self.params.fade = true
		self.params.fadeTime = self.fadeOnLeaveTime
		self.params.fadeWait = self.fadeOnLeaveWait
		
		self.params.camera:fade(self.fadeOnLeaveTime, {0, 0, 0, 1}, function()
			self:setGlobalTimer(switchFunc)
		end)
	else
		switchFunc()
	end
end

function GameManager:switchToPrevState()
	Gamestate.pop()
	return Gamestate.current():enter(self, self.params)
end

function GameManager:debugdraw()
	self.params.world:draw(0.4, self.params.camera, settings.SHOW_HITBOX == 1, settings.SHOW_AREAS == 1 and self.state == "level")
	
	if settings.SHOW_PATHMAP == 1 then
		self:drawPathmap(self.params.camera)
	end
	
	if self.state == "level" then
		for i, enemy in ipairs(self.enemies) do
			if settings.SHOW_AREAS == 1 and self.player:isAlive() then
				enemy:drawAreas(self.params.camera)
			end
			if settings.SHOW_PATHFIND == 1 then
				enemy:drawPathfind(self.params.camera)
			end
		end
	end
	
	if settings.SHOW_GRID == 1 then
		hf.drawGrid(self.params.camera, self.params.fonts.pixel16)
	end
end

function GameManager:attachLines(duration)
    if not self.linesAttaching then
        self.linesAttaching = true
        self.linesDetaching = false
        self.linesTimer = 0
        self.transitionDuration = duration ~= nil and duration or settings.SCENE_LINES_DURATION
    end
end

function GameManager:detachLines(duration)
    if not self.linesDetaching then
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
		love.graphics.setColor(0, 0, 0)
		
		love.graphics.rectangle("fill", 0, 0, self.screenW, self.linesHeight)
		love.graphics.rectangle("fill", 0, self.screenH - self.linesHeight, self.screenW, self.linesHeight)
		
		love.graphics.setColor(1, 1, 1)
	end
end

function GameManager:setMusic(path)
	self.musicPath = "assets/sfx/musics/" .. path .. ".ogg"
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
	self.nextState = type(state) == "string" and self.params.gamestates[state] or state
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
	tm.load(sceneName, self)
	if wait then
		self:waitText(wait)
	end
end

function GameManager:createDialog(sceneName)
	tm.loadDialog(sceneName, self)
end

function GameManager:waitText(wait)
	wait(function() return tm.isFinished() end)
	tm.clear()
end

function GameManager:setFillColor(color)
	self.fillColor = color
end

function GameManager:setContinueSkipping(skip)
	self.continueSkipping = skip
end

function GameManager:playSound(sound, count, delay, wait)
	if not count then
		am:play("assets/sfx/sounds/" .. sound .. ".ogg")
	else
		for i = 1, count do
			am:play("assets/sfx/sounds/" .. sound .. ".ogg")
			if i < count then
				wait(delay)
			end
		end
	end
end

function GameManager:isPlayingSound(sound)
	return am:isPlayingSound("assets/sfx/sounds/" .. sound .. ".ogg")
end

function GameManager:isPlayingMusic(music)
	return am:isPlayingMusic("assets/sfx/musics/" .. music .. ".ogg")
end

function GameManager:setState(state)
	if state == "scene" then
		if self._skipTimerDelay then
			self.timer:cancel(self._skipTimerDelay)
		end
		
		self.skipDelay = false
		self.skipAlpha = 0
		self._skipTimerDelay = self.timer:after(2, function()
			self.skipDelay = true
		end)
	end
	
	self.state = state
end

function GameManager:setMouse(r, c)
	local tileWidth = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local tileHeight = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16

	local x = c * tileWidth * settings.ZOOM - self.params.camera.x * settings.ZOOM + canvas:getWidth() / 2
	local y = r * tileHeight * settings.ZOOM - self.params.camera.y * settings.ZOOM + canvas:getHeight() / 2

	love.mouse.setPosition(x, y)
end

function GameManager:setBlockSkipping(skip)
	self.blockSkipping = skip
end

function GameManager:setCameraFollowPlayer(follow, row, col)
	self.cameraFollowPlayer = follow
	if follow then
		self.cameraFollowRow = row
		self.cameraFollowCol = col
	else
		self.cameraFollowRow = nil
		self.cameraFollowCol = nil
	end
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

function GameManager:openDoor(ind, instantly)
	self.doors[ind] = self.doors[ind]:open(instantly)
	local r, c = self.doors[ind].initRow, self.doors[ind].initCol
	
	if self.doors[ind].orientation == "vertical" then
		self:setConnectionBetweenTiles(r + 1, c + 1, r + 1, c + 2, true)
	else
		self:setConnectionBetweenTiles(r + 1, c + 2, r + 2, c + 2, true)
	end
end

function GameManager:closeDoor(ind, instantly, forEnemies)
	self.doors[ind] = self.doors[ind]:close(instantly)
	local r, c = self.doors[ind].initRow, self.doors[ind].initCol
	
	if self.doors[ind].orientation == "vertical" then
		self:setConnectionBetweenTiles(r + 1, c + 1, r + 1, c + 2, false)
	else
		self:setConnectionBetweenTiles(r + 1, c + 2, r + 2, c + 2, false)
	end
end

function GameManager:unforceDoor(ind)
	self.doors[ind] = self.doors[ind]:unforce()
	local r, c = self.doors[ind].initRow, self.doors[ind].initCol
	
	if self.doors[ind].orientation == "vertical" then
		self:setConnectionBetweenTiles(r + 1, c + 1, r + 1, c + 2, true)
	else
		self:setConnectionBetweenTiles(r + 1, c + 2, r + 2, c + 2, true)
	end
end

function GameManager:setInvisibleWalls(r, c, h, w, actWall)
    local tileW = self.tileset.tileWidth
    local tileH = self.tileset.tileHeight
    local world = self.params.world

	local colClass = actWall and "Wall" or "InvWall"

    self.invisibleWalls = self.invisibleWalls or {}

    do
        local x = (c + 0.5) * tileW
        local y = r * tileH + tileH / 2
        local collider = world:newRectangleCollider(x, y, w * tileW, tileH)
        collider:setType("static")
        collider:setCollisionClass(colClass)
		collider.width = w * tileW
		collider.height = tileH
        table.insert(self.invisibleWalls, collider)
    end

    do
        local x = (c + 0.5) * tileW
        local y = (r + h - 1) * tileH + tileH / 2
        local collider = world:newRectangleCollider(x, y, w * tileW, tileH)
        collider:setType("static")
        collider:setCollisionClass(colClass)
		collider.width = w * tileW
		collider.height = tileH
        table.insert(self.invisibleWalls, collider)
    end

    do
        local x = c * tileW + tileW / 2
        local y = (r + 0.5) * tileH
        local collider = world:newRectangleCollider(x, y, tileW, h * tileH)
        collider:setType("static")
        collider:setCollisionClass(colClass)
		collider.width = tileW
		collider.height = h * tileH
        table.insert(self.invisibleWalls, collider)
    end

    do
        local x = (c + w - 1) * tileW + tileW / 2
        local y = (r + 0.5) * tileH
        local collider = world:newRectangleCollider(x, y, tileW, h * tileH)
        collider:setType("static")
        collider:setCollisionClass(colClass)
		collider.width = tileW
		collider.height = h * tileH
        table.insert(self.invisibleWalls, collider)
    end
end


function GameManager:setGlobalTimer(func)
    self:cancelGlobalTimer()
    self.globTimer:script(func)
	self.globalTimer = true
end

function GameManager:cancelGlobalTimer()
	self.globTimer:clear()
    self.globalTimer = false
end

function GameManager:clearText()
	tm.clear()
end

function GameManager:hasBullets(bulletType)
	return bm:hasBullets(bulletType)
end

function GameManager:loadSceneEnd(wait)
	scm:reloadMults()
end

function GameManager:loadShortSceneEnd(wait, noMults)
	if not noMults then
		scm:reloadMults()
	end
end

function GameManager:skipSceneStart(wait)
	self.skippingScene = true
	
	scm:reloadMults()
	
	self:fadeCamera("in", 0.2, wait, true)
	wait(0.1)
	
	self.player.manualTarget = nil
	
	self:setCameraFollowPlayer(false)
	
	for _, enemy in ipairs(self.enemies) do
		enemy.manualTarget = nil
	end
	
	am:stopAllSounds()
	self:clearText()
	self.params.camera:cancelShake()
end

function GameManager:skipSceneEnd(wait)
	self:fadeCamera("out", 0)
	
	self:lockCamera(self.player.x, self.player.y, 0, true)
	
	self:setMouseToPlayer()
	
	wait(0.1)
	self:fadeCamera("out", 0.2, wait, true)
	
	self.skippingScene = false
end

function GameManager:setMouseToPlayer()
	if self.player and self.player:isAlive() then
		if settings.WEB_BUILD == 0 then
			local step = 24
			local rot = self.player.rotation - math.pi / 2
			local dx = math.cos(rot) * step
			local dy = math.sin(rot) * step
			local mx, my = self.params.camera:toCameraCoords((self.player.x or 0) + dx, (self.player.y or 0) + dy)
			love.mouse.setPosition(mx, my)
		else
			self.player.isAiming = false
		end
    end
end

function GameManager:setIdentity(identity)
	self.identity = identity
end

function GameManager:reload()
	self.nextState = nil
	
	if type(self.load) == "function" then
		self:load()
	end
	
	self:setProgress()
	
	self.selectedStartWeapon = nil
	self.selectedStartPerk = nil
	
	self.partCleared = nil
	self.wasLevelComplete = nil
	
	scm:reload()
	
	if self.params then
		self.params.rememberedGlasses = nil
		self.params.rememberedCorpses = nil
	end
end

function GameManager:reloadAllStates()
	self.params.lastDayTime = nil

	for _, state in pairs(self.params.gamestates) do
		state:reload()
		if state.state ~= "ui" then
			state:reset()
			state.timer:clear()
			state:cancelGlobalTimer()
			state:setState(state.startState)
		end
	end
end

function GameManager:setStart(text)
	self.startName = true
	self.startNameText = self:getGlobal("start_" .. text)
	self.startSynopsis = self:getGlobal("synopsis_" .. text)
	self.startAlpha = 0
	self.wasStartName = true
end

function GameManager:drawStart()
	if self.state == "level" and self.startAlpha then
		local startColor = self.isDay and settings.FILL_COLOR_NIGHT or settings.FILL_COLOR_DAY
		local prevFont = love.graphics.getFont()
		
		local screenW, screenH = canvas:getDimensions()
		local font1 = self.params.fonts.pixel72
		local font2 = self.params.fonts.pixel32
		local font3 = self.params.fonts.pixel16

		local rectH = 250
		local paddingY = 25
		local blackPaddingY = 5
		
		love.graphics.setColor(0, 0, 0, self.startAlpha / 5 * 4)
		love.graphics.rectangle("fill", 0, 0, screenW, screenH)
		love.graphics.setColor(0, 0, 0, self.startAlpha)
		love.graphics.rectangle("fill", 0, screenH / 2 - rectH / 2 - blackPaddingY, screenW, blackPaddingY)
		love.graphics.rectangle("fill", 0, screenH / 2 + rectH / 2, screenW, blackPaddingY)
		love.graphics.setColor(startColor[1], startColor[2], startColor[3], self.startAlpha)
		love.graphics.rectangle("fill", 0, screenH / 2 - rectH / 2, screenW, rectH)
		
		local startSynopsis = tostring(self.startSynopsis)
		local kColor = 0.25
		love.graphics.setColor(startColor[1] + kColor, startColor[2] + kColor, startColor[3] + kColor, self.startAlpha)
		love.graphics.setFont(font3)
		local synRectP, synRectMV = 8, 10
		local lineH = font3:getHeight()
		local lines = {}
		for line in startSynopsis:gmatch("([^\n]*)\n?") do
			if line ~= "" then
				table.insert(lines, line)
			end
		end
		local textH = #lines * (lineH + synRectP) - synRectP
		for i, line in ipairs(lines) do
			local cleanLine = line:match("^%s*(.-)%s*$")
			hf.drawOutlineText(
				cleanLine,
				(screenW - font3:getWidth(cleanLine)) / 2,
				(screenH + rectH) / 2 + (screenH - rectH) / 4 - textH / 2 - blackPaddingY + (i - 1) * (lineH + synRectP) + synRectMV,
				2
			)
		end
		
		local startText = tm.upper(tostring(self.startNameText))
		love.graphics.setColor(1, 1, 1, self.startAlpha)
		love.graphics.setFont(font1)
		local nameX = (screenW - font1:getWidth(startText)) / 2
		local nameY = (screenH - font1:getHeight()) / 2 - paddingY
		hf.drawOutlineText(startText, nameX, nameY, 0)
		
		local text
		if (self.selectedStartWeapon
				and sm:get("level") > settings.LEVEL_WEAPONS[self.selectedStartWeapon][2] 
				or self.identity == "level_01_01")
				and (self.selectedStartPerk
				and sm:get("level") > settings.LEVEL_PERKS[self.selectedStartPerk][2] 
				or self.identity == "level_01_01"
				or self.identity == "level_02_01") then
				
			text = tostring(self:getGlobal("click_here"))
		elseif self.selectedStartPerk
				and sm:get("level") > settings.LEVEL_PERKS[self.selectedStartPerk][2] 
				or self.identity == "level_01_01"
				or self.identity == "level_02_01" then
				
			text = tostring(self:getGlobal("choose_weapon"))
		else
			text = tostring(self:getGlobal("choose_perk"))
		end
		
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
		
		self:drawStartChoice()
	end
end

function GameManager:updateStartAlpha(dt)
	self.dress.theme.alpha = 1
	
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
		
		self.dress.theme.alpha = self.startAlpha
	elseif self.isStartFading then
		self.dress.theme.alpha = 0
	end
end

function GameManager:drawBuildVersion()
	if settings.DEBUG == 0 then
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(self.params.fonts.pixel12)
		love.graphics.setColor(0.5, 0.5, 0.5, 0.5)
		
		local versionText = "Version " .. settings.VERSION
		local versionTextWidth = self.params.fonts.pixel12:getWidth(versionText)
		love.graphics.print(versionText, self.screenW - versionTextWidth - 10, 10)
		
		local buildText = settings.WEB_BUILD == 1 and "Web build" or "Desktop build"
		local buildTextWidth = self.params.fonts.pixel12:getWidth(buildText)
		love.graphics.print(buildText, self.screenW - buildTextWidth - 10, 25)
		
		love.graphics.setFont(prevFont)
		love.graphics.setColor(1, 1, 1)
	end
end

function GameManager:getGlobal(key)
	local proxy = {}
	setmetatable(proxy, {
		__tostring = function()
			if type(key) == "table" then
				local result = {}
				for _, k in ipairs(key) do
					table.insert(result, tm:getGlobal(k) or k)
				end
				return table.concat(result)
			else
				return tm:getGlobal(key) or key
			end
		end
	})
	return proxy
end

function GameManager:createButton(params, action, switchable, setSwitch, silent)
	if switchable then
		table.insert(params, 2, {switched = setSwitch or false})
	end
	table.insert(self.buttons, {params = params, action = action, switchable = switchable, silent = silent, gm = self})
end

function GameManager:createLabel(params, font, uppercase)
	if uppercase then
		params[1] = tm.upper(params[1])
	end
	table.insert(self.labels, {params = params, font = font, gm = self})
end

function GameManager:setOptions(category)
	self.optionsCategory = category
	self.optionsValues = {}
end

function GameManager:loadOptions()
	if self.optionsCategory then
		self:loadTableOptions(options.getDescription(self.optionsCategory))
	end
end

function GameManager:loadTableOptions(opts)
	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local mv, mh = 110, 80
	local wh, wp = 60, 20
	
	local sw, sh, smh = 500, 40, 125
	
	local cw, ch = 40, 40
	
	local lh, lmv = 4, 5
	
	local sbw, sbh, sbmh = 40, 40, 20
		
	for i, option in ipairs(opts) do
		local widget = option[2]
		local name, type = option[1], widget.type
		
		if type == "Slider" then
			if not self.optionsValues[i] then
				table.insert(self.optionsValues, {
					value = options[self.optionsCategory][name] * (widget.mult or 1), 
					min = widget.min * (widget.mult or 1), 
					max = widget.max * (widget.mult or 1), 
					step = (widget.step or 1) * (widget.mult or 1)
				})
			end
			
			local slider = self.dress:Slider(self.optionsValues[i], 
				cx * 2 - mh - smh - sw, mv + (i - 1) * (wh + wp + lh) + (wh - sh) / 2, 
				sw, sh
			)
			
			if slider.changed then
				self.optionsValues[i].value = math.floor(self.optionsValues[i].value + 0.5)
				options[self.optionsCategory][name] = self.optionsValues[i].value / (widget.mult or 1)
				
				if self.optionsCategory == "audio" then
					am:updateVolumes()
				end
			end
			
			if slider.hit and self.optionsCategory == "audio" and name == "sound" then
				self:playSound("weapons/pistol")
			end
			
			self.dress:Label(tostring(self.optionsValues[i].value), 
				{align = "right"}, 
				mh, mv + (i - 1) * (wh + wp + lh), 
				(cx - mh) * 2, wh
			)
		
		elseif type == "Checkbox" then
			if not self.optionsValues[i] then
				table.insert(self.optionsValues, {
					checked = options[self.optionsCategory][name] == 1
				})
			end
			
			local checkbox = self.dress:Checkbox(self.optionsValues[i], 
				cx * 2 - mh - cw, mv + (i - 1) * (wh + wp + lh) + (wh - ch) / 2, 
				cw, ch
			)
			
			if checkbox.hit then
				options[self.optionsCategory][name] = self.optionsValues[i].checked and 1 or 0
			end
		
		elseif type == "Select" then
			if not self.optionsValues[i] then
				local default
				
				for i, el in ipairs(widget.list) do
					if el == options[self.optionsCategory][name] then
						default = i
					end
				end
				
				table.insert(self.optionsValues, {
					list = widget.list,
					drawList = widget.drawList,
					onChange = widget.onChange,
					selected = default,
				})
			end
			
			local width = 0
			local font = love.graphics.getFont()
			for i, el in ipairs(widget.drawList or widget.list) do
				local fw = font:getWidth(tostring(self:getGlobal(el)))
				if fw > width then
					width = fw
				end
			end
			width = width + sbmh * 2
			
			local buttonL = self.dress:Button(self.hudArrowLeft, {id = i * 2}, 
				cx * 2 - mh - sbw * 2 - sbmh * 2 - width, mv + (i - 1) * (wh + wp + lh) + (wh - sbh) / 2, 
				sbw, sbh
			)
			
			local text
			if self.optionsValues[i].drawList then
				text = tm.upperfirst(tostring(self:getGlobal(self.optionsValues[i].drawList[self.optionsValues[i].selected])))
			else
				text = tm.upperfirst(tostring(self:getGlobal(self.optionsValues[i].list[self.optionsValues[i].selected])))
			end
			local label = self.dress:Label(text,
				cx * 2 - mh - sbw - sbmh - width, mv + (i - 1) * (wh + wp + lh), 
				width, wh
			)
			
			local buttonR = self.dress:Button(self.hudArrowRight, {id = i * 2 + 1},
				cx * 2 - mh - sbw, mv + (i - 1) * (wh + wp + lh) + (wh - sbh) / 2, 
				sbw, sbh
			)
			
			local hit = false
			if buttonL.hit then
				self.optionsValues[i].selected = (self.optionsValues[i].selected - 2) % #self.optionsValues[i].list + 1
				options[self.optionsCategory][name] = self.optionsValues[i].list[self.optionsValues[i].selected]
				hit = true
			elseif buttonR.hit then
				self.optionsValues[i].selected = self.optionsValues[i].selected % #self.optionsValues[i].list + 1
				options[self.optionsCategory][name] = self.optionsValues[i].list[self.optionsValues[i].selected]
				hit = true
			end
			
			if hit and self.optionsValues[i].onChange then
				local opt = self.optionsValues[i].onChange(options[self.optionsCategory][name], hf)
				if opt == "window" then
					self.optionsValues[i + 1].selected = 1
				end
			end
		
		elseif type == "Control" or type == "Label" then
			if not self.optionsValues[i] then
				table.insert(self.optionsValues, {})
			end
			
			self.dress:Label(tm.upper(options[self.optionsCategory][name]), 
				{align = "right"}, 
				mh, mv + (i - 1) * (wh + wp + lh), 
				(cx - mh) * 2, wh
			)
		
		else
			if not self.optionsValues[i] then
				table.insert(self.optionsValues, {})
			end
		end
			
		if i ~= #opts then
			self.dress:Label("",  
				mh, mv + lmv + i * (wh + wp + lh) - lh * 3 / 2, 
				(cx - mh) * 2, lh
			)
		end
		
		self.dress:Label(self:getGlobal(self.optionsCategory .. "_" .. name), 
			{align = "left"}, 
			mh, mv + (i - 1) * (wh + wp + lh), 
			(cx - mh) * 2, wh
		)
	end
end

function GameManager:drawUi()
	local function shallow_copy(orig)
		if type(orig) ~= "table" then return orig end
		local copy = {}
		for k, v in pairs(orig) do copy[k] = v end
		return copy
	end

    local base
	if self.identity == "level_completed" then
        if not self.isDay then
            base = theme.startColorNight
        else
            base = theme.startColorDay
        end
	elseif self.identity == "confirm_menu" then
        if not self.isDay then
            base = theme.startColorNightLight
        else
            base = theme.startColorDayLight
        end
    elseif self.startAlpha then
        if self.isDay then
            base = theme.startColorNight
        else
            base = theme.startColorDay
        end
        love.graphics.setColor(1, 1, 1, self.startAlpha)
    elseif tm.isChoice() then
        base = theme.choiceColor
    else
        base = theme.defaultColor
    end

    self.dress.theme.color = shallow_copy(base)

    if Gamestate.current() ~= self then
        local normal = self.dress.theme.color.normal or {1, 1, 1, 1}
        self.dress.theme.color.hovered = shallow_copy(normal)
        self.dress.theme.color.active = shallow_copy(normal)
    end

    self:drawBoxes()
	
	self:drawMainCaption()

    if not self.withoutSuit then
        self.dress:draw()
    end
    tm.drawChoice()

    love.graphics.setColor(1, 1, 1)
	
	self:drawStats()

    love.graphics.setColor(1, 1, 1)
	
	if self.identity == "levels_menu" and self.levelGrades then
		for _, gr in ipairs(self.levelGrades) do
			love.graphics.setColor(settings.GRADE_COLORS[gr[1]])
			hf.drawLayeredOutlineText(gr[1], gr[2], gr[3], gr[4])
		end
	end

    love.graphics.setColor(1, 1, 1)
end

function GameManager:saveOptions()
	options.save()
end

function GameManager:loadStartChoose()
	if self.startAlpha and self.identity ~= "level_01_01" then
		if not self.selectedStartWeapon then
			self.selectedStartWeapon = math.max(1, sm:get("level") - 1)
		end

		local scale = settings.ZOOM / 2
		local cw, ch = canvas:getWidth(), canvas:getHeight()
		local rectH = 250
		local blackPaddingY = 5
		local bw, bh, bmh, bp = 60, 100, 200, 125
		local ww = wm.weaponSheet.tileWidth
		
		if self.identity == "level_02_01" then
			bmh = cw / 2 - ww / 2 - bp - bw
		end
		
		local buttonWL = self.dress:Button(self.hudArrowLeft, {id = 1}, 
			bmh, (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2,
			bw, bh
		)
		
		local buttonWR = self.dress:Button(self.hudArrowRight, {id = 2}, 
			bmh + bw + bp * 2 + ww, (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2,
			bw, bh
		)

		if buttonWL.hit then
			self.selectedStartWeapon = (self.selectedStartWeapon - 2) % #settings.LEVEL_WEAPONS + 1
		end

		if buttonWR.hit then
			self.selectedStartWeapon = self.selectedStartWeapon % #settings.LEVEL_WEAPONS + 1
		end
		
		if self.identity ~= "level_02_01" then
			if not self.selectedStartPerk then
				self.selectedStartPerk = math.max(1, sm:get("level") - 2)
			end
			
			bmh = cw - (bmh + bw * 2 + bp * 2 + ww)
			
			buttonWL = self.dress:Button(self.hudArrowLeft, {id = 3}, 
				bmh, (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2,
				bw, bh
			)
			
			buttonWR = self.dress:Button(self.hudArrowRight, {id = 4}, 
				bmh + bw + bp * 2 + ww, (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2,
				bw, bh
			)

			if buttonWL.hit then
				self.selectedStartPerk = (self.selectedStartPerk - 2) % #settings.LEVEL_PERKS + 1
			end

			if buttonWR.hit then
				self.selectedStartPerk = self.selectedStartPerk % #settings.LEVEL_PERKS + 1
			end
		end
	end
end

function GameManager:drawNewText(drawX, drawY)
    local newText = tostring(self:getGlobal("new"))

    local prevFont = love.graphics.getFont()
    local font = self.params and self.params.fonts and self.params.fonts.pixel16 or love.graphics.getFont()

    local textWidth = font:getWidth(newText)
    local textHeight = font:getHeight()

    love.graphics.setFont(font)

    if pl and pl.setColor then
        pl:setColor(4, 6, self.startAlpha or 1)
    end

    hf.drawLayeredOutlineText(newText, math.ceil(drawX - textWidth / 2), math.ceil(drawY - textHeight / 2), {
        {6, wm.dropColor},
        {3, {0, 0, 0}},
    })

    love.graphics.setFont(prevFont)
    love.graphics.setColor(1, 1, 1)
end

function GameManager:drawWeaponIcon(index, drawX, drawY, opts)
    if not index or not settings.LEVEL_WEAPONS[index] then return nil end
    opts = opts or {}
    local locked = opts.locked or false
    local alignh = opts.alignh or "center"
    local alignv = opts.alignv or "center"

    local scale = 3
    local weaponName = settings.LEVEL_WEAPONS[index][1]
    local row, col, rotation = nil, nil, 0

    if wm and wm.weaponIcons and wm.weaponIcons[weaponName] then
        row, col, rotation = wm.weaponIcons[weaponName][1], wm.weaponIcons[weaponName][2], wm.weaponIcons[weaponName][3] or 0
    else
        row, col, rotation = 1, 1, 0
    end

    if not (wm and wm.weaponSheet and wm.weaponSheet.tiles and wm.weaponSheet.tiles[row] and wm.weaponSheet.tiles[row][col]) then
        row, col = 1, 1
    end

    local alpha = self.startAlpha or 1

    local colorLocked = { 0.25, 0.25, 0.25, alpha }
    local colorUnlocked = { wm and wm.dropColor and wm.dropColor[1] or 1,
                            wm and wm.dropColor and wm.dropColor[2] or 1,
                            wm and wm.dropColor and wm.dropColor[3] or 1,
                            alpha }

    local drawColor = locked and colorLocked or colorUnlocked

    local quad = wm.weaponSheet.tiles[row][col]
    local _, _, quadW, quadH = quad:getViewport()
	
    local bounds = hf.getQuadBounds(wm.weaponSheet.imageData, quad)

    local scaledW = bounds.width * scale
    local scaledH = bounds.height * scale

    local centerX = drawX
    local centerY = drawY

    if alignh == "start" then
        centerX = drawX + scaledW * 0.5
    elseif alignh == "end" then
        centerX = drawX - scaledW * 0.5
    end

    if alignv == "start" then
        centerY = drawY + scaledH * 0.5
    elseif alignv == "end" then
        centerY = drawY - scaledH * 0.5
    end

    hf.drawOutlineImage(
        wm.weaponSheet.image,
        quad,
        math.ceil(centerX), math.ceil(centerY),
        {
            width = locked and 0 or 1,
            color = drawColor,
            rotation = math.rad(rotation),
            sx = scale,
            sy = scale,
            ox = quadW / 2,
            oy = quadH / 2,
            withImage = not locked,
        }
    )

    if locked then
        love.graphics.setColor(1, 1, 1, alpha)
        if self.hudLock then
            love.graphics.draw(self.hudLock, math.ceil(centerX), math.ceil(centerY), 0, scale, scale, self.hudLock:getWidth() / 2, self.hudLock:getHeight() / 2)
        end
        love.graphics.setColor(1, 1, 1)
    end

    return bounds, centerX, centerY
end

function GameManager:drawPerkIcon(index, drawX, drawY, opts)
    if not index or not settings.LEVEL_PERKS[index] then return nil end
    opts = opts or {}
    local locked = opts.locked or false
    local alignh = opts.alignh or "center"
    local alignv = opts.alignv or "center"

    local scale = 3
    local perkName = settings.LEVEL_PERKS[index][1]

    local row, col = nil, nil
    if pm and pm.perkIcons and pm.perkIcons[perkName] then
        row, col = pm.perkIcons[perkName][1], pm.perkIcons[perkName][2]
    else
        row, col = 1, 1
    end

    if not (pm and pm.perkSheet and pm.perkSheet.tiles and pm.perkSheet.tiles[row] and pm.perkSheet.tiles[row][col]) then
        row, col = 1, 1
    end

    local alpha = self.startAlpha or 1
    local colorLocked = { 0.25, 0.25, 0.25, alpha }
    local colorUnlocked = { wm and wm.dropColor and wm.dropColor[1] or 1,
                            wm and wm.dropColor and wm.dropColor[2] or 1,
                            wm and wm.dropColor and wm.dropColor[3] or 1,
                            alpha }
    local drawColor = locked and colorLocked or colorUnlocked

    local tileW = (wm and wm.weaponSheet and wm.weaponSheet.tileWidth) or 16
    local quad = pm.perkSheet.tiles[row][col]
	
    local bounds = hf.getQuadBounds(pm.perkSheet.imageData, quad)

    local scaledW = bounds.width * scale
    local scaledH = bounds.height * scale

    local centerX = drawX
    local centerY = drawY

    if alignh == "start" then
        centerX = drawX + scaledW * 0.5
    elseif alignh == "end" then
        centerX = drawX - scaledW * 0.5
    end

    if alignv == "start" then
        centerY = drawY + scaledH * 0.5
    elseif alignv == "end" then
        centerY = drawY - scaledH * 0.5
    end

    hf.drawOutlineImage(
        pm.perkSheet.image,
        quad,
        math.ceil(centerX), math.ceil(centerY),
        {
            width = locked and 0 or 1,
            color = drawColor,
            rotation = 0,
            sx = scale,
            sy = scale,
            ox = tileW / 2,
            oy = tileW / 2,
            withImage = not locked,
        }
    )

    if locked then
        love.graphics.setColor(1, 1, 1, alpha)
        if self.hudLock then
            love.graphics.draw(self.hudLock, math.ceil(centerX), math.ceil(centerY), 0, scale, scale, tileW / 2, tileW / 2)
        end
        love.graphics.setColor(1, 1, 1)
    end

    return bounds, centerX, centerY
end

function GameManager:drawStartChoice()
    if self.startAlpha and self.selectedStartWeapon and self.identity ~= "level_01_01" then
        local scale = 3
        local cw, ch = canvas:getWidth(), canvas:getHeight()
        local rectH = 250
        local blackPaddingY = 5
        local bw, bh, bmh, bp = 60, 100, 200, 125
        local ww = wm.weaponSheet.tileWidth

        if self.identity == "level_02_01" then
            bmh = cw / 2 - ww / 2 - bp - bw
        end

        local drawX = bmh + bw + bp + ww / 2
        local drawY = (ch / 2 - rectH / 2 - blackPaddingY) / 2

        local curLevel = sm:get("level")

        love.graphics.setColor(0, 0, 0, self.startAlpha)

        love.graphics.rectangle(
            "fill",
            bmh + bw + bp * 2 + ww - blackPaddingY,
            (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2 - blackPaddingY,
            bw + blackPaddingY * 2,
            bh + blackPaddingY * 2,
            self.dress.theme.cornerRadius
        )

        love.graphics.rectangle(
            "fill",
            bmh - blackPaddingY,
            (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2 - blackPaddingY,
            bw + blackPaddingY * 2,
            bh + blackPaddingY * 2,
            self.dress.theme.cornerRadius
        )

        local weaponUnlockLevel = settings.LEVEL_WEAPONS[self.selectedStartWeapon][2] or 0
        local weaponLocked = (curLevel <= weaponUnlockLevel)
        local bounds, _, _ = self:drawWeaponIcon(self.selectedStartWeapon, math.ceil(drawX), math.ceil(drawY), { locked = weaponLocked })

        if curLevel == weaponUnlockLevel + 1 then
            self:drawNewText(math.ceil(drawX), math.ceil(drawY + (bounds and bounds.height or 16) / 2 * scale + 8 * scale))
        end

        if self.selectedStartPerk and self.identity ~= "level_02_01" then
            local lastbmh = bmh
            bmh = cw - (bmh + bw * 2 + bp * 2 + ww)
            drawX = drawX - lastbmh + bmh

            love.graphics.setColor(0, 0, 0, self.startAlpha)

            love.graphics.rectangle(
                "fill",
                bmh + bw + bp * 2 + ww - blackPaddingY,
                (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2 - blackPaddingY,
                bw + blackPaddingY * 2,
                bh + blackPaddingY * 2,
                self.dress.theme.cornerRadius
            )

            love.graphics.rectangle(
                "fill",
                bmh - blackPaddingY,
                (ch / 2 - rectH / 2 - blackPaddingY) / 2 - bh / 2 - blackPaddingY,
                bw + blackPaddingY * 2,
                bh + blackPaddingY * 2,
                self.dress.theme.cornerRadius
            )

            local perkUnlockLevel = settings.LEVEL_PERKS[self.selectedStartPerk][2] or 0
            local perkLocked = (curLevel <= perkUnlockLevel)
            local bounds2, _, _ = self:drawPerkIcon(self.selectedStartPerk, math.ceil(drawX), math.ceil(drawY), { locked = perkLocked })

            if curLevel == perkUnlockLevel + 1 then
                self:drawNewText(math.ceil(drawX), math.ceil(drawY + (bounds2 and bounds2.height or 16) / 2 * scale + 8 * scale))
            end
        end
    end
end

function GameManager:getDroppedWeapon()
	return wm.droppedWeapons[1]
end

function GameManager:removeBullets()
	bm:destroy()
end

function GameManager:addBlackFog(r, c, h, w, upper)
	local tileWidth = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local tileHeight = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16

	local fog = {
		x = c * tileWidth, 
		y = r * tileHeight, 
		w = w * tileWidth, 
		h = h * tileHeight, 
		alpha = 1,
		upper = upper or false
	}
	
	table.insert(self.blackFogs, fog)
end

function GameManager:setBlackFogVisible(ind, visible, t, wait)
	local fog = self.blackFogs[ind]
	local alpha = visible and 1 or 0
	
	if fog then
		if fog.timer then
			Timer.cancel(fog.timer)
		end
		
		if t and t ~= 0 then
			fog.timer = Timer.tween(t, fog, {alpha = alpha}, "in-out-quad", function()
				fog.alpha = alpha
			end)
		else
			fog.alpha = alpha
		end
	end
	
	if wait and t and t ~= 0 then
		wait(t)
	end
end

function GameManager:drawBlackFogsLower(camera)
	camera:attach()
	
	local correction = 1
	for _, fog in ipairs(self.blackFogs) do
		if not fog.upper then
			love.graphics.setColor(0, 0, 0, fog.alpha)
			love.graphics.rectangle("fill", fog.x + correction, fog.y + correction, fog.w - correction * 2, fog.h - correction * 2)
		end
	end
	love.graphics.setColor(1, 1, 1)
	
	camera:detach()
end

function GameManager:drawBlackFogsUpper(camera)
	camera:attach()

	for _, fog in ipairs(self.blackFogs) do
		if fog.upper then
			love.graphics.setColor(0, 0, 0, fog.alpha)
			love.graphics.rectangle("fill", fog.x, fog.y, fog.w, fog.h)
		end
	end
	love.graphics.setColor(1, 1, 1)
	
	camera:detach()
end

function GameManager:setHint(tag)
	self.hintTag = tag
end

function GameManager:getHint()
	return self.hintTag
end

function GameManager:getHintText()
	if self.hintTag then
		local text = tostring(self:getGlobal(self.hintTag))

		text = text:gsub("<(.-)>", function(name)
			if name:match("^b%d+$") then
				local num = tonumber(name:sub(2))
				if num == 1 then
					return "LMB"
				elseif num == 2 then
					return "RMB"
				end
			end
			
			if options.controls[name] then
				return tm.upper(options.controls[name])
			end
			
			return "<" .. name .. ">"
		end)

		return tm.upper(text)
	end
	
	return nil
end

function GameManager:setHintProgress(progress)
	self.hintProgress = progress
end

function GameManager:goHintProgress()
	self.hintProgress = (self.hintProgress or 1) + 1
end

function GameManager:getHintProgress()
	return self.hintProgress or 1
end

function GameManager:setHideEnemies(hide)
	self.hideEnemies = hide
end

function GameManager:drawEnemiesBehavior(camera)
	if settings.SHOW_BEHAVIOR == 1 then
		camera:attach()
		for _, enemy in ipairs(self.enemies) do
			enemy:drawBehavior()
		end
		camera:detach()
	end
end

function GameManager:onOpenDoor(ind, callback)
	self.doors[ind].openCallback = callback
end

function GameManager:excludeFrozenEnemies(exclude)
	self.excludeFrozen = exclude
end

function GameManager:hasEnemies()
	local hasEnemies = false
	
	if self.excludeFrozen then
		for _, enemy in ipairs(self.enemies) do
			if not enemy.frozen then
				hasEnemies = true
				break
			end
		end
	else
		for _, enemy in ipairs(self.enemies) do
			if not enemy.exclude then
				hasEnemies = true
				break
			end
		end
	end
	
	return hasEnemies
end

function GameManager:setSuicideScreen(set, type)
    if set then
        self.suicideScreen = type or 1
    else
        self.suicideScreen = nil
    end
	
	if set and type == 1 then
		self.suicideBackAlpha = 0
	end

    if set and type == 2 and self.player and self.player.weapon then
        self:playSound("weapons/" .. self.player.weapon.name)
    end
	
	if set and type == 3 then
		self.suicideAlpha = 0
		self.bigOverlayColor = {1, 1, 1, 0}
	end
end

function GameManager:updateSuicideScreen(dt)
	if self.suicideBackAlpha then
		self.suicideBackAlpha = 1
	end

	if self.suicideAlpha then
		if not self.suicideAlphaStep then
			self.suicideAlphaStep = 7.5
		elseif self.suicideAlphaStep == 0 then
			self.suicideAlphaStepTimer = (self.suicideAlphaStepTimer or 0) + dt
		end
		
		if self.suicideAlphaStepTimer and self.suicideAlphaStepTimer > 0.5 then
			self.suicideAlphaStep = -1
		end
		
		self.suicideAlpha = (self.suicideAlpha or 0) + self.suicideAlphaStep * dt
		
		if self.suicideAlpha > 1 then
			self.suicideAlpha = 1
			self.suicideAlphaStep = 0
		elseif self.suicideAlpha < 0 then
			self.suicideAlpha = nil
			self.suicideAlphaStep = nil
			self.suicideAlphaStepTimer = nil
			self.suicideBackAlpha = nil
			self.suicideBackAlphaStep = nil
		end
		
		if self.suicideAlpha then
			self.bigOverlayColor = {1, 1, 1, self.suicideAlpha}
		else
			self.bigOverlayColor = nil
		end
	end
end

function GameManager:drawSuicideScreen()
    if not self.suicideScreen or not self.player or not self.player.weapon then return end
	
	local w = canvas:getWidth()
	local h = canvas:getHeight()
	
	local color = self.fillColor or self.fill or settings.FILL_COLOR_DAY
	
	love.graphics.setColor({color[1], color[2], color[3], self.suicideBackAlpha or 0})
	love.graphics.rectangle("fill", 0, 0, w, h)

	local cx, cy = w * 0.5, h * 0.5

	local iconInfo = wm.weaponIcons[self.player.weapon.name] or wm.weaponIcons.pistol
	local row, col = iconInfo[1], iconInfo[2]

	local tile = nil
	if wm.weaponSheet and wm.weaponSheet.tiles and wm.weaponSheet.tiles[row] then
		tile = wm.weaponSheet.tiles[row][col]
	end
	
	if not tile then
		if wm.weaponSheet and wm.weaponSheet.tiles and wm.weaponSheet.tiles[1] then
			tile = wm.weaponSheet.tiles[1][1]
		end
	end

	local sheetImage = wm.weaponSheet and wm.weaponSheet.image
	local _, _, tileW, tileH = tile:getViewport()

	local scale = 5
	local gap = 150

	local function drawTile(img, q, x, y, r, sx, sy, ox, oy, w)
		if not q then
			local iw, ih = img:getDimensions()
			q = love.graphics.newQuad(0, 0, iw, ih, iw, ih)
		end
		
		hf.drawOutlineImage(
			img, q, x, y,
			{
				rotation = r,
				sx = sx, sy = sy,
				ox = ox, oy = oy,
				width = w,
				color = {1, 1, 1, self.suicideBackAlpha or 0}
			}
		)
	end

	local weaponAngle = 0
	if self.suicideScreen == 3 then
		weaponAngle = -math.pi / 8
	end

	local playerImg = self.playerIcon

	drawTile(sheetImage, tile, cx - gap, cy, weaponAngle, scale, scale, tileW / 2, tileH / 2, 0)
	
	drawTile(playerImg, nil, cx + gap, cy, 0, scale, scale, playerImg:getWidth() / 2, playerImg:getHeight() / 2, 0)
	
	love.graphics.setColor(1, 1, 1)
end

function GameManager:isStartScene()
	return (self:getProgress() == 1 and options.game.skipSeen ~= 2 
			or self:getProgress() == 2 and options.game.skipSeen == 0)
			and not self.skippingScene
end

function GameManager:shakeCamera(shake, duration)
	if options.video.shake == 1 then
		self.params.camera:shake(shake or 6, duration or 0.25, options.video.fps == 0 and 60 or options.video.fps)
	end
end

function GameManager:isActiveSelectedPerk(name)
	return self.player and self.player:isAlive() 
			and self.selectedStartPerk and settings.LEVEL_PERKS[self.selectedStartPerk][1] == name
			and self:isActivePerk()
end

function GameManager:isActivePerk()
	return pm:isActive()
end

function GameManager:addSniperLine(orientation, a1, a2, b, dir, time)
	local tileW = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local tileH = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16
	
    local orient = orientation
    if orient == "h" then orient = "horizontal" end
    if orient == "v" then orient = "vertical" end

    local a1n = tonumber(a1)
    local a2n = tonumber(a2)
    local bn  = tonumber(b)
    local timen = tonumber(time) or 0.8
    local dirn = (dir == -1) and -1 or 1

    if orient == "horizontal" then
        local col1 = a1n
        local col2 = a2n
        local row  = bn

        local x1 = (col1 - 0.5) * tileW
        local x2 = (col2 - 0.5) * tileW
        local y  = (row  - 0.5) * tileH

        return slm.add(x1, x2, y, "horizontal", dirn, timen, self)
    else
        local row1 = a1n
        local row2 = a2n
        local col  = bn

        local y1 = (row1 - 0.5) * tileH
        local y2 = (row2 - 0.5) * tileH
        local x  = (col  - 0.5) * tileW

        return slm.add(y1, y2, x, "vertical", dirn, timen, self)
    end
end

function GameManager:openDoors(a, b, instantly)
	if a > 0 then
		for k = a, b do
			self:openDoor(k, instantly)
		end
	else
		for k = #self.doors + a + 1, #self.doors + b + 1 do
			self:openDoor(k, instantly)
		end
	end
end

function GameManager:closeDoors(a, b, instantly)
	if a > 0 then
		for k = a, b do
			self:closeDoor(k, instantly)
		end
	else
		for k = #self.doors + a + 1, #self.doors + b + 1 do
			self:closeDoor(k, instantly)
		end
	end
end

function GameManager:rememberGlasses()
    self.params.rememberedGlasses = self.params.rememberedGlasses or {}
	for _, g in ipairs(self.glasses) do
		if g.broken then
			self.params.rememberedGlasses[g.initRow .. "_" .. g.initCol] = true
		end
	end
end

function GameManager:rememberCorpses()
    self.params.rememberedCorpses = {}
	for _, c in ipairs(cm.corpses) do
		local cnew = {
			name = c.name,
			x = c.body:getX(),
			y = c.body:getY(),
			angle = c.angle - math.pi / 2
		}
		table.insert(self.params.rememberedCorpses, cnew)
	end
end

function GameManager:loadRememberCorpses()
	if self.params.rememberedCorpses then
		for _, c in ipairs(self.params.rememberedCorpses) do
			cm:create(self.params.world, c.name, c.x, c.y, c.angle, true)
		end
	end
end

function GameManager:rememberWeapons()
    self.params.rememberedWeapons = {}
	for _, weapon in ipairs(wm.droppedWeapons) do
		if not weapon.isThrown and weapon.dropX and weapon.dropY then
			local w = {
				name = weapon.name,
				ammo = weapon.ammo,
				dropX = weapon.dropX,
				dropY = weapon.dropY
			}
			table.insert(self.params.rememberedWeapons, w)
		end
    end
end

function GameManager:loadRememberWeapons()
	if self.params.rememberedWeapons then
		for _, weapon in ipairs(self.params.rememberedWeapons) do
			local w = wm:createWeapon(weapon.name)
			w.ammo = weapon.ammo
			w:drop(weapon.dropX, weapon.dropY, nil, nil, true)
		end
	end
end

function GameManager:rememberLayout()
	self:rememberGlasses()
	self:rememberCorpses()
	self:rememberWeapons()
end

function GameManager:loadRememberLayout()
	self:loadRememberCorpses()
	self:loadRememberWeapons()
end

function GameManager:countAliveEnemies(enemies, withWeapon)
	local alive = 0
	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() and (not withWeapon or enemy.weapon) then
			alive = alive + 1
		end
	end
	return alive
end

function GameManager:getBoss(tag, hp)
	params = {}
	
	params.hp = hp
	params.name = self:getGlobal("boss_" .. tag)
	params.color = tm:getCharColor(tag)
	
	return params
end

function GameManager:createObject(name, row, col, rotation, closeOffsets)
	local opts = {}
	opts.closeOffsets = closeOffsets
	
	local object = self.om:create(name, row, col, rotation, opts)
	
    return object
end

function GameManager:createRectangleCollider(row, col, w, h, collision_class, tileSize)
    local ts = tileSize or 16
    local w = w or 1
    local h = h or 1
    local cx = (col - 0.5 - w / 2) * ts
    local cy = (row - 0.5 - h / 2) * ts
	
	local collider = self.params.world:newRectangleCollider(cx, cy, w * ts, h * ts)
	collider:setType("static")
	collider:setCollisionClass(collision_class)
	
	return collider
end

function GameManager:createCircleCollider(row, col, radius, collision_class, tileSize)
    local ts = tileSize or 16
    local r = (radius or 0) * ts
    local cx = (col - 0.5) * ts
    local cy = (row - 0.5) * ts
	
	local collider = self.params.world:newCircleCollider(cx, cy, r)
	collider:setType("static")
    collider:setCollisionClass(collision_class)
	
	return collider
end

function GameManager:drawObjects(camera, layer, slow)
	camera:attach()
	
	self.om:draw(layer, slow)
	
	camera:detach()
end

function GameManager:createCorpse(name, r, c, angle, inplace, speed, inCoords)
	local width = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	local height = self.tileset and self.tileset.tileHeight or self.spriteset and self.spriteset.tileHeight or 16
	
	local x = inCoords and r or c * width
	local y = inCoords and c or r * height
	
	return cm:create(self.params.world, name, x, y, math.rad(angle) - math.pi / 2, inplace, speed, true)
end

function GameManager:showBossKillScreen(wait, t)
	self.bossKillScreen = true
	
	self:attachLines(0)
	
	self:removeBullets()
	
	if self.boss and self.boss:isAlive() and self.player and self.player:isAlive() then
		self.boss:stopMoving()
		self.player:stopMoving()
	end
	
	self:shakeCamera(0.75, t or 2.5)
	wait(t or 2.5)
	
	self:setState("scene")
	
	self.bossKillScreen = false
end

function GameManager:drawDroppedWeapons(camera, thrown, slow)
	wm:drawDroppedWeapons(camera, thrown, slow, self.camX, self.camY, self.screenW, self.screenH, self.zoom, self.buffer)
end

function GameManager:loadButtons()
	for _, button in ipairs(self.buttons) do
		if button.gm == self then
			local params = button.params
			local btn = self.dress:Button(unpack(params))
			
			if Gamestate.current() ~= self then
				btn.hit = false
			end
			
			if btn.hit and not self.leaving and not suit.click_consumed then
				self.dress.click_consumed = true
				if button.switchable then
					for _, btn in ipairs(self.buttons) do
						if btn.switchable then
							btn.params[2].switched = false
						end
					end
					
					params[2].switched = true
				elseif not button.silent then
					self:playSound("uis/button")
				end
				
				button.action()
			end
		end
	end
end

function GameManager:loadLabels()
	local prevFont = love.graphics.getFont()
	
	for _, label in ipairs(self.labels) do
		if label.gm == self then
			if label.font then
				love.graphics.setFont(self.params.fonts[label.font])
			end
			self.dress:Label(unpack(label.params))
		end
	end
	
	love.graphics.setFont(prevFont)
end

function GameManager:addBox(x, y, w, h)
	table.insert(self.boxes, {x = x, y = y, w = w, h = h})
end

function GameManager:drawBoxes()
	love.graphics.setColor(self.fill)
	
	for _, box in ipairs(self.boxes) do
		love.graphics.rectangle("fill", box.x, box.y, box.w, box.h, self.dress.theme.cornerRadius)
	end
	
	love.graphics.setColor(1, 1, 1)
end

function GameManager:switchToConfirmMenu(caption, yesFunc, noFunc)
	if not self.isStartFading then
		if not self.params.camera.fading then
			self.params.confirmPrevState = self
			self.params.confirmCaption = caption

			local function wrapCallback(orig, result)
				return function(...)
					self.params.confirmResult = result
					if type(orig) == "function" then
						return orig(...)
					end
				end
			end

			self.params.confirmYesFunc = wrapCallback(yesFunc, "yes")
			self.params.confirmNoFunc = wrapCallback(noFunc or function() Gamestate.pop() end, "no")

			return Gamestate.push(self.params.gamestates.confirm_menu, self.params)
		end
	end
end

function GameManager:checkDistance(entity1, entity2, dist)
	return (entity1.x - entity2.x) ^ 2 + (entity1.y - entity2.y) ^ 2 <= dist ^ 2
end

function GameManager:drawPathmap(camera)
    if not self.pathMap then return end

    camera:attach()

    local tw, th = self.tileWidth or 16, self.tileHeight or 16

    local prevFont = love.graphics.getFont()
    love.graphics.setFont(self.params.fonts.pixel12)

    local circleColorFill = {1, 1, 0, 0.2}
    local circleColorStroke = {1, 1, 0, 0.2}
    local lineColor = {1, 1, 0, 0.2}
    local lineWidth = 4 / settings.ZOOM

    local prevLineWidth = love.graphics.getLineWidth()
    love.graphics.setLineWidth(lineWidth)

    for r = 1, #self.pathMap do
        for c = 1, #self.pathMap[1] do
            local cell = self.pathMap[r][c]
            if cell then
				local baseX = (c - 1) * tw
				local baseY = (r - 1) * th

				local cx, cy = baseX + tw * 0.5, baseY + th * 0.5
				cx, cy = self:limitBounds(cx, cy, tw, th)

				local radius = math.max(2, math.min(tw, th) * 0.1)

				local line = false

				love.graphics.setColor(lineColor)
				if cell.up and self.pathMap[r - 1] and self.pathMap[r - 1][c] and self.pathMap[r - 1][c].down then
					local nx, ny = cx, cy - th
					nx, ny = self:limitBounds(nx, ny, tw, th)
					love.graphics.line(cx, cy, nx, ny)
					line = true
				end
				
				if cell.down and self.pathMap[r + 1] and self.pathMap[r + 1][c] and self.pathMap[r + 1][c].up then
					local nx, ny = cx, cy + th
					nx, ny = self:limitBounds(nx, ny, tw, th)
					love.graphics.line(cx, cy, nx, ny)
					line = true
				end
				
				if cell.left and self.pathMap[r] and self.pathMap[r][c - 1] and self.pathMap[r][c - 1].right then
					local nx, ny = cx - tw, cy
					nx, ny = self:limitBounds(nx, ny, tw, th)
					love.graphics.line(cx, cy, nx, ny)
					line = true
				end
				
				if cell.right and self.pathMap[r] and self.pathMap[r][c + 1] and self.pathMap[r][c + 1].left then
					local nx, ny = cx + tw, cy
					nx, ny = self:limitBounds(nx, ny, tw, th)
					love.graphics.line(cx, cy, nx, ny)
					line = true
				end
				
				if line then
					love.graphics.setColor(circleColorFill)
					love.graphics.circle("fill", cx, cy, radius)
					love.graphics.setColor(circleColorStroke)
					love.graphics.circle("line", cx, cy, radius)
				end
			end
        end
    end

    love.graphics.setLineWidth(prevLineWidth)
    love.graphics.setFont(prevFont)
    love.graphics.setColor(1, 1, 1)

    camera:detach()
end

function GameManager:limitBounds(cx, cy, tw, th)
	local padding = 8
	
	local col = math.floor(cx / tw) + 1
	local row = math.floor(cy / th) + 1

	local cell = self.pathMap[row] and self.pathMap[row][col]
	if not cell then return cx, cy end

	local left = (col - 1) * tw
	local right = col * tw
	local top = (row - 1) * th
	local bottom = row * th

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

function GameManager:toCoords(r, c)
	local cell = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	
	if r and c then
		return (c - 0.5) * cell, (r - 0.5) * cell
	elseif r then
		return (r - 0.5) * cell
	end
end

function GameManager:toCell(x, y)
	local cell = self.tileset and self.tileset.tileWidth or self.spriteset and self.spriteset.tileWidth or 16
	
	if x and y then
		return math.ceil(y / cell), math.ceil(x / cell)
	elseif x then
		return math.ceil(x / cell)
	end
end

function GameManager:toCellSnap(x, y)
    local tile = (self.tileset and self.tileset.tileWidth) or (self.spriteset and self.spriteset.tileWidth) or 16
	
    local col = math.floor(x / tile + 0.5) + 1
    local row = math.floor(y / tile + 0.5) + 1
	
    return row, col
end

function GameManager:isStairsCell(row, col)
	for _, layer in ipairs(self.downLayers) do
		if layer:isStairsCell(row, col) then
			return true
		end
	end
	return false
end

function GameManager:loadSkipLabel()
	if self.state == "scene" and self.identity ~= "level_completed" then
		local text = tm.upper(string.format(tostring(self:getGlobal("skip")), options.controls.skip))
		local font = self.params.fonts.pixel16

		self.dress:Label(
			text,
			{
				align = "center",
				font = font,
				color = {
					normal = {
						fg = {0.5, 0.5, 0.5, self.skipAlpha or 0}
					}
				},
			},
			0, 0, self.screenW, 96
		)
	end
end

function GameManager:loadStats()
    if self.identity ~= "level_completed" then return end
	
	local stats = scm:getStats(self.params.lastLevel)
	
	if not stats or #stats == 0 then return end

	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local mv, mh = 125, 300
	local wh, wp = 60, 10
	local lh = 4

	local startY = mv

	for i, st in ipairs(stats) do
		local key = st[1]
		local val = st[2] or 0
		local y = startY + (i - 1) * (wh + wp + lh)

		self.dress:Label(
			self:getGlobal(key),
			{ align = "left" },
			mh,
			y,
			(cx - mh) * 2,
			wh
		)

		self.dress:Label(
			tostring(val),
			{ align = "right" },
			mh,
			y,
			(cx - mh) * 2,
			wh
		)
	end
end

function GameManager:drawStats()
    if self.identity ~= "level_completed" then return end

    local grade = scm:getGrade(self.params.lastLevel)

    if not grade then return end
	
	local hasUnlocks = self:drawUnlocks()

    local layers = {
        {4, {0, 0, 0}},
    }
	
    local fillColor = settings.GRADE_COLORS[grade] or {1, 1, 1}

    local cx = hasUnlocks and self.screenW - 380 or self.screenW * 0.5
    local cy = self.screenH - 215

    local circleRadius = 72
    local outerOutlinePad = 4 * settings.ZOOM
    local innerStroke = 2 * settings.ZOOM
	
	local font = self.params.fonts.pixel64

    local prevLine = love.graphics.getLineWidth()
    local prevFont = love.graphics.getFont()

    love.graphics.setLineWidth(outerOutlinePad)
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("line", cx, cy, circleRadius)

    love.graphics.setLineWidth(innerStroke)
    love.graphics.setColor(fillColor[1], fillColor[2], fillColor[3], 1)
    love.graphics.circle("line", cx, cy, circleRadius)

    local prevFont = love.graphics.getFont()
	love.graphics.setFont(font)
	
    local textW = font:getWidth(grade)
    local textH = font:getHeight()

    local tx = cx - textW * 0.5 + 4
    local ty = cy - textH * 0.5 + 4
	
    love.graphics.setColor(fillColor[1], fillColor[2], fillColor[3], 1)

    hf.drawLayeredOutlineText(grade, tx, ty, layers)
	
    love.graphics.setColor(1, 1, 1)
    love.graphics.setLineWidth(prevLine)
    love.graphics.setFont(prevFont)
end

function GameManager:getLowerText()
	return self.lowerText
end

function GameManager:drawHud()
	self.hud:draw()
end

function GameManager:updateSkipAlpha(force)
	if not force and 
			(self.skipAlpha and self.skipAlpha ~= 0 and self.skipAlpha ~= 1 
			or not self.skipDelay or self.leaving) then return end
	
	self.skipAlpha = self.skipAlpha or 0
	
	if self._skipTweenHandle then
		self.timer:cancel(self._skipTweenHandle)
	end
	if self._skipAfterHandle then
		self.timer:cancel(self._skipAfterHandle)
	end
	
	if self.skipAlpha == 1 then
		self._skipAfterHandle = self.timer:after(2, function()
			self._skipTweenHandle = self.timer:tween(0.5, self, {skipAlpha = 0}, "in-out-quad", function()
				self.skipAlpha = 0
			end)
		end)
	else
		self._skipTweenHandle = self.timer:tween(0.5, self, {skipAlpha = 1}, "in-out-quad", function()
			self.skipAlpha = 1
			self._skipAfterHandle = self.timer:after(2, function()
				self._skipTweenHandle = self.timer:tween(0.5, self, {skipAlpha = 0}, "in-out-quad", function()
					self.skipAlpha = 0
				end)
			end)
		end)
	end
end

function GameManager:setCellOpened(r, c, opened)
    if not self.pathMap then return false end
    local rows, cols = #self.pathMap, #self.pathMap[1]
    if r < 1 or r > rows or c < 1 or c > cols then return false end

    local neigh = {
        {r, c + 1},
        {r, c - 1},
        {r + 1, c},
        {r - 1, c},
    }

    for _, n in ipairs(neigh) do
        local nr, nc = n[1], n[2]
        if nr >= 1 and nr <= rows and nc >= 1 and nc <= cols then
            self:setConnectionBetweenTiles(r, c, nr, nc, opened)
        end
    end
end

function GameManager:createHole(r, c, w, h, opts)
	local function rectOverlapRect(ax, ay, aw, ah, bx, by, bw, bh)
		if ax + aw <= bx then return false end
		if bx + bw <= ax then return false end
		if ay + ah <= by then return false end
		if by + bh <= ay then return false end
		return true
	end
	
	local function circleOverlapRect(cx, cy, rad, rx, ry, rw, rh)
		local nearestX = math.max(rx, math.min(cx, rx + rw))
		local nearestY = math.max(ry, math.min(cy, ry + rh))
		local dx = cx - nearestX
		local dy = cy - nearestY
		return (dx * dx + dy * dy) <= (rad * rad)
	end
	
	local function pointOverlapRect(px, py, rx, ry, rw, rh)
		if px <= rx then return false end
		if px >= rx + rw then return false end
		if py <= ry then return false end
		if py >= ry + rh then return false end
		return true
	end

	local function killEntities(x, y, w, h, hole)
		if self.player and self.player:isAlive() and not self.player.isFalling and (settings.GOD_MODE == 0 or settings.GOD_MODE == 2) then
			if circleOverlapRect(self.player.x, self.player.y, settings.PLAYER_HITBOX_RADIUS, x, y, w, h) then
				cm:create(
					self.player.collider.world, "players/" .. self.player.number, 
					self.player.x, self.player.y, 
					self.player.rotation + math.pi / 2,
					true
				)
				
				self.player:remove()
			end
		end
		
		for _, obj in ipairs(self.om.objects) do
			if obj.name == "weaponBox" and not obj.destroyed then
				local collider = obj.colliders[1]
				local colX, colY, colW, colH = collider:getX(), collider:getY(), collider.width, collider.height
				
				if rectOverlapRect(colX - colW / 2, colY - colH / 2, colW, colH, x, y, w, h) then
					obj:destroy()
				end
			end
		end
		
		if hole then
			for _, weapon in ipairs(wm.droppedWeapons) do
				if weapon.dropX and weapon.dropY and pointOverlapRect(weapon.dropX, weapon.dropY, x, y, w, h) then			
					weapon:undrop()
				end
			end
		end
	end

	local function doCreateHole(r, c, w, h, hole, instant, isDashable, warnSize)
		if not self.pathMap then return nil end
		local rows, cols = #self.pathMap, #self.pathMap[1]
		if r < 1 or c < 1 or (r + h - 1) > rows or (c + w - 1) > cols then return nil end

		local tileW = (self.tileset and self.tileset.tileWidth) or (self.spriteset and self.spriteset.tileWidth) or 16
		local tileH = (self.tileset and self.tileset.tileHeight) or (self.spriteset and self.spriteset.tileHeight) or 16
		
		if hole then
			for rr = r, r + h - 1 do
				for cc = c, c + w - 1 do
					self:setCellOpened(rr, cc, false)
				end
			end
			
			if self.holeLayer and self.holeData then
				for dr = 0, h - 1 do
					for dc = 0, w - 1 do
						local tr = r + dr
						local tc = c + dc
							
						if self.holeLayer and self.holeLayer.mapData and
								self.holeLayer.mapData[tr] and self.holeLayer.mapData[tr][tc] then
							
							self.holeLayer:setHole(tr, tc)
						end
					end
				end
			end
			
			local collider = nil
			
			local pad = 0.6
			local colR = r - 1 + pad
			local colC = c - 1 + pad
			local colW = w - pad * 2
			local colH = h - pad * 2
			
			collider = self.params.world:newRectangleCollider(colC * tileW, colR * tileH, colW * tileW, colH * tileH)
			collider:setType("static")
			collider:setCollisionClass("Hole")
			collider.r = colR
			collider.c = coLC
			collider.width = colW * tileW
			collider.height = colH * tileH
			collider.corpseCheck = false
			collider.isDashable = isDashable
			
			self.holes = self.holes or {}
			table.insert(self.holes, { collider = collider })
		end
		
		if not instant then
			if options.video.shake == 1 then
				self.params.camera:shake(opts and opts.cameraShake or 12, 0.75, options.video.fps == 0 and 60 or options.video.fps)
			end
			
			am:play("assets/sfx/sounds/entities/crane_smash.ogg")
		end
		
		local x = ((warnSize and warnSize.c or c) - 1) * tileW
		local y = ((warnSize and warnSize.r or r) - 1) * tileH

		killEntities(x, y, (warnSize and warnSize.w or w) * tileW, (warnSize and warnSize.h or h) * tileH, hole)
		
		return collider
	end

    opts = opts or {}
    local warnDuration = opts.warnDuration or 0.5
    local blinkInterval = opts.blinkInterval or 0.04
    local instant = opts.instant or false
	local warnSize = opts.warnSize or {r = r, c = c, w = w, h = h}
	local isDashable = opts.isDashable or false
	local makeHole = true
	if opts.makeHole == false then
		makeHole = false
	end
	
    if instant or warnDuration == 0 then
        return doCreateHole(r, c, w, h, makeHole, instant, isDashable, warnSize)
    end

    local warning = { r = warnSize.r, c = warnSize.c, w = warnSize.w, h = warnSize.h, visible = true, _cancelled = false, _handles = {} }
    table.insert(self.holeWarnings, warning)

    local blinkHandle = self.holeTimer:every(blinkInterval, function()
        warning.visible = not warning.visible
    end)

    local finalHandle = self.holeTimer:during(warnDuration, function()
		if warning._cancelled and not warning._wasCancelled then
			warning._wasCancelled = true
			
			for idx, v in ipairs(self.holeWarnings) do
				if v == warning then
					table.remove(self.holeWarnings, idx)
					break
				end
			end
			
			warning._handles.final = self.holeTimer:after(0.25, function()
				if blinkHandle then
					self.holeTimer:cancel(blinkHandle)
				end
				
				warning.visible = false
				doCreateHole(r, c, w, h, makeHole, instant, isDashable, warnSize)
			end)
			
			return
		end
	end, function()
		if not warning._cancelled then
			if blinkHandle then
				self.holeTimer:cancel(blinkHandle)
			end
			
			for idx, v in ipairs(self.holeWarnings) do
				if v == warning then
					table.remove(self.holeWarnings, idx)
					break
				end
			end
			
			warning.visible = false
			doCreateHole(r, c, w, h, makeHole, instant, isDashable, warnSize)
		end
		
        warning._cancelled = true
    end)

    warning._handles.blink = blinkHandle
    warning._handles.final = finalHandle

    return finalHandle
end

function GameManager:clearHoleWarnings()
    if not self.holeWarnings then return end
    for _, warning in ipairs(self.holeWarnings) do
        warning._cancelled = true
        if warning._handles and warning._handles.blink then
            pcall(function() self.holeTimer:cancel(warning._handles.blink) end)
        end
        if warning._handles and warning._handles.final then
            pcall(function() self.holeTimer:cancel(warning._handles.final) end)
        end
    end
    self.holeWarnings = {}
end

function GameManager:drawHoleWarnings()
    if not self.holeWarnings or #self.holeWarnings == 0 then return end
    local tileW = (self.tileset and self.tileset.tileWidth) or (self.spriteset and self.spriteset.tileWidth) or 16
    local tileH = (self.tileset and self.tileset.tileHeight) or (self.spriteset and self.spriteset.tileHeight) or 16
    local prevR, prevG, prevB, prevA = love.graphics.getColor()
    for _, w in ipairs(self.holeWarnings) do
        if w.visible then
            local x = (w.c - 1) * tileW
            local y = (w.r - 1) * tileH
            love.graphics.setColor(1, 0, 0, 0.45)
            love.graphics.rectangle("fill", x, y, w.w * tileW, w.h * tileH)
            love.graphics.setColor(1, 0, 0, 0.8)
            love.graphics.rectangle("line", x + 0.5, y + 0.5, w.w * tileW - 1, w.h * tileH - 1)
        end
    end
    love.graphics.setColor(prevR, prevG, prevB, prevA)
end

function GameManager:setHoleData(data)
    self.holeData = data
end

function GameManager:getHoleData(r, c)
	if not self.holeLayer or not self.holeLayer.mapData then return nil end
	local map = self.holeLayer.mapHoles or {}
	if not map[r] or not map[r][c] or not map[r][c] then return nil end

	local up    = map[r - 1] and map[r - 1][c] and map[r - 1][c]
	local down  = map[r + 1] and map[r + 1][c] and map[r + 1][c]
	local left  = map[r]     and map[r][c - 1] and map[r][c - 1]
	local right = map[r]     and map[r][c + 1] and map[r][c + 1]
	
	local size = 3
	local mid = 2
	
	local pr, pc

	if up and down then
		pr = mid
	elseif up then
		pr = size
	elseif down then
		pr = 1
	else
		pr = mid
	end

	if left and right then
		pc = mid
	elseif left then
		pc = size
	elseif right then
		pc = 1
	else
		pc = mid
	end

	local idx = (pr - 1) * size + pc
	local tile = self.holeData[idx]
	if tile and type(tile) == "table" then
		return tile[1], tile[2]
	end

	return nil
end

function GameManager:safeFastCameraFade(wait)
	if not self.player or not self.player:isAlive() or self.player.isFalling then
		return true
	end
	
	self:fadeCamera("in", 0.2, wait, true)
	wait(0.1)
	
	if not self.player or not self.player:isAlive() or self.player.isFalling then
		self:fadeCamera("out", 0, nil, true)
		return true
	end
	
	return false
end

function GameManager:loadUi()
	self:loadSkipLabel()
	self:loadButtons()
	self:loadLabels()
	self:loadOptions()
	self:loadStats()
end

function GameManager:drawMainCaption()
	if self.identity == "main_menu" then
		local isAllS = (sm:get("level_01_grade") == "S" and sm:get("level_02_grade") == "S" and sm:get("level_03_grade") == "S")

		local textToShow = "ONCE MORE"
		local textColor = {1, 1, 1}

		if isAllS then
			textToShow = "NOOO MORE"
			textColor = settings.GRADE_COLORS["S"]
		end

		local font = self.params.fonts.pixel96

		local centerX = self.screenW * 0.5
		local titleY = 190
		
		local textW = font:getWidth(textToShow)
		local textH = font:getHeight()

		local pivotX = centerX
		local pivotY = titleY

		love.graphics.push()

		love.graphics.translate(pivotX, pivotY)
		love.graphics.scale(self._titleScale or 1, self._titleScale or 1)

		local drawX = -textW * 0.5
		local drawY = -textH * 0.5
		
		love.graphics.setColor(textColor)
		
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(font)
		
		love.graphics.print(textToShow, drawX, drawY)
		
		love.graphics.setFont(prevFont)

		love.graphics.setColor(1, 1, 1)
		
		love.graphics.pop()
	end
end

function GameManager:getTimeRate(tag)
	local timeDelay = self.timeDelay or 1
	local slowScale = self.slow and self.slow:getDelay() or 1
	local slowRate = 1 - (math.max(slowScale - self.slow.minDelay, 0) / (1 - self.slow.minDelay))
	
	if not tag then
		if timeDelay == 0 then
			return 1
		end
		return slowRate
	end
	
	if tag == "hud_weapon" then
		if timeDelay == 0 then	
			return (self.identity == "level_02_03" or self.identity == "level_03_01") and 1 or 0
		end
		return 0
	end
	
	if tag == "hud_counts" then
		return 1 - timeDelay	
	end
	
	if tag == "dropped_weapons" then
		if timeDelay == 0 then
			return self.identity == "level_01_01" and 0 or 1
		end
		return slowRate
	end
	
	if tag == "thrown_weapons" then
		return 0
	end
	
	if tag == "enemies" then
		return 1 - timeDelay
	end
end

function GameManager:drawUnlocks()
    if self.identity ~= "level_completed" then return false end
	
	local lvl = self.params.lastLevel
	
	if not lvl or sm:get("level_" .. string.format("%02d", lvl + 1) .. "_grade", "") ~= "" then return false end
	
	local padX, padY = 303, 230
	local barPadX = 350
	local newY = 75
	local gap = 80
	local scale = 3
	
	local drawX = padX
	local drawY = self.screenH - padY
	
	local wid
	for i, w in ipairs(settings.LEVEL_WEAPONS) do
		if w[2] == lvl then
			wid = i
			break
		end
	end
	
	if wid then
		local b, wx, wy = self:drawWeaponIcon(wid, drawX, drawY, { alignh = "start" })
		self:drawNewText(wx, wy + newY)
		drawX = drawX + b.width * 3 + gap
	end
	
	if (lvl == 2 or lvl % 2 ~= 0) and lvl ~= 1 then
		local pid
		for i, p in ipairs(settings.LEVEL_PERKS) do
			if p[2] == lvl then
				pid = i
				break
			end
		end
		
		if pid then
			local b, px, py = self:drawPerkIcon(pid, drawX, drawY, { alignh = "start" })
			self:drawNewText(px, py + newY)
			drawX = drawX + b.width * 3 + gap
		end
	end
	
	if lvl % 2 == 0 or lvl == 1 then
		local sx, sy = hud:drawSlow(true, drawX, drawY)
		self:drawNewText(sx, sy + newY)
	end
	
	return true
end

function GameManager:setWarningText(tag)
	self.warningText = self:getGlobal(tag)
	self:playSound("other/warning")
	
	if self._warningRemove then
		self.warningTimer:cancel(self._warningRemove)
	end
	
	self._warningRemove = self.warningTimer:after(1.75, function()
		self.warningText = nil
	end)
end

function GameManager:getWarningText()
	return self.warningText ~= nil and tostring(self.warningText) or nil
end

return GameManager