local settings = require "config.settings"

local Cursor = {}
Cursor.__index = Cursor

function Cursor:new()
    local self = setmetatable({}, Cursor)
    self.image = love.graphics.newImage("assets/gfx/imgs/hud/cursor.png")
    self.offsetX = self.image:getWidth() / 2
    self.offsetY = self.image:getHeight() / 2
    return self
end

function Cursor:draw()
    local x, y = love.mouse.getPosition()
    love.graphics.draw(self.image, x, y, 0, settings.ZOOM, settings.ZOOM, self.offsetX, self.offsetY)
end

return Cursor
