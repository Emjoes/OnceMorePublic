local wf = require "libraries.windfield"
local Camera = require "libraries.stalker_x"

local Cursor = require "hud.cursor"
local Player = require "entities.Player"
local BulletManager = require "classes.bulletmanager"
local Level1 = require "levels.level1"
local settings = require "settings"
local options = require "options"

local camera
local cursor
local bm
local player
local level
local world

function love.load()
	love.filesystem.setIdentity("Once More")
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
	
	options.load()

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(settings.SHOW_HITBOX or false)
	world:addCollisionClass("Player")
	world:addCollisionClass("Enemy")
	world:addCollisionClass('Bullet_Player', { ignores = { 'Player', 'Bullet_Player' } })
	world:addCollisionClass('Bullet_Enemy', { ignores = { 'Enemy', 'Bullet_Enemy' } })

    camera = Camera()
    camera:setFollowLerp(0.2)
    camera:setFollowLead(0)
	camera:setFollowStyle('LOCKON')
    camera.scale = settings.ZOOM

    player = Player:new(world)
	bm = BulletManager:new(world)
	
    cursor = Cursor:new()
    level = Level1:new()
    level:loadPart1(world, player)
end

function love.update(dt)
    world:update(dt)
    level:update(dt)
    player:update(camera, dt)
	bm:update(dt)
	camera:update(dt)
    camera:follow(player.x, player.y)
end

function love.draw()
    love.graphics.clear(97 / 255, 79 / 255, 143 / 255, 1)

    level:drawDown(camera)
    player:draw(camera)
	bm:draw(camera)
    level:drawUp(camera)

    if settings.SHOW_HITBOX then
		camera:attach()
        world:draw(0.4)
		camera:detach()
    end
	
    cursor:draw()
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
end

function love.mousepressed(x, y, button)
    if button == 1 then
        local mx, my = camera:getMousePosition()
		if options.video.shake == 1 then
			camera:shake(3, 0.15, 144)
		end
        bm:shoot(player.x, player.y, mx, my, "Player")
    end
end