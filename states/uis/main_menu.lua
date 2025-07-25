local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setNextState("level_01_01")
	self:setMusicContinue(false)
	self:setIdentity("main_menu")
end

function ui:script()
	self:setDayTime(false)
	self:setFadeOnLeave(true, 0.2, 1)
	
	self:createLayout()
	
	local buttons = {}
	local savedLevel = sm:get("level")

	if savedLevel ~= 1 then
		table.insert(buttons, {
			label = self:getGlobal("continue"),
			action = function()
				self:reloadAllStates() 
				self:setNextState("level_" .. string.format("%02d", savedLevel) .. "_01")
				self:switchToNextState()
			end
		})
	end
	
    table.insert(buttons, {
		label = self:getGlobal("new_game"),
		action = function()
			sm:set("level", 1)
			self:reloadAllStates() 
			self:switchToNextState()
		end
	})
	
	table.insert(buttons, {
		label = self:getGlobal("options"),
		action = function()
			print("Options not implemented")
		end
	})
	
	table.insert(buttons, {
		label = self:getGlobal("exit"),
		action = function()
			self:setGlobalTimer(function(wait)
				self:fadeCamera("in", 0.2, wait, true)
				wait(0.1)
				love.event.quit()
			end)
		end
	})
	
    self:setButtons(buttons, love.graphics.getWidth() / 2, love.graphics.getHeight() / 2 + 120)
	
	self:setCaption(string.upper(settings.NAME), love.graphics.getWidth() / 2, 240)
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

function ui:mousepressed(button, x, y)
	self:defaultMousepressed(button, x, y)
end

function ui:keypressed(key)
	self:defaultKeypressed(key)
end

function ui:leave()
    self:defaultLeave()
end

function ui:createLayout()
	self:setMusic("uis/main_menu")
end

return ui