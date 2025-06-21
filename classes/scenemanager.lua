local settings = require "settings"

local SCENE_LINES_DURATION = settings.SCENE_LINES_DURATION
local SCENE_LINES_HEIGHT = settings.SCENE_LINES_HEIGHT

local SceneManager = {}
SceneManager.__index = SceneManager

function SceneManager.new()
    local self = setmetatable({}, SceneManager)

    self.active = false         -- флаг: активны ли полосы
    self.attaching = false
    self.detaching = false
    self.timer = 0

    self.height = 0             -- текущая высота полос
    return self
end

function SceneManager:AttachLines()
    if not self.active and not self.attaching then
        self.attaching = true
        self.detaching = false
        self.timer = 0
    end
end

function SceneManager:DetachLines()
    if self.active and not self.detaching then
        self.detaching = true
        self.attaching = false
        self.timer = 0
    end
end

function SceneManager:update(dt)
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

function SceneManager:draw()
    if self.height > 0 then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), self.height)
        love.graphics.rectangle("fill", 0, love.graphics.getHeight() - self.height, love.graphics.getWidth(), self.height)
        love.graphics.setColor(1, 1, 1, 1)
    end
end

return SceneManager
