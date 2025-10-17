local Object = {}
Object.__index = Object

function Object:new(name, image, quad, row, col, rotation, tileSize)
    local self = setmetatable({}, Object)

    self.name = name
    self.image = image
    self.row = row
    self.col = col
	self.rotation = math.rad(rotation)
    self.tileSize = tileSize or 16
	
	local qrow = quad[1]
	local qcol = quad[2]
	local spanX = quad[3] or 1
	local spanY = quad[4] or 1
	local quadSize = 64

	local imgW, imgH = self.image:getDimensions()
	local x = (qcol - 1) * quadSize
	local y = (qrow - 1) * quadSize
	local w = quadSize * spanX
	local h = quadSize * spanY

	self.quad = love.graphics.newQuad(x, y, w, h, imgW, imgH)

    self.x = (col - 0.5) * self.tileSize
    self.y = (row - 0.5) * self.tileSize

    local _, _, w, h = self.quad:getViewport()
    self.ox = w / 2
    self.oy = h / 2

    return self
end

function Object:draw()
	if not self.destroyed then
		love.graphics.draw(self.image, self.quad, self.x, self.y, self.rotation, 1, 1, self.ox, self.oy)
	end
end

function Object:destroy()
	if not self.destroyed then
		if self.onDestroy then
			self.onDestroy({x = self.x, y = self.y})
		end
		
		self.destroyed = true
		
		for _, col in ipairs(self.colliders) do
			col:destroy()
		end
	end
end

return Object
