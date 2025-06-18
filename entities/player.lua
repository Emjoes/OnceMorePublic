local settings = require "settings"
local options = require "options"

options.load()

local Player = {}
Player.__index = Player

function Player:new(world, image)
    local self = setmetatable({}, Player)
	
    self.image = love.graphics.newImage(image)
    self.x = 0
    self.y = 0
    self.rotation = 0

    self.width = self.image:getWidth()
    self.height = self.image:getHeight()

    self.collider = world:newCircleCollider(self.x, self.y, settings.PLAYER_HITBOX_RADIUS)
    self.collider:setCollisionClass("Player")
    self.collider:setFixedRotation(true)
    self.collider:setType("dynamic")
    self.collider:setGravityScale(0)

    return self
end

function Player:update(camera, dt)
	local moveX, moveY = 0, 0

    if love.keyboard.isDown(options.controls.up) then moveY = moveY - 1 end
    if love.keyboard.isDown(options.controls.down) then moveY = moveY + 1 end
    if love.keyboard.isDown(options.controls.left) then moveX = moveX - 1 end
    if love.keyboard.isDown(options.controls.right) then moveX = moveX + 1 end

    local length = math.sqrt(moveX * moveX + moveY * moveY)
    if length > 0 then
        moveX = moveX / length
        moveY = moveY / length
    end
	
	local speed = love.keyboard.isDown(options.controls.run) and settings.PLAYER_RUN_SPEED or settings.PLAYER_WALK_SPEED
    self.collider:setLinearVelocity(moveX * speed, moveY * speed)
    self.x, self.y = self.collider:getPosition()

    local mx, my = love.mouse.getPosition()
    local worldX, worldY = camera:toWorldCoords(mx, my)
    self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2
end

function Player:draw(camera)
	camera:attach()
	
    love.graphics.draw(
        self.image,
        self.x, self.y,
        self.rotation,
        1, 1,
        self.width / 2, self.height / 2
    )
	
	camera:detach()
end

return Player
