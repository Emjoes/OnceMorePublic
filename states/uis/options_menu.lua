local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setIdentity("options_menu")
end

function ui:script()
	self:setDayTime(false)
	
	self:createLayout()
	
	-- Top menu buttons
	local buttonsTop = {{}}
	
    table.insert(buttonsTop[1], {
		label = self:getGlobal("game"),
		action = function()
		
		end,
		activeGroup = {
			down = 2
		}
	})
	
	table.insert(buttonsTop[1], {
		label = self:getGlobal("video"),
		action = function()
		
		end,
		activeGroup = {
			down = 2
		}
	})
	
	table.insert(buttonsTop[1], {
		label = self:getGlobal("audio"),
		action = function()
		
		end,
		activeGroup = {
			down = 2
		}
	})
	
	table.insert(buttonsTop[1], {
		label = self:getGlobal("controls"),
		action = function()
		
		end,
		activeGroup = {
			down = 2
		}
	})
	
	self:addButtons(buttonsTop, love.graphics.getWidth() / 2, 60, 40, nil, nil, nil, true)
	
	-- Back button
	local buttonsBack = {{}}
	local buttonBack = self:getGlobal("back")
	local buttonFont = self.params.fonts.pixel32
	local bw, bh = buttonFont:getWidth(buttonBack), buttonFont:getHeight(buttonBack)
	
    table.insert(buttonsBack[1], {
		label = buttonBack,
		action = function()
			self:setMusicContinue(true)
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:setNextState("main_menu")
			self:switchToNextState()
		end,
		activeGroup = {
			up = 1
		}
	})
	
    self:addButtons(buttonsBack, love.graphics.getWidth() - bw - 20, love.graphics.getHeight() - bh - 20)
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