local TileSheet = require "classes.tilesheet"
local settings = require "settings"
local options = require "options"

options.load()

local Player = {}
Player.__index = Player

function Player:new(world, image)
    local self = setmetatable({}, Player)

    self.sprite = TileSheet:new(image, 32, 32)
    self.frame = 1
    self.totalFrames = #self.sprite.tiles[1]
    self.distanceTraveled = 0
    self.frameDistance = 5

    self.x = 0
    self.y = 0
    self.rotation = 0

    self.width = 32
    self.height = 32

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
    local vx, vy = moveX * speed, moveY * speed
    self.collider:setLinearVelocity(vx, vy)

    local px, py = self.collider:getPosition()
    local dx = px - self.x
    local dy = py - self.y
    self.distanceTraveled = self.distanceTraveled + math.sqrt(dx * dx + dy * dy)
    self.x, self.y = px, py

    if length > 0 then
        if self.distanceTraveled >= self.frameDistance then
            self.frame = self.frame % self.totalFrames + 1
            self.distanceTraveled = 0
        end
    else
        self.frame = 1
    end

    local mx, my = love.mouse.getPosition()
    local worldX, worldY = camera:toWorldCoords(mx, my)
    self.rotation = math.atan2(worldY - self.y, worldX - self.x) + math.pi / 2
end

function Player:draw(camera)
    camera:attach()

    love.graphics.draw(
        self.sprite.image,
        self.sprite.tiles[1][self.frame],
        self.x, self.y,
        self.rotation,
        0.75, 0.75,
        self.width / 2, self.height / 2
    )

    camera:detach()
end

return Player