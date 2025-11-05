local settings = require "config.settings"

local Cursor = {}
Cursor.__index = Cursor

function Cursor:new()
    local self = setmetatable({}, Cursor)
    self.image = imgs["assets/gfx/imgs/hud/cursor.png"]
	self.image:setFilter("nearest", "nearest")
    self.offsetX = self.image:getWidth() / 2
    self.offsetY = self.image:getHeight() / 2
    return self
end

function Cursor:update()
	self.x, self.y = love.mouse.getPosition()
end

function Cursor:draw()
    love.graphics.draw(self.image, self.x, self.y, 0, settings.ZOOM, settings.ZOOM, self.offsetX, self.offsetY)
end

return Cursor
