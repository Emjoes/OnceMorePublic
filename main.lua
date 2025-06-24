local wf = require "libraries.windfield"
local moonshine = require "libraries.moonshine"
local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"
local Camera = require "libraries.stalker_x"

local Cursor = require "hud.cursor"
local Player = require "entities.Player"
local BulletManager = require "classes.bulletmanager"
local LevelManager = require "classes.levelmanager"
local WeaponManager = require "classes.weaponmanager"
local settings = require "settings"

local camera, cursor, bm, player, level, fonts, gamestates

function love.load()
	gamestates = {
		scene_01_01 = require "gamestates.scenes.scene_01_01",
		level_01_01 = require "gamestates.levels.level_01_01"
	}

	fonts = {
		pixel32 = love.graphics.newFont("fonts/PressStart2P-Regular.ttf", 32),
		pixel128 = love.graphics.newFont("fonts/PressStart2P-Regular.ttf", 128)
	}

	love.filesystem.setIdentity("Once More")
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
	love.graphics.setFont(fonts.pixel32)

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(settings.SHOW_HITBOX == 1)
	world:addCollisionClass("Exit")
	world:addCollisionClass("Wall")
	world:addCollisionClass("Anchor", { ignores = { "Wall" } })
	world:addCollisionClass("Player", { ignores = { "Anchor" } })
	world:addCollisionClass("Enemy", { ignores = { "Anchor", "Player" } })
	world:addCollisionClass("Door", { ignores = { "Wall", "Anchor" } })
	world:addCollisionClass("Glass")
	world:addCollisionClass("Bullet_Player", { ignores = { "Player", "Bullet_Player", "Anchor" } })
	world:addCollisionClass("Bullet_Enemy", { ignores = { "Enemy", "Bullet_Enemy", "Anchor" } })

	effect = moonshine(moonshine.effects.scanlines).chain(moonshine.effects.vignette)
	effect.scanlines.opacity = 0.1
	effect.vignette.radius = 1.35
	effect.vignette.softness = 0.3

    camera = Camera()
    camera:setFollowLerp(0.2)
    camera:setFollowLead(0)
	camera:setFollowStyle("LOCKON")
    camera.scale = settings.ZOOM
	
	wm = WeaponManager:new()
	bm = BulletManager:new()

    player = Player:new(world)
	
    cursor = Cursor:new()
	
	params = {
		camera = camera, 
		player = player, 
		bm = bm, 
		world = world, 
		cursor = cursor, 
		effect = effect,
		wm = wm,
		gamestates = gamestates,
		fonts = fonts
	}
	
	Gamestate.registerEvents()
	Gamestate.switch(require("gamestates.scenes.scene_01_01"):new(), params)
end

function love.update(dt)
	Timer.update(dt)
end

function love.draw()

end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
end