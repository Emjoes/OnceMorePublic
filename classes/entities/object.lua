local Object = {}
Object.__index = Object

function Object:new(name, image, quad, row, col, colliders, tileSize)
    local self = setmetatable({}, Object)

    self.name = name
    self.image = image
    self.quad = quad
    self.row = row
    self.col = col
    self.colliders = colliders or {}
    self.tileSize = tileSize or 16

    self.x = (col - 0.5) * self.tileSize
    self.y = (row - 0.5) * self.tileSize

	local _, _, w, h = self.quad:getViewport()
	self.ox = w / 2
	self.oy = h / 2

    return self
end

function Object:draw()
	love.graphics.draw(self.image, self.quad, self.x, self.y, 0, 1, 1, self.ox, self.oy)
end

return Object
