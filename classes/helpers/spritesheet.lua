local settings = require "config.settings"

local SpriteSheet = {}
SpriteSheet.__index = SpriteSheet

function SpriteSheet:new(path, tileWidth, tileHeight)
	local self = setmetatable({}, SpriteSheet)

	self.image = love.graphics.newImage(path)
	self.tileWidth = tileWidth or 16
	self.tileHeight = tileHeight or 16
	self.quads = {}

	return self
end

function SpriteSheet:getQuad(r, c, h, w)
	w = w or 1
	h = h or 1

	local key = table.concat({r, c, h, w}, "-")
	if not self.quads[key] then
		local x = (c - 1) * self.tileWidth
		local y = (r - 1) * self.tileHeight
		local qw = w * self.tileWidth
		local qh = h * self.tileHeight
		self.quads[key] = love.graphics.newQuad(x, y, qw, qh, self.image:getDimensions())
	end

	return self.quads[key]
end

function SpriteSheet:draw(nameTable, row, col, mx, my, rotation)
	local r, c, h, w, scale = unpack(nameTable)
	local quad = self:getQuad(r, c, h, w)
	local x = col * self.tileWidth + (mx or 0)
	local y = row * self.tileHeight + (my or 0)
	scale = scale or 1
	rotation = rotation or 0
	love.graphics.draw(self.image, quad, x, y, rotation, scale, scale, w * self.tileWidth / 2, h * self.tileHeight / 2)
end

return SpriteSheet