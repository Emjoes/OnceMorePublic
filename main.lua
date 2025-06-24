local wf = require "libraries.windfield"
local moonshine = require "libraries.moonshine"
local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"
local Camera = require "libraries.stalker_x"

local Cursor = require "hud.cursor"
local BulletManager = require "classes.bulletmanager"
local LevelManager = require "classes.levelmanager"
local WeaponManager = require "classes.weaponmanager"
local settings = require "settings"

local camera, cursor, bm, player, level, fonts, gamestates

function love.load()
	gamestates = {
		scene_01_01 = require "gamestates.scenes.scene_01_01",
		level_01_01 = require "gamestates.levels.level_01_01",
		level_01_02 = require "gamestates.levels.level_01_02",
	}

	fonts = {
		pixel32 = love.graphics.newFont("fonts/PressStart2P-Regular.ttf", 32),
		pixel128 = love.graphics.newFont("fonts/PressStart2P-Regular.ttf", 128),
	}

	love.filesystem.setIdentity("Once More")
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
	love.graphics.setFont(fonts.pixel32)

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(settings.SHOW_HITBOX == 1)
	
	world:addCollisionClass("Exit")
	world:addCollisionClass("Wall", { ignores = { "Exit" } })
	world:addCollisionClass("Anchor", { ignores = { "Wall", "Exit" } })
	world:addCollisionClass("Player", { ignores = { "Anchor", "Exit" } })
	world:addCollisionClass("Enemy", { ignores = { "Anchor", "Player", "Exit" } })
	world:addCollisionClass("Door", { ignores = { "Wall", "Anchor", "Door", "Exit" } })
	world:addCollisionClass("Glass", { ignores = { "Exit" } })
	world:addCollisionClass("Bullet_Player", { ignores = { "Player", "Bullet_Player", "Anchor", "Exit" } })
	world:addCollisionClass("Bullet_Enemy", { ignores = { "Enemy", "Bullet_Enemy", "Anchor", "Exit" } })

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
	
    cursor = Cursor:new()
	
	params = {
		camera = camera, 
		bm = bm, 
		world = world, 
		cursor = cursor, 
		effect = effect,
		wm = wm,
		gamestates = gamestates,
		fonts = fonts
	}
	
	Gamestate.registerEvents()
	Gamestate.switch(gamestates.scene_01_01, params)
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