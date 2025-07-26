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