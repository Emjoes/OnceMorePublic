local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setMusicContinue(false)
	self:setIdentity("main_menu")
end

function ui:script()
	self.confirmYesFunc = function()
		self.leaving = true
		self:setGlobalTimer(function(wait)
			self:fadeCamera("in", 0.4, wait, true)
			wait(0.2)
			love.event.quit()
		end)
	end

	self:setDayTime(false)
	
	self:createLayout()

	local buttons = {
		{ "new_game", function()
			local function makeNewGame()
				self:reloadAllStates() 
				self:setFadeOnLeave(true, 0.2, 1)
				sm:set("level", 1)
				sm:clearLevelStats(settings.LEVEL_COUNT)
				self:setNextState("level_01_01")
				self:switchToNextState()
			end
		
			if sm:get("level") == 1 then
				makeNewGame()
			else
				self:setFadeOnLeave(false)
				self:setMusicContinue(true)
				self:switchToConfirmMenu("new_game_confirm", makeNewGame)
			end
		end },
		{ "options", function()
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:setMusicContinue(true)
			self:setNextState("options_menu")
			self:switchToNextState()
		end },
	}
	
	local savedLevel = sm:get("level")
	if savedLevel ~= 1 then
		table.insert(buttons, 1, { "continue", function()
			self:reloadAllStates()
			self:setFadeOnLeave(true, 0.2, 1)
			self:setNextState("level_" .. string.format("%02d", math.min(settings.LEVEL_COUNT, savedLevel)) .. "_01")
			self:switchToNextState()
		end })
		
		table.insert(buttons, 3, { "levels", function()
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:setMusicContinue(true)
			self:setNextState("levels_menu")
			self:switchToNextState()
		end })
	end
	
	if settings.WEB_BUILD == 0 then
		table.insert(buttons, { "exit", function()
			self:setFadeOnLeave(false)
			self:setMusicContinue(true)
			self:switchToConfirmMenu("exit_confirm", self.confirmYesFunc)
		end })
	end

	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local lmt = 190
	local bw, bh, bp, bmt = 480, 60, 20, 160
	local totalH = #buttons * (bh + bp) - bp

	for i, btn in ipairs(buttons) do
		local name, callback = btn[1], btn[2]
		self:createButton({
			self:getGlobal(name),
			cx - bw / 2, cy - totalH / 2 + (i - 1) * (bh + bp) + bmt,
			bw, bh
		}, callback, nil, nil, name == "new_game" and sm:get("level") ~= 1 or name == "exit")
	end
	
	local mainName = settings.NAME
	if sm:get("level_01_grade") == "S" and sm:get("level_02_grade") == "S" and sm:get("level_03_grade") == "S" then
		local color = {
			normal = {
				fg = settings.GRADE_COLORS["S"]
			}
		}
		self:createLabel({"NOOO MORE", {align = "center", color = color}, 0, lmt, cx * 2}, "pixel96", true)
	else
		self:createLabel({settings.NAME, {align = "center"}, 0, lmt, cx * 2}, "pixel96", true)
	end
	
	
end

function ui:enter(old_state, params)
    self:defaultEnter(old_state, params)
end

function ui:update(dt)
    self:defaultUpdate(dt)
end

function ui:draw()
	self:defaultDraw()
end

function ui:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function ui:keypressed(key, scancode)
    if key == "escape" and not self.leaving and settings.WEB_BUILD == 0 then
		self:setFadeOnLeave(false)
		self:setMusicContinue(true)
		self:switchToConfirmMenu("exit_confirm", self.confirmYesFunc)
    end
	
	self:defaultKeypressed(key, scancode)
end

function ui:leave()
    self:defaultLeave()
end

function ui:createLayout()
	self:setMusic("uis/main_menu")
end

return ui