local settings = require "config.settings"

local SpriteSheet = {}
SpriteSheet.__index = SpriteSheet

function SpriteSheet:new(path, tileWidth, tileHeight)
	local self = setmetatable({}, SpriteSheet)

	self.image = love.graphics.newImage(path)
	self.image:setFilter("nearest", "nearest")
	self.tileWidth = tileWidth or 16
	self.tileHeight = tileHeight or 16
	self.quads = {}

	self.animations = {}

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

function SpriteSheet:update(dt)
	for _, anim in pairs(self.animations) do
		anim:update(dt)
	end
end

function SpriteSheet:draw(nameTable, row, col, mx, my, rotation, offsetX, offsetY)
	local name = nameTable[1]
	local frames = nameTable[2]
	local scale = nameTable[3] or 0.75
	local frameDuration = nameTable[4] or 0.2

	local x = col * self.tileWidth + (mx or 0)
	local y = row * self.tileHeight + (my or 0)
	rotation = math.rad(rotation or 0)

	if not self.animations[name] then
		local anim = {
			image = self.image,
			frames = {},
			tileWidth = self.tileWidth,
			tileHeight = self.tileHeight,
			currentFrame = 1,
			timer = 0,
			frameDuration = frameDuration or 0.2,
		}

		for _, frame in ipairs(frames) do
			table.insert(anim.frames, self:getQuad(frame[1], frame[2], frame[3], frame[4]))
		end

		function anim:update(dt)
			self.timer = self.timer + dt
			if self.timer >= self.frameDuration then
				self.timer = self.timer - self.frameDuration
				self.currentFrame = self.currentFrame % #self.frames + 1
			end
		end

		function anim:getCurrentQuad()
			return self.frames[self.currentFrame]
		end

		self.animations[name] = anim
	end

	local anim = self.animations[name]
	local quad = anim:getCurrentQuad()
	local firstFrame = frames[1]
	local w = firstFrame[4] or 1
	local h = firstFrame[3] or 1
	love.graphics.draw(self.image, quad, x + offsetX, y + offsetY, rotation, scale, scale, w * self.tileWidth / 2, h * self.tileHeight / 2)
end

return SpriteSheet
