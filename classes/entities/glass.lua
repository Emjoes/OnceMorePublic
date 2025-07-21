local hf = require "classes.helpers.helpfunctions"
local settings = require "config.settings"

local Glass = {}
Glass.__index = Glass

function Glass:new(world, ts, quadIntact, quadBroken, row, col, tileSize)
    local self = setmetatable({}, Glass)

    self.ts = ts
    self.quadIntact = quadIntact
    self.quadBroken = quadBroken
    self.tileSize = tileSize or 16
	
    self.broken = false

    self.bounds = hf.getQuadBounds(ts.imageData, quadIntact)
	
    self.width = self.bounds.width
    self.height = self.bounds.height
	
    self.orientation = (self.width > self.height) and "horizontal" or "vertical"
	
	if self.orientation == "vertical" then
		self.row = row - 0.5
		self.col = col
    else
		self.row = row
		self.col = col + 0.5
	end

    self.x = self.col * self.tileSize + self.bounds.x + self.width / 2
    self.y = self.row * self.tileSize + self.bounds.y + self.height / 2
	
	if self.orientation == "vertical" then
		self.collider = world:newRectangleCollider(self.x - self.tileSize / 8, self.y, self.width + self.tileSize / 4, self.height)
	else
		self.collider = world:newRectangleCollider(self.x, self.y - self.tileSize / 8, self.width, self.height + self.tileSize / 4)
	end
    self.collider:setCollisionClass("Glass")
    self.collider:setType("static")
	self.collider.owner = self

    self.image = ts.image

    return self
end

function Glass:draw(camera)
    camera:attach()

    local quad = self.quadIntact
    local x, y = self.collider:getPosition()
	
	if self.broken then
		quad = self.quadBroken
	end
	
	if quad then
		love.graphics.draw(
			self.image,
			quad,
			x - self.bounds.x, y - self.bounds.y,
			0,
			1, 1,
			self.width / 2, self.height / 2
		)
	end

    camera:detach()
end

return Glass