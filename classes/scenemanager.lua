local settings = require "settings"

local SCENE_LINES_DURATION = settings.SCENE_LINES_DURATION
local SCENE_LINES_HEIGHT = settings.SCENE_LINES_HEIGHT

local SceneManager = {}
SceneManager.__index = SceneManager

function SceneManager:new()
    local self = setmetatable({}, SceneManager)

    self.active = false
    self.attaching = false
    self.detaching = false
    self.timer = 0
    self.height = 0

    return self
end

function SceneManager:attachLines()
    if not self.active and not self.attaching then
        self.attaching = true
        self.detaching = false
        self.timer = 0
    end
end

function SceneManager:detachLines()
    if self.active and not self.detaching then
        self.detaching = true
        self.attaching = false
        self.timer = 0
    end
end

function SceneManager:defaultEnter(old_state, params)
	self.params = params
	self:load()
end

function SceneManager:defaultUpdate(dt)
    if self.attaching then
        self.timer = self.timer + dt
        local t = math.min(self.timer / SCENE_LINES_DURATION, 1)
        self.height = SCENE_LINES_HEIGHT * t

        if t >= 1 then
            self.attaching = false
            self.active = true
        end
    elseif self.detaching then
        self.timer = self.timer + dt
        local t = math.min(self.timer / SCENE_LINES_DURATION, 1)
        self.height = SCENE_LINES_HEIGHT * (1 - t)

        if t >= 1 then
            self.detaching = false
            self.active = false
        end
    end
end

function SceneManager:defaultDraw()
	self.params.effect(function()
		love.graphics.clear(97 / 255, 79 / 255, 143 / 255, 1)
		
		if self.height > 0 then
			love.graphics.setColor(0, 0, 0, 1)
			love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), self.height)
			love.graphics.rectangle("fill", 0, love.graphics.getHeight() - self.height, love.graphics.getWidth(), self.height)
			love.graphics.setColor(1, 1, 1, 1)
		end

		if settings.SHOW_HITBOX == 1 then
			self.params.camera:attach()
			self.params.world:draw(0.4)
			self.params.camera:detach()
		end
    end)
end

function SceneManager:defaultLeave()

end

return SceneManager