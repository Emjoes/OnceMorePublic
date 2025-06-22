local wf = require "libraries.windfield"
local moonshine = require "libraries.moonshine"
local Camera = require "libraries.stalker_x"
local Cursor = require "hud.cursor"
local Player = require "entities.Player"
local BulletManager = require "classes.bulletmanager"
local LevelManager = require "classes.levelmanager"
local WeaponManager = require "classes.weaponmanager"
local settings = require "settings"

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
	love.graphics.setFont(love.graphics.newFont("fonts/PressStart2P-Regular.ttf", 32))

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(settings.SHOW_HITBOX == 1)
	world:addCollisionClass("Wall")
	world:addCollisionClass("Anchor", { ignores = { "Wall" } })
	world:addCollisionClass("Player", { ignores = { "Anchor" } })
	world:addCollisionClass("Enemy", { ignores = { "Anchor", "Player" } })
	world:addCollisionClass("Door", { ignores = { "Wall", "Anchor" } })
	world:addCollisionClass("Glass")
	world:addCollisionClass("Bullet_Player", { ignores = { "Player", "Bullet_Player", "Anchor" } })
	world:addCollisionClass("Bullet_Enemy", { ignores = { "Enemy", "Bullet_Enemy", "Anchor" } })

	mainEffect = moonshine(moonshine.effects.scanlines)
						  .chain(moonshine.effects.vignette)
	mainEffect.scanlines.opacity = 0.05
	mainEffect.vignette.radius = 1.35
	mainEffect.vignette.softness = 0.3

    camera = Camera()
    camera:setFollowLerp(0.2)
    camera:setFollowLead(0)
	camera:setFollowStyle("LOCKON")
    camera.scale = settings.ZOOM
	
	wm = WeaponManager:new()

    player = Player:new(world)
	player:setWeapon(wm:createWeapon("pistol"))

	bm = BulletManager:new()
	
    cursor = Cursor:new()
	
    level = LevelManager:new()
    level:loadLevel1Part1(world, player)
end

function love.update(dt)
	if love.mouse.isDown(1) then
		if player.weapon and player.weapon.isAutomatic then
			player:tryShoot(camera, bm, world)
		end
    end
	
    level:update(camera, player, bm, world, dt)
	
    world:update(dt)
	
	camera:update(dt)
    camera:follow(player.x, player.y)
end

function love.draw()
	mainEffect(function()
		love.graphics.clear(97 / 255, 79 / 255, 143 / 255, 1)

		level:drawDown(camera)
		
		player:draw(camera)
		level:drawEnemies(camera)
		
		bm:draw(camera)
		
		level:drawDoors(camera)
		
		level:drawUp(camera)
		
		level:drawExit(camera)

		if settings.SHOW_HITBOX == 1 then
			camera:attach()
			world:draw(0.4)
			camera:detach()
		end
		
		player:drawAmmo(wm)
		
		cursor:draw()
    end)
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
end

function love.mousepressed(x, y, button)
    if button == 1 then
		if player.weapon and player.weapon.isAutomatic == false then
			player:tryShoot(camera, bm, world)
		end
    end
end