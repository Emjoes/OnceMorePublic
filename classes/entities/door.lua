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
	
	self.name = "Door"
	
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
    self.collider:setMass(5)
    self.collider:setFriction(1)
	self.collider:setAngularDamping(0)
	self.collider:setAngularVelocity(0)
	self.collider:setRestitution(0.005)
    self.collider:setType("dynamic")
    self.collider:setFixedRotation(false)
	self.collider.owner = self
	self.collider.width = self.width + (self.orientation == "vertical" and self.tileSize / 4 or 0)
	self.collider.height = self.height + (self.orientation == "horizontal" and self.tileSize / 4 or 0)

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
	
	self.joint:setMotorEnabled(true)
	self.joint:setMotorSpeed(0)
	self.joint:setMaxMotorTorque(0)

    return self
end

function Door:update(dt, timeDelay)
    if self.closed then return end
	
	if timeDelay == 0 then
        if self.joint then
            self.joint:setMotorSpeed(0)
            self.joint:setMaxMotorTorque(0)
        end
        if self.collider then
            self.collider:setAwake(false)
        end
        return
    end

    local Kp = 2500
    local Kd = 500
    local maxTorqueGlobal = 50000
    local tau = 0.01

    local angle = self.collider:getAngle()
    local aVel = self.collider:getAngularVelocity()

    local I = self.collider:getInertia()

    local alpha = -Kp * angle - Kd * aVel

    local torqueDesired = I * alpha

    local s = (self.gm and self.gm.timeDelay) or 1
    torqueDesired = torqueDesired * s

    local torqueClamped = math.max(-maxTorqueGlobal, math.min(maxTorqueGlobal, torqueDesired))

    local motorK_angle = 4
    local motorK_vel = 1

    local motorSpeedTarget = - motorK_angle * angle - motorK_vel * aVel
    motorSpeedTarget = motorSpeedTarget * s

    if self.joint then
        local mtorque = math.abs(torqueClamped)
        self.joint:setMaxMotorTorque(mtorque)
        self.joint:setMotorSpeed(motorSpeedTarget)
    else
        self.collider:applyTorque(torqueClamped)
    end

    if s < 1e-3 then
        local alpha_g = 1 - math.exp(-dt / (tau + 1e-9))
        local newAV = aVel + (0 - aVel) * alpha_g
        self.collider:setAngularVelocity(newAV)
    end
end

function Door:draw(camX, camY, screenW, screenH, zoom, buffer)
    local x, y = self.collider:getPosition()
	local angle = self.collider:getAngle()
	
	if x > camX - buffer and x < camX + screenW / zoom + buffer and
	   y > camY - buffer and y < camY + screenH / zoom + buffer then

		love.graphics.draw(
			self.image,
			self.quad,
			x, y,
			angle,
			1, 1,
			self.bounds.width / 2 + self.bounds.x, self.bounds.height / 2 + self.bounds.y
		)
	end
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