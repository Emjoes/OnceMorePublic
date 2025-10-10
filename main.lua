pl = require "classes.helpers.palette"

local wf = require "libraries.windfield"
local moonshine = require "libraries.moonshine"
local Gamestate = require "libraries.hump.gamestate"
local Timer = require "libraries.hump.timer"
local Camera = require "libraries.stalker_x"
local suit = require "libraries.suit"

local Cursor = require "classes.entities.cursor"

local hf = require "classes.helpers.helpfunctions"

local sm = require "classes.managers.savemanager"
local slm = require "classes.managers.sniperlinesmanager"

local display = require "config.display"
local settings = require "config.settings"
local options = require "config.options"
local theme = require "config.theme"
local profiler = require "config.profiler"

local camera, cursor, player, fonts, gamestates

sm:load()
options.load()

function love.load()
    next_time = love.timer.getTime()
	
	local w, h = tostring(options.video.window):match("^(%d+)%s*[xX]%s*(%d+)$")
	if w and h then
		w = tonumber(w)
		h = tonumber(h)
	end
	
	if options.video.mode == 1 then
		display.applyMode("desktop", { width = w, height = h, resizable = false })
	elseif options.video.mode == 0 then
		display.applyMode("windowed", { width = w, height = h, resizable = true })
	end
	
	if jit then
		jit.on()
		if jit.opt then
			jit.opt.start("hotloop=2", "maxmcode=200")
		end
	end

	canvas = love.graphics.newCanvas(settings.BASE_WIDTH, settings.BASE_HEIGHT)
	
	if settings.DEBUG == 0 then
		settings.GOD_MODE = 0
		settings.START_STATE = "logo"
		settings.MOVE_CAMERA = 0
		settings.SHOW_HITBOX = 0
		settings.SHOW_AREAS = 0
		settings.SHOW_PATHFIND = 0
		settings.SHOW_BEHAVIOR = 0
		settings.SHOW_GRID = 0
	end

	gamestates = {
		logo = require "states.uis.logo",
	
		console = require "states.uis.console",
		
		main_menu = require "states.uis.main_menu",
		options_menu = require "states.uis.options_menu",
		levels_menu = require "states.uis.levels_menu",
		pause_menu = require "states.uis.pause_menu",
		level_completed = require "states.uis.level_completed",
		
		confirm_menu = require "states.uis.confirm_menu",
		
		scene_restart = require "states.scenes.scene_restart",
		scene_end = require "states.scenes.scene_end",
		
		level_01_01 = require "states.levels.level_01_01",
		level_01_02 = require "states.levels.level_01_02",
		
		scene_01_01 = require "states.scenes.scene_01_01",
		scene_01_02 = require "states.scenes.scene_01_02",
		scene_01_03 = require "states.scenes.scene_01_03",
		
		level_02_01 = require "states.levels.level_02_01",
		level_02_02 = require "states.levels.level_02_02",
		level_02_03 = require "states.levels.level_02_03",
		
		scene_02_01 = require "states.scenes.scene_02_01",
		
		level_03_01 = require "states.levels.level_03_01",
		level_03_02 = require "states.levels.level_03_02",
		level_03_03 = require "states.levels.level_03_03",
		level_03_04 = require "states.levels.level_03_04",
		level_03_05 = require "states.levels.level_03_05",
		level_03_06 = require "states.levels.level_03_06",
		level_03_06 = require "states.levels.level_03_06",
	}

	fonts = {
		pixel12 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 12),
		pixel16 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 16),
		pixel20 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 20),
		pixel28 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 28),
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
	slm.init(world)
	
	world:addCollisionClass("Exit")
	world:addCollisionClass("Object")
	world:addCollisionClass("Bullet")
	world:addCollisionClass("Bullet_Player")
	world:addCollisionClass("Bullet_Enemy")
	world:addCollisionClass("InvWall")
	world:addCollisionClass("EnemyShoulder")
	world:addCollisionClass("Wall", { ignores = { "Wall", "Exit" } })
	world:addCollisionClass("Anchor", { ignores = { "Wall", "Exit" } })
	world:addCollisionClass("Player", { ignores = { "Anchor", "Exit" } })
	world:addCollisionClass("Glass", { ignores = { "Exit" } })
	world:addCollisionClass("Door", { ignores = { "Wall", "Glass", "Anchor", "Door", "Exit" } })
	world:addCollisionClass("Enemy", { ignores = { "Anchor", "Enemy", "Exit", "InvWall" } })
	world:addCollisionClass("Corpse", {
		ignores = {
			"Exit", "Bullet_Player", "Bullet_Enemy", "InvWall",
			"Anchor", "Player", "Enemy", "Corpse", "Door"
		}
	})

	effect = moonshine(moonshine.effects.scanlines).chain(moonshine.effects.vignette)
	effect.scanlines.opacity = 0.1
	effect.vignette.radius = 1.35
	effect.vignette.softness = 0.3

    camera = Camera()
    camera:setFollowLerp(0.2)
    camera:setFollowLead(0)
	camera:setDeadzone(canvas:getWidth() / 2 - 25, canvas:getHeight() / 2 - 25, 50, 50)
    camera.scale = settings.ZOOM
	camera.draw_deadzone = settings.SHOW_AREAS == 1
	
    cursor = Cursor:new()
	
	params = {
		camera = camera,
		world = world, 
		cursor = cursor,
		gamestates = gamestates,
		fonts = fonts
	}
	
	for _, state in pairs(gamestates) do
		if type(state.load) == "function" then
			state.params = params
			state:load()
		end
	end
	
	Gamestate.registerEvents()
	Gamestate.switch(gamestates[settings.START_STATE], params)
	
	originalDraw = love.draw

	love.draw = function()
		local screenW, screenH = love.graphics.getDimensions()
		local scale = math.min(screenW / settings.BASE_WIDTH, screenH / settings.BASE_HEIGHT)

		local offsetX = (screenW - settings.BASE_WIDTH * scale) / 2
		local offsetY = (screenH - settings.BASE_HEIGHT * scale) / 2
	
		love.graphics.setCanvas(canvas)
		love.graphics.clear()
		
		effect(function()
			originalDraw()
		end)
		
		if settings.DEBUG == 1 or options.video.showFps == 1 then
			local prevFont = love.graphics.getFont()
			love.graphics.setFont(fonts.pixel12)
			love.graphics.setColor(0.5, 0.5, 0.5, 0.5)
			
			love.graphics.print(love.timer.getFPS(), 1, 1)
			
			if settings.DEBUG == 1 then
				local buildText = "Build " .. settings.VERSION
				local textWidth = fonts.pixel12:getWidth(buildText)
				love.graphics.print(buildText, canvas:getWidth() - textWidth - 1, 1)
				
				if profiler.active then
					love.graphics.setColor(1, 0, 0, 0.6)
					love.graphics.circle("fill", canvas:getWidth() - 20, canvas:getHeight() - 20, 10)
				end
			end
			
			love.graphics.setFont(prevFont)
			love.graphics.setColor(1, 1, 1)
		end
		
		love.graphics.setCanvas()

		love.graphics.setBlendMode("alpha", "premultiplied")
		love.graphics.draw(canvas, offsetX, offsetY, 0, scale)
		love.graphics.setBlendMode("alpha")
 
		if options.video.fps ~= 0 then
			local cur_time = love.timer.getTime()
			if next_time <= cur_time then
			   next_time = cur_time
			   return
			end
			love.timer.sleep(next_time - cur_time)
		end
    end
	
	local function toGameCoords(mx, my)
		local screenW, screenH = love.graphics.getDimensions()
		local scale = math.min(screenW / settings.BASE_WIDTH, screenH / settings.BASE_HEIGHT)
		local offsetX = (screenW - settings.BASE_WIDTH * scale) / 2
		local offsetY = (screenH - settings.BASE_HEIGHT * scale) / 2

		local gx = (mx - offsetX) / scale
		local gy = (my - offsetY) / scale

		if gx < 0 then gx = 0 end
		if gx > settings.BASE_WIDTH  then gx = settings.BASE_WIDTH  end
		if gy < 0 then gy = 0 end
		if gy > settings.BASE_HEIGHT then gy = settings.BASE_HEIGHT end

		return gx, gy
	end

	local _orig_getPosition = love.mouse.getPosition
	function love.mouse.getPosition()
		local mx, my = _orig_getPosition()
		return toGameCoords(mx, my)
	end

	function love.mouse.getX()
		local mx, _ = _orig_getPosition()
		local gx, _ = toGameCoords(mx, 0)
		return gx
	end

	function love.mouse.getY()
		local _, my = _orig_getPosition()
		local _, gy = toGameCoords(0, my)
		return gy
	end

	local _orig_setPosition = love.mouse.setPosition
	function love.mouse.setPosition(gx, gy)
		local screenW, screenH = love.graphics.getDimensions()
		local scale = math.min(screenW / settings.BASE_WIDTH, screenH / settings.BASE_HEIGHT)
		local offsetX = (screenW - settings.BASE_WIDTH * scale) / 2
		local offsetY = (screenH - settings.BASE_HEIGHT * scale) / 2
		local mx = gx * scale + offsetX
		local my = gy * scale + offsetY
		return _orig_setPosition(mx, my)
	end

	function love.mouse.setX(gx)
		local gy = love.mouse.getY()
		return love.mouse.setPosition(gx, gy)
	end

	function love.mouse.setY(gy)
		local gx = love.mouse.getX()
		return love.mouse.setPosition(gx, gy)
	end
	
	local _orig_mousepressed = love.mousepressed
	function love.mousepressed(x, y, button, istouch, presses)
		local gx, gy = toGameCoords(x, y)
		if _orig_mousepressed then
			_orig_mousepressed(gx, gy, button, istouch, presses)
		end
	end

	local _orig_mousereleased = love.mousereleased
	function love.mousereleased(x, y, button, istouch, presses)
		local gx, gy = toGameCoords(x, y)
		if _orig_mousereleased then
			_orig_mousereleased(gx, gy, button, istouch, presses)
		end
	end
end

function love.update(dt)
	if options.video.fps ~= 0 then
		next_time = next_time + 1 / options.video.fps
	end

	Timer.update(dt)
	
	profiler:update(dt)
end

function love.wheelmoved(x, y)
    if settings.DEBUG == 1 then
        camera.scale = math.max(1, math.min(settings.ZOOM, camera.scale + (y > 0 and 1 or (y < 0 and -1 or 0))))
    end
end

function love.keypressed(key, scancode)
	if settings.DEBUG == 1 then
		if key == "f1" then
			if profiler.active then
				profiler:stopAndWriteReport()
			else
				profiler:start()
			end
		elseif key == "f2" then
			profiler:logMemorySnapshot()
		end
	end
end