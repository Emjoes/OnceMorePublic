local SceneManager = require "classes.scenemanager"
local Timer = require "libraries.hump.timer"
local settings = require "settings"

local scene = SceneManager:new()

function scene:load()
	
end

function scene:enter(old_state, params)
	self:attachLines(0)
	
	self:defaultEnter(old_state, params)
	
	self:addTimer(Timer.after(1, function()
		self:switchToPrevState()
	end))
end

function scene:update(dt)
	self:defaultUpdate(dt)
end

function scene:draw()
	self.params.effect(function()
		love.graphics.clear(97 / 255, 79 / 255, 143 / 255, 1)
		
		if self.linesHeight > 0 then
			love.graphics.setColor(0, 0, 0, 1)
			love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), self.linesHeight)
			love.graphics.rectangle("fill", 0, love.graphics.getHeight() - self.linesHeight, love.graphics.getWidth(), self.linesHeight)
			love.graphics.setColor(1, 1, 1, 1)
		end
		
		local message = "ONCE MORE"
		local font = self.params.fonts.pixel128
		love.graphics.setFont(font)

		local textWidth = font:getWidth(message)
		local textHeight = font:getHeight()

		local screenWidth = love.graphics.getWidth()
		local screenHeight = love.graphics.getHeight()

		love.graphics.setColor(1, 1, 1, 1)
		love.graphics.printf(message, 0, (screenHeight - textHeight) / 2, screenWidth, "center")
		
		love.graphics.setFont(self.params.fonts.pixel32)

		if settings.SHOW_HITBOX == 1 then
			self.params.camera:attach()
			self.params.world:draw(0.4)
			self.params.camera:detach()
		end
    end)
end

function scene:leave()
	self:defaultLeave()
end

return scene