local Timer = require "libraries.hump.timer"

local hf = require "classes.helpers.helpfunctions"

local am = require "classes.managers.audiomanager"

local settings = require "config.settings"

local Autodoor = {}
Autodoor.__index = Autodoor

function Autodoor:new(world, ts, quad, row, col, direction, tileSize)
    local self = setmetatable({}, Autodoor)
	
	self.ts = ts
    self.quad = quad
    self.initRow = row
    self.initCol = col
    self.direction = direction
    self.tileSize = tileSize or 16
	
	self.openTime = 0.3
	
    self.image = ts.image

    self.bounds = hf.getQuadBounds(ts.imageData, quad)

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

    self.x = self.col * self.tileSize + self.bounds.x + self.width
    self.y = self.row * self.tileSize + self.bounds.y + self.height

    self.orientation = (self.width > self.height) and "horizontal" or "vertical"

    self.collider = world:newRectangleCollider(self.x - self.width / 2, self.y - self.height / 2, self.width, self.height)
    self.collider:setCollisionClass("Door")
    self.collider:setMass(10)
    self.collider:setFriction(1)
	self.collider:setAngularDamping(0)
	self.collider:setAngularVelocity(0)
	self.collider:setRestitution(0.005)
    self.collider:setType("static")
    self.collider:setFixedRotation(false)
	self.collider.owner = self
	
	self.closedX = self.x
    self.closedY = self.y

	if self.orientation == "horizontal" then
		dirx = (direction >= 0) and 1 or -1
		diry = 0
	else
		dirx = 0
		diry = (direction >= 0) and 1 or -1
	end

    local moveDistance = (self.orientation == "vertical") and self.height or self.width

    self.openX = self.closedX + dirx * moveDistance
    self.openY = self.closedY + diry * moveDistance
	
    self.isOpen = false
    self.isOpening = false
    self.isClosing = false
    self.tween = nil

    return self
end

function Autodoor:cancelTween()
	if self.tween then
		Timer.cancel(self.tween)
		self.tween = nil
	end
end

function Autodoor:update(dt)
	self.collider:setPosition(self.x, self.y)

	if self.forced then
        return
    end
	
	local collisions = self.collider.world:queryCircleArea(
		self.closedX, self.closedY, 
		settings.AUTODOOR_RADIUS, 
		{ "Player", "Enemy" }
	)

    if #collisions > 0 then
        if not self.isOpen and not self.isOpening then
			am:safePlaySound("assets/sfx/sounds/entities/autodoor_open.wav")
			
            self:cancelTween()
            self.isOpening = true
            self.isClosing = false

            self.tween = Timer.tween(self.openTime, self, { x = self.openX, y = self.openY }, "in-out-quad",
				function()
					self.isOpen = true
					self.isOpening = false
					self.tween = nil
				end
			)
		
			if self.openCallback then
				self.openCallback()
			end
        end
    else
        if self.isOpen and not self.isClosing then
			am:safePlaySound("assets/sfx/sounds/entities/autodoor_close.wav")
			
            self:cancelTween()
            self.isClosing = true
            self.isOpening = false

            self.tween = Timer.tween(self.openTime, self, { x = self.closedX, y = self.closedY }, "in-out-quad",
				function()
					self.isOpen = false
					self.isClosing = false
					self.tween = nil
				end
			)
        end
    end
end

function Autodoor:draw(camera)
    camera:attach()

	local zoom = settings.ZOOM
		
	local screenW, screenH = canvas:getDimensions()
	local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
	local buffer = 16
	   
    local x, y = self.collider:getPosition()
	
	if x > camX - buffer and x < camX + screenW / zoom + buffer and
	   y > camY - buffer and y < camY + screenH / zoom + buffer then

		love.graphics.draw(
			self.image,
			self.quad,
			x - self.bounds.x + self.width / 2, y - self.bounds.y + self.height / 2,
			angle,
			1, 1,
			self.width, self.height
		)
	end

    camera:detach()
end

function Autodoor:reset()
	local world = self.collider.world

    if self.collider and not self.collider:isDestroyed() then
        self.collider:destroy()
    end

    return Autodoor:new(world, self.ts, self.quad, self.initRow, self.initCol, self.direction, self.tileSize)
end

function Autodoor:open(instantly)
	self.forced = true

	if instantly then
		self:cancelTween()
		
		self.x = self.openX
		self.y = self.openY
		
		self.isOpen = true
		self.isOpening = false
		self.tween = nil
	elseif self.x ~= self.openX or self.y ~= self.openY then
		am:safePlaySound("assets/sfx/sounds/entities/autodoor_open.wav")
		
		self:cancelTween()
		self.forced = true
		self.isOpening = true
		self.isClosing = false

		self.tween = Timer.tween(self.openTime, self, { x = self.openX, y = self.openY }, "in-out-quad",
			function()
				self.isOpen = true
				self.isOpening = false
				self.tween = nil
			end
		)
	end
	
	return self
end

function Autodoor:close(instantly)
    self.forced = true
	
	if instantly then
		self:cancelTween()
		
		self.x = self.closedX
		self.y = self.closedY
		
		self.isOpen = false
		self.isClosing = false
		self.tween = nil
	elseif self.x ~= self.closedX or self.y ~= self.closedY then
		am:safePlaySound("assets/sfx/sounds/entities/autodoor_close.wav")
		
		self:cancelTween()
		self.isClosing = true
		self.isOpening = false

		self.tween = Timer.tween(self.openTime, self, { x = self.closedX, y = self.closedY }, "in-out-quad",
			function()
				self.isOpen = false
				self.isClosing = false
				self.tween = nil
			end
		)
	end
	
	return self
end

function Autodoor:force()
    self.forced = true
	return self
end

function Autodoor:unforce()
    self.forced = false
	return self
end

return Autodoor