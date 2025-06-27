local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"
local settings = require "settings"
local options = require "options"

options.load()

local SCENE_LINES_DURATION = settings.SCENE_LINES_DURATION
local SCENE_LINES_HEIGHT = settings.SCENE_LINES_HEIGHT

local SceneManager = {}
SceneManager.__index = SceneManager

function SceneManager:new()
    local self = setmetatable({}, SceneManager)

    self:reset()
	
    return self
end

function SceneManager:reset()
	self.active = false
    self.attaching = false
    self.detaching = false
    self.timer = 0
    self.linesHeight = 0
	
	self.timers = {}
end

function SceneManager:attachLines(duration)
    if not self.active and not self.attaching then
        self.attaching = true
        self.detaching = false
        self.timer = 0
        self.transitionDuration = duration ~= nil and duration or SCENE_LINES_DURATION
    end
end

function SceneManager:detachLines(duration)
    if self.active and not self.detaching then
        self.detaching = true
        self.attaching = false
        self.timer = 0
        self.transitionDuration = duration ~= nil and duration or SCENE_LINES_DURATION
    end
end

function SceneManager:addTimer(timer)
	table.insert(self.timers, timer)
end

function SceneManager:cancelTimer(timer)
	Timer.cancel(timer)
end

function SceneManager:switchToNextState()
	Gamestate.switch(self.nextState, self.params) 
end

function SceneManager:switchToPrevState()
	Gamestate.pop()
	Gamestate.current():enter(self, self.params)
end

function SceneManager:debugdraw()
	self.params.world:draw(0.4, self.params.camera, settings.SHOW_HITBOX == 1, settings.SHOW_AREAS == 1)
end

function SceneManager:defaultEnter(old_state, params)
	self.params = params
	self:load()
end

function SceneManager:defaultUpdate(dt)
    if self.attaching then
        if self.transitionDuration == 0 then
            self.linesHeight = SCENE_LINES_HEIGHT
            self.attaching = false
            self.active = true
        else
            self.timer = self.timer + dt
            local t = math.min(self.timer / self.transitionDuration, 1)
            self.linesHeight = SCENE_LINES_HEIGHT * t

            if t >= 1 then
                self.attaching = false
                self.active = true
            end
        end

    elseif self.detaching then
        if self.transitionDuration == 0 then
            self.linesHeight = 0
            self.detaching = false
            self.active = false
        else
            self.timer = self.timer + dt
            local t = math.min(self.timer / self.transitionDuration, 1)
            self.linesHeight = SCENE_LINES_HEIGHT * (1 - t)

            if t >= 1 then
                self.detaching = false
                self.active = false
            end
        end
    end
end

function SceneManager:defaultDraw()
	self.params.effect(function()
		love.graphics.clear(97 / 255, 79 / 255, 143 / 255, 1)
		
		if self.linesHeight > 0 then
			love.graphics.setColor(0, 0, 0, 1)
			love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), self.linesHeight)
			love.graphics.rectangle("fill", 0, love.graphics.getHeight() - self.linesHeight, love.graphics.getWidth(), self.linesHeight)
			love.graphics.setColor(1, 1, 1, 1)
		end
		
		self:debugdraw()
    end)
end

function SceneManager:defaultKeypressed(key)
	if key == options.controls.skip then
		for _, timer in ipairs(self.timers) do
			self:cancelTimer(timer)
		end
		if self.nextState then
			return self:switchToNextState()
		end
		return self:switchToPrevState()
    end
end

function SceneManager:defaultLeave()
	self:reset()
end

return SceneManager