local hf = require "classes.helpers.helpfunctions"

local settings = require "config.settings"

local Door = {}
Door.__index = Door

function Door:new(world, ts, quad, row, col, direction, tileSize)
    local self = setmetatable({}, Door)
	
	self.ts = ts
    self.quad = quad
    self.initRow = row
    self.initCol = col
    self.direction = direction
    self.tileSize = tileSize or 16
	
	self.limitAngle = math.rad(170)
	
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

    self.x = self.col * self.tileSize + self.bounds.x + self.width / 2
    self.y = self.row * self.tileSize + self.bounds.y + self.height / 2

    self.orientation = (self.width > self.height) and "horizontal" or "vertical"

    self.collider = world:newRectangleCollider(self.x, self.y, self.width, self.height)
    self.collider:setCollisionClass("Door")
    self.collider:setMass(10)
    self.collider:setFriction(1)
	self.collider:setAngularDamping(0)
	self.collider:setAngularVelocity(0)
	self.collider:setRestitution(0.005)
    self.collider:setType("dynamic")
    self.collider:setFixedRotation(false)
	self.collider.owner = self

    local hingeX, hingeY
    if self.orientation == "vertical" then
        hingeX = self.x + self.width / 2
        hingeY = self.y + self.height * ((direction or -1) + 1) / 2
    else
        hingeX = self.x + self.width * ((direction or -1) + 1) / 2
        hingeY = self.y + self.height / 2
    end

    self.anchor = world:newCircleCollider(hingeX, hingeY, 1)
    self.anchor:setType("kinematic")
    self.anchor:setCollisionClass("Anchor")

    self.joint = world:addJoint("RevoluteJoint", self.anchor, self.collider, hingeX, hingeY, false)
	self.joint:setLimitsEnabled(true)
	self.joint:setLimits(-self.limitAngle, self.limitAngle)

    return self
end

function Door:update(dt, player)
	if not self.closed then
		local angle = self.collider:getAngle()
		local aVel  = self.collider:getAngularVelocity()
		
		local K = 2000
		local D = 1000
		local torque = -angle * K - aVel * D
		
		self.collider:applyTorque(torque)
	end
end

function Door:draw(camera)
    camera:attach()

	local zoom = settings.ZOOM
		
	local screenW, screenH = canvas:getDimensions()
	local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
	local buffer = 16
	   
    local x, y = self.collider:getPosition()
	
	if x > camX - buffer and x < camX + screenW / zoom + buffer and
	   y > camY - buffer and y < camY + screenH / zoom + buffer then
	   
		local angle = self.collider:getAngle()

		local offsetX = self.bounds.x - self.width / 2
		local offsetY = self.bounds.y - self.height / 2

		local cosA = math.cos(angle)
		local sinA = math.sin(angle)

		local rotatedOffsetX = offsetX * cosA - offsetY * sinA
		local rotatedOffsetY = offsetX * sinA + offsetY * cosA

		love.graphics.draw(
			self.image,
			self.quad,
			x - rotatedOffsetX, y - rotatedOffsetY,
			angle,
			1, 1,
			self.width, self.height
		)
	end

    camera:detach()
end

function Door:reset()
	local world = self.collider.world

    if self.joint then
        world:removeJoint(self.joint)
    end
    if self.anchor and not self.anchor:isDestroyed() then
        self.anchor:destroy()
    end
    if self.collider and not self.collider:isDestroyed() then
        self.collider:destroy()
    end

    return Door:new(world, self.ts, self.quad, self.initRow, self.initCol, self.direction, self.tileSize)
end

function Door:close()
	local door = self:reset()
	
	door.closed = true
	door.collider:setType("static")
	
	return door
end

function Door:open()
	local door = self:reset()
	
	return door
end

return Door