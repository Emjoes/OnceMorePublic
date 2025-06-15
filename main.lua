local wf = require "libraries.windfield"
local Camera = require "libraries.stalker_x"

local Cursor = require "hud.cursor"
local Player = require "entities.Player"
local Level1 = require "levels.level1"
local settings = require "settings"

local camera
local cursor
local player
local level
local world

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(settings.SHOW_HITBOX or false)
	world:addCollisionClass("Player")

    camera = Camera(48, 48)
	camera:setFollowLerp(0.1)
    camera.scale = settings.ZOOM

    cursor = Cursor:new()

    level = Level1:new()
    level:loadPart1(world)

    player = Player:new(world, 48, 48)
end

function love.update(dt)
    world:update(dt)
    level:update(dt)
    player:update(camera, dt)
	camera:update(dt)
    camera:follow(player.x, player.y)
end

function love.draw()
    love.graphics.clear(97 / 255, 79 / 255, 143 / 255, 1)

    level:drawDown(camera)
    player:draw(camera)
    level:drawUp(camera)
    cursor:draw()

    if settings.SHOW_HITBOX then
		camera:attach()
        world:draw(0.4)
		camera:detach()
    end
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
end
