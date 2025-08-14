local TileSheet = require "classes.helpers.tilesheet"

local settings = require "config.settings"

local SimpleAnimation = {}
SimpleAnimation.__index = SimpleAnimation

function SimpleAnimation:new(imagePath, frameDuration, tileWidth, tileHeight)
    local self = setmetatable({}, SimpleAnimation)

    self.sheet = TileSheet:new(imagePath, tileWidth, tileHeight)
    self.tileWidth = tileWidth or 16
    self.tileHeight = tileHeight or 16
    self.frameDuration = frameDuration or 0.2

    self.frames = {}
    for r = 1, #self.sheet.tiles do
        for c = 1, #self.sheet.tiles[r] do
            table.insert(self.frames, self.sheet.tiles[r][c])
        end
    end
	
	self:reset()

    return self
end

function SimpleAnimation:reset()
    self.currentFrame = 1
    self.timer = 0
end

function SimpleAnimation:update(dt)
    self.timer = self.timer + dt
    if self.timer >= self.frameDuration then
        self.timer = self.timer - self.frameDuration
        self.currentFrame = self.currentFrame % #self.frames + 1
    end
end

function SimpleAnimation:draw(camera, row, col, rotation, scaleX, scaleY)
	local zoom = settings.ZOOM
	
	local screenW, screenH = canvas:getDimensions()
	local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
	local buffer = 16
	
    local x = (col - 1) * self.tileWidth
    local y = (row - 1) * self.tileHeight
	
	if x > camX - buffer and x < camX + screenW / zoom + buffer and
	   y > camY - buffer and y < camY + screenH / zoom + buffer then
	   
		local quad = self.frames[self.currentFrame]
		love.graphics.draw(self.sheet.image, quad, x, y, rotation or 0, scaleX or 1, scaleY or 1)
	end
end

return SimpleAnimation