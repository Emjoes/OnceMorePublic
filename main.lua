local wf = require "libraries.windfield"
local moonshine = require "libraries.moonshine"
local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"
local Camera = require "libraries.stalker_x"

local Cursor = require "classes.entities.cursor"

local hf = require "classes.helpers.helpfunctions"

local sm = require "classes.managers.savemanager"

local settings = require "config.settings"
local options = require "config.options"

local camera, cursor, player, fonts, gamestates

sm:load()

options.load()
options.reset()

function love.load()
	if settings.DEBUG == 0 then
		settings.GOD_MODE = 0
		settings.SHOW_HITBOX = 0
		settings.SHOW_GRID = 0
		settings.SHOW_AREAS = 0
		settings.SHOW_PATHFIND = 0
	end

	gamestates = {
		main_menu = require "states.uis.main_menu",
		
		scene_02_01 = require "states.scenes.scene_02_01",
		scene_02_02 = require "states.scenes.scene_02_02",
		scene_02_03 = require "states.scenes.scene_02_03",
		
		scene_restart = require "states.scenes.scene_restart",
		scene_complete = require "states.scenes.scene_complete",
		scene_end = require "states.scenes.scene_end",
		
		level_01_01 = require "states.levels.level_01_01",
		level_01_02 = require "states.levels.level_01_02",
		level_02_01 = require "states.levels.level_02_01",
		level_02_02 = require "states.levels.level_02_02",
	}

	fonts = {
		pixel12 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 12),
		pixel16 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 16),
		pixel32 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 32),
		pixel72 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 72),
		pixel96 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 96),
		pixel128 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 128),
	}

	love.filesystem.setIdentity(settings.NAME)
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
	love.graphics.setFont(fonts.pixel32)

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(true)
	
	world:addCollisionClass("Exit")
	world:addCollisionClass("Bullet_Player")
	world:addCollisionClass("Bullet_Enemy")
	world:addCollisionClass("InvWall")
	world:addCollisionClass("Wall", { ignores = { "Wall", "Exit" } })
	world:addCollisionClass("Anchor", { ignores = { "Wall", "Exit" } })
	world:addCollisionClass("Player", { ignores = { "Anchor", "Exit" } })
	world:addCollisionClass("Door", { ignores = { "Wall", "Anchor", "Door", "Exit" } })
	world:addCollisionClass("Glass", { ignores = { "Exit" } })
	world:addCollisionClass("Enemy", { ignores = { "Anchor", "Enemy", "Exit", "InvWall" } })

	effect = moonshine(moonshine.effects.scanlines).chain(moonshine.effects.vignette)
	effect.scanlines.opacity = 0.1
	effect.vignette.radius = 1.35
	effect.vignette.softness = 0.3

    camera = Camera()
    camera:setFollowLerp(0.2)
    camera:setFollowLead(0)
	camera:setFollowStyle("LOCKON")
    camera.scale = settings.ZOOM
	camera.draw_deadzone = settings.SHOW_AREAS == 1
	
    cursor = Cursor:new()
	
	params = {
		camera = camera,
		world = world, 
		cursor = cursor,
		gamestates = gamestates,
		fonts = fonts,
		lang = settings.LANGUAGE
	}
	
	for _, state in pairs(gamestates) do
		if type(state.load) == "function" then
			state.params = params
			state:load()
		end
	end

	local debugStart = gamestates.main_menu
	
	Gamestate.registerEvents()
	Gamestate.switch(settings.DEBUG == 0 and gamestates.main_menu or debugStart, params)
	
	local screenW, screenH = love.graphics.getDimensions()
	canvas = love.graphics.newCanvas(screenW, screenH)
	
	originalDraw = love.draw

	love.draw = function()
		love.graphics.setCanvas(canvas)
		love.graphics.clear()
		
		effect(function()
			originalDraw()
		end)
		
		if settings.SHOW_GRID == 1 then
			hf.drawGrid(camera)
		end
		
        local prevFont = love.graphics.getFont()
        love.graphics.setFont(fonts.pixel12)
        love.graphics.setColor(0.5, 0.5, 0.5, 0.5)
		
        love.graphics.print(love.timer.getFPS(), 10, 10)
		
		local buildText = "Build " .. settings.VERSION
		local textWidth = fonts.pixel12:getWidth(buildText)
		love.graphics.print(buildText, love.graphics.getWidth() - textWidth - 10, 10)
		
        love.graphics.setFont(prevFont)
        love.graphics.setColor(1, 1, 1)
		
		love.graphics.setCanvas()
		
		love.graphics.setBlendMode("alpha", "premultiplied")
		love.graphics.draw(canvas)
		love.graphics.setBlendMode("alpha")
    end
end

function love.update(dt)
	Timer.update(dt)
end

function love.keypressed(key)
    if settings.DEBUG == 1 and key == "lshift" and love.keyboard.isDown("lctrl") then
        love.event.quit()
    end
end

function love.wheelmoved(x, y)
    if settings.DEBUG == 1 then
        camera.scale = math.max(1, math.min(6, camera.scale + (y > 0 and 1 or (y < 0 and -1 or 0))))
    end
end