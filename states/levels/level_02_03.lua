local Timer = require "libraries.hump.timer"

local GameManager = require "classes.managers.gamemanager"
local pm = require "classes.managers.perkmanager"
local sm = require "classes.managers.savemanager"
local scm = require "classes.managers.scoremanager"
local wm = require "classes.managers.weaponmanager"

local Crane = require "classes.entities.crane"

local settings = require "config.settings"
local options = require "config.options"

local level = GameManager:new("level")

function level:load()
	self:setNextState("scene_02_01")
	self:setMusicContinue(false)
	self:setIdentity("level_02_03")
	self.wasTutorial = nil
end

function level:script()
	self:setBlockSkipping(true)
	self:setDayTime(false)
	self:setLevelComplete(true)

	self:createLayout()
	
	if sm:get("level") > 2 then
		self.wasTutorial = true
	end
	
	self:createPlayer(2.5, 5)
	self.player:setPosition(10.5, 26.5)
	self.player.rotation = math.pi
	
	self:lockCamera(10, 26)

	if self:isStartScene() then
		self:setState("scene")
		
		self:setWeaponToPlayer()
	else
		self:setState("level")
	end
	
	self.boss = self:createEnemy(2, -2, 26.5, {
		{"walk", -2, 26.5},
		{"stay", -1},
	}):setFrozen(true):setKilling(false)
	
	self.crane = Crane:new(-2, 26.5, {gm = self, offsetRow = -3.5})
	
	self:addBlackFog(1, 3, 3, 3)
	self:addBlackFog(1, 6, 3, 3)
	self:addBlackFog(16, 43, 3, 3)
	self:addBlackFog(16, 46, 3, 3)

	self:setExitArrow(17.5, 48)
	self:setExitCollider(16.5, 44.5, 3, 1.5)
	
	self.firstTutorialHole = nil
	self.selectedStartPerk = self.wasTutorial and 1 or nil
	
	if self:isStartScene() then
		self:setGlobalTimer(function(wait) self:loadScene1(wait) end)
	else
		self:setGlobalTimer(function(wait) self:loadShortScene1(wait) end)
	end
end

function level:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function level:update(dt)
	self.cantShootPlayer = false
	self.cantDropWeapon = false
	self.cantMovePlayer = false
	self.timeDelay = 1
	
	if self.player and self.player:isAlive() then
		if not self.wasTutorial and self.firstTutorialHole then
			if #self.holeWarnings ~= 0 then
				self.cantShootPlayer = true
				self.cantDropWeapon = true
				self.cantMovePlayer = true
				self.timeDelay = 0
			else
				self.firstTutorialHole = false
			end
		end
		
		if not self.wasTutorial and self.state == "level" then
			self.cantMovePlayer = true
		end
		
		if self:getProgress() < 4 and self._wavePhase == 4 and #self.holeWarnings == 0
				and #self.enemies == 1 and not self:hasBullets("Enemy") then
			
			self:setProgress(4)
		
			self:setGlobalTimer(function(wait) self:loadScene2(wait) end)
		end
	end
	
	self:defaultUpdate(dt)
	
	if self.player and self.player:isAlive() 
			and self.state == "level" and self.boss and self.boss:isAlive() then
			
		local dx = self.player.x - self.boss.x
		local dy = self.player.y - self.boss.y
		self.boss.rotation = math.atan2(dy, dx) + math.pi / 2
	end
end

function level:draw()
	self:defaultDraw()
end

function level:mousepressed(x, y, button)
	if button == 3 then
		local mx, my = self.params.camera:toWorldCoords(x, y)
		self.crane:attack({x = mx, y = my})
	end

	self:defaultMousepressed(x, y, button)
end

function level:keypressed(key, scancode)
	if not self.wasTutorial and self:getHint() == "hint_perk" and key == options.controls.perk then
		self:setHint()
		self:goHintProgress()
		
		self.wasTutorial = true
		self.firstTutorialHole = false
		
		if self.holeWarnings and self.holeWarnings[1] then
			self.holeWarnings[1]._cancelled = true
		end
	end

	if not self.isStartFading and self.state == "scene" 
			and key == options.controls.skip and self:isStartScene() then
		
		self:goProgress()
	
		self:setGlobalTimer(function(wait) self:skipScene1(wait) end)
	end
	
	if not self.isStartFading and self.state == "scene"
			and key == options.controls.skip and self:getProgress() >= 5 and not self.skippingScene then

		self:goProgress()
		
		self:setGlobalTimer(function(wait) self:skipScene2(wait) end)
	end
	
	self:defaultKeypressed(key, scancode)
end

function level:mousereleased(x, y, button)
	self:defaultMousereleased(x, y, button)
end

function level:keyreleased(key)
	self:defaultKeyreleased(key)
end

function level:leave()
	self:setProgress(math.min(self:getProgress(), 2))
	
	self:defaultLeave()
end

function level:loadScene1(wait)
	self:attachLines(0)
	
	wait(1)
	
	local rows = { 2,  4,  6,  8, 10, 12, 14, 16}
	local cols = {19, 19, 19, 19, 19, 19, 19, 19}
	self._madeHoleRows = false
	self:sweepColsOnRow(rows, cols, 1, {
		continueCallback = function()
			self._madeHoleRows = true
		end
	})
	wait(function() return self._madeHoleRows end)
	
	local rows = {16, 14, 12, 10,  8,  6,  4,  2}
	local cols = {31, 31, 31, 31, 31, 31, 31, 31}
	self._madeHoleRows = false
	self:sweepColsOnRow(rows, cols, 1, {
		continueCallback = function()
			self._madeHoleRows = true
		end
	})
	wait(function() return self._madeHoleRows end)
	
	wait(2)
	
	self:makeAttackOnLevel0203()
	
	self:setState("level")
	self:detachLines(0.5)
	self.player.isAiming = false
	
	self:loadSceneEnd(wait)
	
	self:goProgress()
end

function level:loadShortScene1(wait)
	local rows = { 2,  4,  6,  8, 10, 12, 14, 16}
	local cols = {19, 19, 19, 19, 19, 19, 19, 19}
	self._madeHoleRows = false
	self:sweepColsOnRow(rows, cols, 1, {
		instant = true,
	})
	
	local rows = {16, 14, 12, 10,  8,  6,  4,  2}
	local cols = {31, 31, 31, 31, 31, 31, 31, 31}
	self:sweepColsOnRow(rows, cols, 1, {
		instant = true,
	})
	
	self:makeAttackOnLevel0203()
	
	self:loadShortSceneEnd(wait)
end

function level:skipScene1(wait)
	self:skipSceneStart(wait)
	
	for _, hole in ipairs(self.holes) do
		if hole.collider and not hole.collider:isDestroyed() then
			hole.collider:destroy()
		end
	end
	
	if self._sweepColsTimer then
		self.timer:cancel(self._sweepColsTimer)
	end
	
	local rows = { 2,  4,  6,  8, 10, 12, 14, 16}
	local cols = {19, 19, 19, 19, 19, 19, 19, 19}
	self._madeHoleRows = false
	self:sweepColsOnRow(rows, cols, 1, {
		instant = true,
	})
	
	local rows = {16, 14, 12, 10,  8,  6,  4,  2}
	local cols = {31, 31, 31, 31, 31, 31, 31, 31}
	self:sweepColsOnRow(rows, cols, 1, {
		instant = true,
	})
	
	self:setState("level")
	self:detachLines(0)
	
	self:makeAttackOnLevel0203()
	
	self:skipSceneEnd(wait)
end

function level:sweepColsOnRow(rows, cols, idx, opts)
	if idx > #rows then
		if opts and opts.continueCallback then opts.continueCallback() end
		return
	end
	
	local row = rows[idx]
	local col = cols[idx]
	self:createHole(row, col, 4, 4, 
		{ 
			warnDuration = opts and opts.warnDuration or 0, 
			makeHole = opts and opts.makeHole or true, 
			cameraShake = opts and opts.cameraShake or 4,
			instant = opts and opts.instant or false
		}
	)

	self._sweepColsTimer = self.timer:after(opts and opts.instant and 0 or 0.25, function()
		self:sweepColsOnRow(rows, cols, idx + 1, opts)
	end)
end

function level:loadScene2(wait)
	wait(2)
	
	if self:safeFastCameraFade(wait) then return end
	
	self:removeBullets()
	self:setState("scene")
	self:attachLines(0)
	
	self.player:stopMoving()
	self.player:setPosition(5, 48)
	self.player.rotation = math.pi / 4
	
	if not self.player.weapon then
		self:getDroppedWeapon():pick(self.player, true)
	end
	
	self.boss:setPosition(3, 50)
	self.boss.rotation = math.pi * 5 / 4
	
	self:lockCamera(4.5, 47.5)
	
	wait(0.1)
	self:fadeCamera("out", 0.2, wait, true)
	
	self:goProgress()
	
	wait(0.75)
	
	self:createText("level_02_03_03", wait)
	
	wait(0.75)
	
	self.boss:setFrozen(false)
	self.boss:setChecking(false)
	self.boss.exclude = true
	
	self:closeDoor(3, true)
	self:onOpenDoor(4, function()
		if self.blackFogs[4] and self.blackFogs[4].alpha == 1 then
			self:setBlackFogVisible(4, false, 0.25)
		end
	end)
	
	self.player.isAiming = false
	self:setState("level")
	self:detachLines(0.5)
	
	self:loadSceneEnd(wait)
end

function level:skipScene2(wait)
	self:skipSceneStart(wait)

	self.boss:setFrozen(false)
	self.boss:setChecking(false)
	self.boss.exclude = true
	
	self:closeDoor(3, true)
	self:onOpenDoor(4, function()
		if self.blackFogs[4] and self.blackFogs[4].alpha == 1 then
			self:setBlackFogVisible(4, false, 0.25)
		end
	end)

	self.player.isAiming = false
	self:setState("level")
	self:detachLines(0)

	self:skipSceneEnd(wait)
end

function level:makeAttackOnLevel0203()
	local wavesPerGroup      = 5
	local groupsCount        = 3
	
	local initialDelay       = 2.0
	local waveDelay          = 2.0
	local bossAttackInterval = 3.0
	local delayBetweenGroups = 3.0

	local tutOpts = { warnDuration = 3.0, makeHole = false }
	
	local quickOpts = { warnDuration = 0.7, makeHole = false }
	local quickSizeDefault = { w = 4, h = 4 }
	local quickSizePhase3 = { w = 4, h = 8 }

	local strongWarnDuration = 0.7
	local strongWarnDurationPhase3 = 1.0

	local phaseRects = {
		{ r = 2, c = 23, w = 8, h = 18 },
		{ r = 2, c = 25, w = 4, h = 18 },
	}

	local phase3Rects = {
		{ r = 2,  c = 25, w = 4, h = 7 },
		{ r = 14, c = 25, w = 4, h = 7 },
	}

	local spawnOrigins = { {3, 5}, {18, 45}, {3, 8}, {18, 48} }

	local behaviorTargetsLeft = { {5, 17}, {9, 17}, {12, 17}, {16, 17} }
	local behaviorTargetsRight = { {5, 36}, {9, 36}, {12, 36}, {16, 36} }

	self._waveHandles = self._waveHandles or {}
	local handles = self._waveHandles

	self._spawnCounter = 0
	self._wavePhase = 1
	
	if not self.wasTutorial then
		initialDelay = 0.75
	end

	local function cancelAllWaveTimers()
		if handles.bossAttackHandle then pcall(function() self.timer:cancel(handles.bossAttackHandle) end); handles.bossAttackHandle = nil end
		if handles.groupRunnerHandle then pcall(function() self.timer:cancel(handles.groupRunnerHandle) end); handles.groupRunnerHandle = nil end
		if handles.spawnIntervalHandle then pcall(function() self.timer:cancel(handles.spawnIntervalHandle) end); handles.spawnIntervalHandle = nil end

		handles.spawnDone = false
		self._spawnCounter = 0
		self._wavePhase = 1
	end

	local function chooseTopLeftInsideRect(rect, holeW, holeH)
		local minR, minC = rect.r, rect.c
		local maxR = rect.r + rect.h - holeH
		local maxC = rect.c + rect.w - holeW
		if maxR < minR then maxR = minR end
		if maxC < minC then maxC = minC end
		local topR = math.random(minR, maxR)
		local leftC = math.random(minC, maxC)
		return topR, leftC
	end

	local function chooseTopLeftCenteredOnPlayer(rect, holeW, holeH)
		local prow, pcol = self:toCellSnap(self.player.x, self.player.y)
		local desiredTopR = prow - math.floor(holeH / 2)
		local desiredLeftC = pcol - math.floor(holeW / 2)
		local minR, minC = rect.r, rect.c
		local maxR = rect.r + rect.h - holeH
		local maxC = rect.c + rect.w - holeW
		if maxR < minR then maxR = minR end
		if maxC < minC then maxC = minC end
		local topR = math.max(minR, math.min(desiredTopR, maxR))
		local leftC = math.max(minC, math.min(desiredLeftC, maxC))
		return topR, leftC
	end

	local function chooseTopLeftCenterOfRect(rect, holeW, holeH)
		local centerOffsetR = math.floor((rect.h - holeH) / 2)
		local centerOffsetC = math.floor((rect.w - holeW) / 2)
		local topR = rect.r + math.max(0, centerOffsetR)
		local leftC = rect.c + math.max(0, centerOffsetC)

		local R, C = #self.pathMap, #self.pathMap[1]
		topR = math.max(2, math.min(topR, R - holeH))
		leftC = math.max(2, math.min(leftC, C - holeW))
		return topR, leftC
	end

	local function startBossQuickAttacksForPhase(phase, currentGroup, runNextGroupFn)
		if handles.bossAttackHandle then return end

		local attackFn = function()
			if not self.player or not self.player:isAlive() then cancelAllWaveTimers(); return end

			local enemyCount = 0
			if self.enemies then enemyCount = #self.enemies end
			if handles.spawnDone and enemyCount == 1 and self.enemies[1] == self.boss then
				if handles.bossAttackHandle then pcall(function() self.timer:cancel(handles.bossAttackHandle) end); handles.bossAttackHandle = nil end

				if not self.player or not self.player:isAlive() then cancelAllWaveTimers(); return end
				
				local function onStrongDone()
					self.timer:after(delayBetweenGroups, function()
						if not self.player or not self.player:isAlive() then cancelAllWaveTimers(); return end
						if runNextGroupFn then runNextGroupFn() end
					end)
				end
				
				if handles._doStrong then
					handles._doStrong(currentGroup, onStrongDone)
				else
					onStrongDone()
				end
				
				return
			end

			local holeW, holeH = quickSizeDefault.w, quickSizeDefault.h
			local rect, topR, leftC

			if phase == 1 then
				if not self.wasTutorial and self.firstTutorialHole == nil then
					self.firstTutorialHole = true
					self.selectedStartPerk = 1
					pm.cooldown = 0
					scm:reloadMults()
					self:setHint("hint_perk")
				end

				rect = phaseRects[1]
				holeW, holeH = quickSizeDefault.w, quickSizeDefault.h
				topR, leftC = chooseTopLeftCenteredOnPlayer(rect, holeW, holeH)

			elseif phase == 2 then
				rect = phaseRects[2]
				holeW, holeH = quickSizeDefault.w, quickSizeDefault.h
				topR, leftC = chooseTopLeftCenteredOnPlayer(rect, holeW, holeH)

			elseif phase == 3 then
				local px, py = self.player.x, self.player.y
				local bestIdx, bestD2 = nil, nil

				for i = 1, #phase3Rects do
					local rct = phase3Rects[i]
					local tileW = (self.tileset and self.tileset.tileWidth) or 16
					local tileH = (self.tileset and self.tileset.tileHeight) or 16
					local centerC = rct.c + rct.w / 2 - 0.5
					local centerR = rct.r + rct.h / 2 - 0.5
					local centerX = centerC * tileW
					local centerY = centerR * tileH
					local dx = centerX - px
					local dy = centerY - py
					local d2 = dx*dx + dy*dy
					if not bestD2 or d2 < bestD2 then bestD2, bestIdx = d2, i end
				end

				rect = phase3Rects[bestIdx]
				holeW, holeH = quickSizePhase3.w, quickSizePhase3.h
				topR, leftC = chooseTopLeftCenterOfRect(rect, holeW, holeH)
			end

			if not rect then return end

			local R, C = #self.pathMap, #self.pathMap[1]
			topR = math.max(2, math.min(topR, R - holeH))
			leftC = math.max(2, math.min(leftC, C - holeW))

			local opts = (self.firstTutorialHole and not self.wasTutorial) and tutOpts or quickOpts
			
			if phase == 3 then
				opts.warnDuration = strongWarnDurationPhase3
			end
			
			self:createHole(topR, leftC, holeW, holeH, opts)
		end

		handles.bossAttackHandle = self.timer:every(bossAttackInterval, attackFn)
		attackFn()
	end

	local function stopBossQuickAttacks()
		if handles.bossAttackHandle then pcall(function() self.timer:cancel(handles.bossAttackHandle) end); handles.bossAttackHandle = nil end
	end

	local function spawnFromNextOrigin()
		if not self.player or not self.player:isAlive() then return end
		self._spawnCounter = (self._spawnCounter or 0) + 1
		local idx = (self._spawnCounter - 1) % #spawnOrigins + 1
		local origin = spawnOrigins[idx]
		local orow, ocol = origin[1], origin[2]
		local isLeftSide = ocol < 20
		local weapon = "pistol"
		local targetList = isLeftSide and behaviorTargetsLeft or behaviorTargetsRight
		local tIdx = math.random(1, #targetList)
		local pick = targetList[tIdx]
		local turnAngle = isLeftSide and 90 or 270
		local rot = isLeftSide and 180 or 0

		local e = self:createEnemy(1, orow, ocol, {
			{"walk", orow, ocol},
			{"turn", rot},
			{"stay", -1},
		}):setNewWeapon(weapon):setRotation(rot):setRadius(175):setChecking(false):setHoldWeapon(true):setCorpseVelocity(250):setAlwaysShowMark(true)

		e:setOnFindTrigger(function(enemy)
			enemy:setChecking(true)
			enemy.triggerReachedTime = settings.ENEMY_TRIGGER_TIME
			if enemy.weapon then enemy.weapon.cooldown = 2 end
		end)
		
		local seq = {1, 3, 2, 4}
		local curCount = seq[((self._spawnCounter - 1) % 4) + 1]
		
		self:setBlackFogVisible(curCount, false, 0.25)
		self.timer:after(0.5, function()
			e.behavior = {
				{"walk", pick[1], pick[2]},
				{"turn", turnAngle},
				{"stay", -1},
			}
			e:manualTrigger(pick[1], pick[2], "Player")
			
			self.timer:after(1, function()
				self:setBlackFogVisible(curCount, true, 0.25)
			end)
		end)
		return e
	end

	local function runGroups()
		local currentGroup = 1

		local function doStrongAttackForPhase(phase, doneCallback)
			if phase == 1 then
				self.timer:script(function(wait)
					local rows  = { 2,  4,  6,  8, 10, 12, 14, 16}
					local cols  = {21, 21, 21, 21, 21, 21, 21, 21}
					self._madeHoleRows = false
					self:sweepColsOnRow(rows, cols, 1, { warnDuration = strongWarnDuration, continueCallback = function() self._madeHoleRows = true end })
					wait(function() return self._madeHoleRows end)

					local rows2 = {16, 14, 12, 10,  8,  6,  4,  2}
					local cols2 = {29, 29, 29, 29, 29, 29, 29, 29}
					self._madeHoleRows = false
					self:sweepColsOnRow(rows2, cols2, 1, { warnDuration = strongWarnDuration, continueCallback = function() self._madeHoleRows = true end })
					wait(function() return self._madeHoleRows end)

					if doneCallback then doneCallback() end
				end)
			elseif phase == 2 then
				local R = #self.pathMap
				local midRow = math.floor(R / 2)
				local startC = 25 - 1
				
				self:createHole(midRow, startC, quickSizeDefault.w + 2, quickSizeDefault.h / 2, { 
					warnDuration = strongWarnDuration, 
					warnSize = {r = midRow - 1, c = startC + 1, w = quickSizeDefault.w, h = quickSizeDefault.h},
					isDashable = true,
				})
					
				self.timer:after(1.2, function() if doneCallback then doneCallback() end end)
			elseif doneCallback then 
				doneCallback()
			end
		end

		handles._doStrong = doStrongAttackForPhase

		local function runOneGroup()
			if not self.player or not self.player:isAlive() then cancelAllWaveTimers(); return end

			handles.spawnDone = false

			local function runNextGroup()
				currentGroup = currentGroup + 1
				if currentGroup <= groupsCount then
					runOneGroup()
				else
					cancelAllWaveTimers()
				end
			end

			startBossQuickAttacksForPhase(currentGroup, currentGroup, runNextGroup)

			local function spawnWavesSequence(onDone)
				local spawned = 0
				local handle
				handle = self.timer:every(waveDelay - (self._wavePhase - 1) * 0.25, function()
					if not self.player or not self.player:isAlive() then pcall(function() self.timer:cancel(handle) end); if onDone then onDone() end; return end
					spawnFromNextOrigin()
					spawned = spawned + 1
					if spawned >= wavesPerGroup then pcall(function() self.timer:cancel(handle) end); if onDone then onDone() end end
				end)

				handles.spawnIntervalHandle = handle
			end

			local function onGroupSpawned()
				handles.spawnDone = true
				self._wavePhase = self._wavePhase + 1
			end

			spawnWavesSequence(onGroupSpawned)
		end

		runOneGroup()
	end

	cancelAllWaveTimers()
	self.timer:after(initialDelay, function()
		if not self.player or not self.player:isAlive() then return end
		runGroups()
	end)
end

function level:createLayout()
	self:setMusic("levels/level_02_01_01")
    self:setTileSet("assets/gfx/imgs/levels/level_02_01_tileset.png")

    NAN = {0, 0}

    F01 = {7, 7}
    F02 = {7, 8}
    F12 = {8, 10}
    F13 = {7, 10}
    F14 = {7, 11}
    F15 = {8, 11}
    F16 = {9, 10}
    F17 = {9, 11}
    F18 = {8, 9}
    F19 = {9, 9}
    F20 = {7, 9}
    F25 = {14, 10}
    F31 = {10, 9}
    F32 = {10, 10}
    F33 = {10, 11}
    F35 = {11, 10}
    F36 = {11, 11}
    F37 = {12, 9}
    F38 = {12, 10}
    F39 = {12, 11}
    F40 = {13, 9}
    F41 = {13, 10}
    F42 = {13, 11}
    F43 = {14, 9}
    F44 = {14, 11}
    F45 = {15, 9}
    F46 = {15, 10}
    F47 = {15, 11}
    F48 = {11, 9}

    local floorMap = {
        {F40, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F41, F42},
        {F43, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F44},
        {F43, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F01, F02, F02, F02, F02, F02, F02, F01, F01, F44},
        {F45, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F46, F47},
    }

    H01 = {7, 13}
    H02 = {7, 14}
    H03 = {7, 15}
    H04 = {8, 13}
    H05 = {8, 14}
    H06 = {8, 15}
    H07 = {9, 13}
    H08 = {9, 14}
    H09 = {9, 15}

    local holeMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    W01 = {3, 1}
    W02 = {1, 4}
    W03 = {1, 5}
    W04 = {3, 2}
    W05 = {2, 4}
    W06 = {5, 3}
    W07 = {3, 3}
    W08 = {3, 4}
    W09 = {5, 2}
    W10 = {4, 1}
    W11 = {4, 2}
    W12 = {4, 3}
    W13 = {4, 5}
    W14 = {4, 6}
    W15 = {4, 7}
    W16 = {5, 1}
    W17 = {5, 4}
    W18 = {7, 5}
    W19 = {6, 4}
    W20 = {7, 4}
    W21 = {8, 4}
    W22 = {9, 4}
    W23 = {10, 4}
    W24 = {11, 1}
    W25 = {11, 2}
    W26 = {11, 3}
    W27 = {11, 5}
    W28 = {11, 6}
    W29 = {11, 7}
    W30 = {12, 4}
    W31 = {13, 4}
    W32 = {14, 4}
    W33 = {10, 1}
    W34 = {8, 5}
    W35 = {10, 2}
    W36 = {12, 3}
    W37 = {10, 3}
    W38 = {12, 2}
    W39 = {12, 1}
    W40 = {14, 5}
    W41 = {7, 1}
    W42 = {6, 1}
    W43 = {8, 1}
    W44 = {9, 1}
    W45 = {4, 4}

    local wallMap = {
        {W01, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W03},
        {W10, W07, W09, W07, W20, W09, W07, W20, W09, W07, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W09, W15},
        {W10, W15, W10, W15, NAN, W10, W15, NAN, W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, W10, W06, NAN, W04, W06, NAN, W04, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, W16, W20, NAN, W20, W20, NAN, W20, W18, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W01, W02, NAN, W02, W02, NAN, W02, W03, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W07, NAN, W09, W07, NAN, W09, W15, W10, W15},
        {W10, W15, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, W10, W15, NAN, W10, W15, NAN, W10, W15, W10, W15},
        {W10, W06, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W02, W04, W06, W02, W04, W06, W02, W04, W06, W04, W15},
        {W16, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W20, W18},
    }

    G01 = {1, 7}
    G02 = {1, 8}
    G03 = {2, 7}
    G04 = {2, 8}
    G05 = {1, 9}
    G06 = {1, 10}
    G07 = {2, 9}
    G08 = {2, 10}

    local glassMap = {
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, G01, NAN, G02, G01, NAN, G02, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, G03, NAN, G04, G03, NAN, G04, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G01, NAN, G02, G01, NAN, G02, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, G03, NAN, G04, G03, NAN, G04, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
        {NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN, NAN},
    }

    D01 = {2, 11}
    D02 = {2, 12}
    D03 = {1, 14}
    D04 = {2, 14}
    D05 = {1, 11}
    D06 = {1, 12}
    D07 = {3, 11}
    D08 = {3, 12}
    D09 = {1, 13}
    D10 = {2, 13}
    D11 = {1, 15}
    D12 = {2, 15}

    self:addToLayer(self.downLayers, floorMap)
	self:setHoleData({H01, H02, H03, H04, H05, H06, H07, H08, H09})
    self.holeLayer = self:addToLayer(self.downLayers, holeMap)
    self:addToLayer(self.upLayers, wallMap, "Wall")
    self:addToLayer(self.upLayers, glassMap)
	
	for i = 2, 19 do
		for j = 23, 30 do
			self:setCellOpened(i, j, false)
		end
	end
	self:setCellOpened(5, 4, false)
	self:setCellOpened(5, 6, false)
	self:setCellOpened(5, 7, false)
	self:setCellOpened(5, 9, false)
	self:setCellOpened(16, 44, false)
	self:setCellOpened(16, 46, false)
	self:setCellOpened(16, 47, false)
	self:setCellOpened(16, 49, false)
	
	self:createAutodoor(D03, 4, 4, -1)
	self:createAutodoor(D03, 4, 7, -1)
	self:createAutodoor(D03, 16, 44, 1)
	self:createAutodoor(D03, 16, 47, 1)
	
	self:setInvisibleWalls(-3, -3, 25, 57)
	
	self:createObject("weaponBox", 2.25, 26.5)
	self:createObject("weaponBox", 18.75, 26.5)
end

-- function level:loadScene_(wait)
	-- self:attachLines(0)
	
	-- self.boss:setPosition(10.5, 49)
	-- self.boss.rotation = math.pi * 3 / 2
	
	-- self:setBlackFogVisible(1, true)
	
	-- self:lockCamera(10, 48.5)
	
	-- wait(1)
	
	-- self:createText("level_02_03_01", wait)
	
	-- wait(0.5)
	
	-- self.enemy1:manualMove(6.5, 45.5, "run")
	
	-- wait(0.25)
	
	-- self.enemy2:manualMove(14.5, 45.5, "run")
	
	-- wait(function() return self.enemy1.manualTarget == nil end)
	
	-- self.enemy1:manualMove(6.5, 36, "run")
	
	-- wait(function() return self.enemy2.manualTarget == nil end)
	
	-- self.enemy2:manualMove(14.5, 36, "run", nil, wait)
	
	-- wait(0.5)
	
	-- self.boss.rotation = math.pi / 2
	
	-- wait(0.25)
	
	-- self:createText("level_02_03_02", wait)
	
	-- wait(0.5)
	
	-- self:fadeCamera("in", 0.2, wait, true)
	-- wait(0.1)
	
	-- self:lockCamera(self.player.x, self.player.y, 0, true)
	
	-- self.enemy1:setPosition(10.5, 19.5)
	-- self.enemy2:setPosition(10.5, 33.5)
	
	-- wait(0.1)
	-- self:fadeCamera("out", 0.2, wait, true)
	
	-- wait(0.75)
	
	-- self:setBlackFogVisible(1, false, 0.25, wait)
	
	-- wait(0.5)
	
	-- self.player.isAiming = false
	-- self.boss:setPosition(1000, 1000)
	-- self:setState("level")
	-- self:detachLines(0.5)
	
	-- self:loadSceneEnd(wait)
		
	-- self:goProgress()
-- end

-- function level:skipScene_(wait)
	-- self:skipSceneStart(wait)
	
	-- self.player.isAiming = false
	-- self:setState("level")
	
	-- self.enemy1.manualTarget = nil
	-- self.enemy2.manualTarget = nil
	
	-- self.enemy1:setPosition(10.5, 19.5)
	-- self.enemy2:setPosition(10.5, 33.5)
	
	-- self:setBlackFogVisible(1, false, 0)
	
	-- self.boss:setPosition(1000, 1000)
	
	-- self:detachLines(0)
	
	-- self:skipSceneEnd(wait)
-- end

return level