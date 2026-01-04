function loadModules()
	utf8            = require "utf8"

	json            = require "libraries.dkjson"
	Gamestate       = require "libraries.hump.gamestate"
	Timer           = require "libraries.hump.timer"
	moonshine       = require "libraries.moonshine"
	ProFi           = require "libraries.profi"
	Camera          = require "libraries.stalker_x"
	suit            = require "libraries.suit"
	wf              = require "libraries.windfield"

	display         = require "config.display"
	options         = require "config.options"
	profiler        = require "config.profiler"
	settings        = require "config.settings"
	theme           = require "config.theme"
	
	ga              = require "classes.helpers.googleanalytics"
	hf              = require "classes.helpers.helpfunctions"
	hud             = require "classes.helpers.hud"
	pl              = require "classes.helpers.palette"
	SimpleAnimation = require "classes.helpers.simpleanimation"
	slow            = require "classes.helpers.slowmotion"
	SpriteSheet     = require "classes.helpers.spritesheet"
	TileLayer       = require "classes.helpers.tilelayer"
	TileSheet       = require "classes.helpers.tilesheet"

	Autodoor        = require "classes.entities.autodoor"
	Crane           = require "classes.entities.crane"
	Cursor          = require "classes.entities.cursor"
	Door            = require "classes.entities.door"
	Enemy           = require "classes.entities.enemy"
	Glass           = require "classes.entities.glass"
	Object          = require "classes.entities.object"
	Player          = require "classes.entities.player"
	Weapon          = require "classes.entities.weapon"

	GameManager     = require "classes.managers.gamemanager"
	am              = require "classes.managers.audiomanager"
	bm              = require "classes.managers.bulletmanager"
	cm              = require "classes.managers.corpsemanager"
	om              = require "classes.managers.objectmanager"
	pm              = require "classes.managers.perkmanager"
	sm              = require "classes.managers.savemanager"
	scm             = require "classes.managers.scoremanager"
	slm             = require "classes.managers.sniperlinesmanager"
	tm              = require "classes.managers.textmanager"
	wm              = require "classes.managers.weaponmanager"
end

local camera, cursor, player, fonts, gamestates
local _orig_getPosition, _orig_setPosition, _orig_mousepressed, _orig_mousereleased
local cached_mouse_gx, cached_mouse_gy = 0, 0
local screen_scale, screen_offset_x, screen_offset_y = 1, 0, 0

local function recomputeScreenTransform()
	if settings.WEB_BUILD == 1 then
        screen_scale = 1
        screen_offset_x = 0
        screen_offset_y = 0
        return
    end
	
	local screenW, screenH = love.graphics.getDimensions()
	
    screen_scale = math.min(screenW / settings.BASE_WIDTH, screenH / settings.BASE_HEIGHT)
    screen_offset_x = (screenW - settings.BASE_WIDTH * screen_scale) / 2
    screen_offset_y = (screenH - settings.BASE_HEIGHT * screen_scale) / 2
end

local function screenToGame(mx, my)
    local gx = (mx - screen_offset_x) / screen_scale
    local gy = (my - screen_offset_y) / screen_scale
    if gx < 0 then gx = 0 end
    if gx > settings.BASE_WIDTH then gx = settings.BASE_WIDTH end
    if gy < 0 then gy = 0 end
    if gy > settings.BASE_HEIGHT then gy = settings.BASE_HEIGHT end
    return gx, gy
end

function love.load()
    next_time = love.timer.getTime()

	imgs, imgsdata = scanImages("assets/gfx/imgs")
	audios = scanAudio("assets/sfx")
	
	loadModules()

	sm:load()
	options.load()
	
	canvas = love.graphics.newCanvas(settings.BASE_WIDTH, settings.BASE_HEIGHT, { format = "srgba8" })
	
	timers = {}

	local w, h = tostring(options.video.window):match("^(%d+)%s*[xX]%s*(%d+)$")
	if w and h then
		w = tonumber(w)
		h = tonumber(h)
	end
	
	if settings.WEB_BUILD == 1 then
		display.applyMode("windowed", { width = settings.BASE_WIDTH, height = settings.BASE_HEIGHT, resizable = false })
	elseif options.video.mode == 1 then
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
	
	if settings.DEBUG == 0 then
		settings.START_STATE   = "logo"
		settings.GOD_MODE      = 0
		settings.MOVE_CAMERA   = 0
		settings.SHOW_HITBOX   = 0
		settings.SHOW_AREAS    = 0
		settings.SHOW_PATHFIND = 0
		settings.SHOW_BEHAVIOR = 0
		settings.SHOW_GRID     = 0
	end

	gamestates = {
		logo            = require "states.uis.logo",
	
		console         = require "states.uis.console",
		
		main_menu       = require "states.uis.main_menu",
		options_menu    = require "states.uis.options_menu",
		levels_menu     = require "states.uis.levels_menu",
		pause_menu      = require "states.uis.pause_menu",
		level_completed = require "states.uis.level_completed",
		
		confirm_menu    = require "states.uis.confirm_menu",
		
		scene_restart   = require "states.scenes.scene_restart",
		scene_end       = require "states.scenes.scene_end",
		
		level_01_01     = require "states.levels.level_01_01",
		level_01_02     = require "states.levels.level_01_02",
		
		scene_01_01     = require "states.scenes.scene_01_01",
		scene_01_02     = require "states.scenes.scene_01_02",
		scene_01_03     = require "states.scenes.scene_01_03",
		
		level_02_01     = require "states.levels.level_02_01",
		level_02_02     = require "states.levels.level_02_02",
		level_02_03     = require "states.levels.level_02_03",
		
		scene_02_01     = require "states.scenes.scene_02_01",
		
		level_03_01     = require "states.levels.level_03_01",
		level_03_02     = require "states.levels.level_03_02",
		level_03_03     = require "states.levels.level_03_03",
		level_03_04     = require "states.levels.level_03_04",
		level_03_05     = require "states.levels.level_03_05",
		level_03_06     = require "states.levels.level_03_06",
	}

	fonts = {
		pixel12  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 12),
		pixel16  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 16),
		pixel20  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 20),
		pixel24  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 24),
		pixel28  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 28),
		pixel32  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 32),
		pixel48  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 48),
		pixel64  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 64),
		pixel72  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 72),
		pixel96  = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 96),
		pixel128 = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 128),
	}

	love.filesystem.setIdentity(settings.NAME)
    love.graphics.setDefaultFilter("nearest", "nearest")
	love.graphics.setFont(fonts.pixel32)
	
    love.mouse.setVisible(false)

    world = wf.newWorld(0, 0, true)
    world:setQueryDebugDrawing(true)
	
	slm.init(world)
	
	world:addCollisionClass("Exit", { ignores = { "Exit" } })
	world:addCollisionClass("Object", { ignores = { "Exit", "Object" } })
	world:addCollisionClass("Bullet", { ignores = { "Exit", "Bullet" } })
	world:addCollisionClass("Bullet_Player", { ignores = { "Exit", "Bullet", "Bullet_Player" } })
	world:addCollisionClass("Bullet_Enemy", { ignores = { "Exit", "Bullet", "Bullet_Player", "Bullet_Enemy" } })
	world:addCollisionClass("InvWall", { ignores = { "Exit", "Object", "Bullet", "Bullet_Player", "Bullet_Enemy", "InvWall" } })
	world:addCollisionClass("EnemyShoulder", { ignores = { "Exit", "Object", "Bullet_Enemy", "InvWall", "EnemyShoulder" } })
	world:addCollisionClass("Wall", { ignores = { "Exit", "Object", "Bullet", "Bullet_Player", "Bullet_Enemy", "InvWall", "EnemyShoulder", "Wall" } })
	world:addCollisionClass("Hole", { ignores = { "Exit", "Object", "Bullet", "Bullet_Player", "Bullet_Enemy", "InvWall", "EnemyShoulder", "Wall", "Hole" } })
	world:addCollisionClass("Anchor", { ignores = { "Exit", "Object", "Bullet", "Bullet_Player", "Bullet_Enemy", "InvWall", "EnemyShoulder", "Wall", "Hole", "Anchor" } })
	world:addCollisionClass("Glass", { ignores = { "Exit", "Object", "InvWall", "EnemyShoulder", "Wall", "Hole", "Anchor", "Glass" } })
	world:addCollisionClass("Door", { ignores = { "Exit", "InvWall", "EnemyShoulder", "Wall", "Hole", "Anchor", "Glass", "Door" } })
	world:addCollisionClass("Corpse", { ignores = { "Exit", "Bullet", "Bullet_Player", "Bullet_Enemy", "InvWall", "EnemyShoulder", "Hole", "Anchor", "Door", "Corpse" } })
	world:addCollisionClass("Enemy", { ignores = { "Exit", "Bullet", "Bullet_Player", "Bullet_Enemy", "InvWall", "EnemyShoulder", "Hole", "Anchor", "Corpse", "Enemy" } })
	world:addCollisionClass("Player", { ignores = { "Exit", "Bullet_Player", "EnemyShoulder", "Anchor", "Corpse", "Player" } })
	
	if settings.WEB_BUILD == 0 then
		effect = moonshine(moonshine.effects.chromasep)
		.chain(moonshine.effects.godsray)
		.chain(moonshine.effects.glow)
		.chain(moonshine.effects.vignette)
		.chain(moonshine.effects.scanlines)
		.chain(moonshine.effects.colorgradesimple)
		
		effect.scanlines.opacity = 0.1
		effect.chromasep.radius = 0.75
		effect.chromasep.angle = 0.0
		effect.godsray.decay = 0.1
		effect.glow.strength = 0.2
		effect.glow.min_luma = 0.9
		effect.vignette.radius = 1.7
		effect.vignette.softness = 0.6
		effect.vignette.opacity = 0.75
		effect.colorgradesimple.factors = {1.12, 0.95, 1.08}
	end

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
		fonts = fonts,
	}
	
	for _, state in pairs(gamestates) do
		if type(state.load) == "function" then
			state.params = params
			state:load()
		end
	end
	
	local function wrapGamestateUpdates(states)
		for name, state in pairs(states) do
			local orig_update = state.update
			if type(orig_update) == "function" then
				state._orig_update = orig_update
				state.update = function(...)
					if love.window.hasFocus() then
						return orig_update(...)
					else
						state:loadUi()
					end
				end
			end
		end
	end

	wrapGamestateUpdates(gamestates)
	
	Gamestate.registerEvents()
	Gamestate.switch(gamestates[settings.START_STATE], params)
	
	originalDraw = love.draw

	recomputeScreenTransform()

	_orig_getPosition = love.mouse.getPosition
	_orig_setPosition = love.mouse.setPosition
	_orig_mousepressed = love.mousepressed
	_orig_mousereleased = love.mousereleased

	love.draw = function()
		local screenW, screenH = love.graphics.getDimensions()
		local scale = screen_scale
		local offsetX = screen_offset_x
		local offsetY = screen_offset_y
		
		love.graphics.setCanvas({canvas, stencil = true})
		love.graphics.clear()
		
		if settings.WEB_BUILD == 0 and (settings.DEBUG == 0 or not love.keyboard.isDown("c")) then
			effect(function()
				originalDraw()
			end)
		else
			originalDraw()
		end
		
		if settings.DEBUG == 1 or options.video.showFps == 1 then
			local prevFont = love.graphics.getFont()
			
			if not (settings.DEBUG == 0 and options.video.showFps == 1 and Gamestate.current().identity == "logo") then 
				love.graphics.setFont(fonts.pixel12)
				love.graphics.setColor(0.5, 0.5, 0.5, 0.5)
				
				love.graphics.print(love.timer.getFPS(), 1, 1)
			end
			
			if settings.DEBUG == 1 then
				local buildText = "Version " .. settings.VERSION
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

		recomputeScreenTransform()
		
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
	
	function love.mouse.getPosition()
		return cached_mouse_gx, cached_mouse_gy
	end

	function love.mouse.getX()
		return cached_mouse_gx
	end

	function love.mouse.getY()
		return cached_mouse_gy
	end

	function love.mouse.setPosition(gx, gy)
		local mx = gx * screen_scale + screen_offset_x
		local my = gy * screen_scale + screen_offset_y
		cached_mouse_gx, cached_mouse_gy = screenToGame(mx, my)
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

	function love.mousepressed(x, y, button, istouch, presses)
		local gx, gy = screenToGame(x, y)
		if _orig_mousepressed then
			_orig_mousepressed(gx, gy, button, istouch, presses)
		end
	end

	function love.mousereleased(x, y, button, istouch, presses)
		local gx, gy = screenToGame(x, y)
		if _orig_mousereleased then
			_orig_mousereleased(gx, gy, button, istouch, presses)
		end
	end
end

function love.update(dt)
	dt = settings.DEBUG == 1 and love.keyboard.isDown("v") and dt * 4 or dt
	
	recomputeScreenTransform()
	
	if options.video.fps ~= 0 then
		next_time = next_time + 1 / options.video.fps
	end

	local mx, my = _orig_getPosition()
	cached_mouse_gx, cached_mouse_gy = screenToGame(mx, my)

	if love.window.hasFocus() then
		Timer.update(dt)
	end
		
	profiler:update(dt)
end

function love.wheelmoved(x, y)
    if settings.DEBUG == 1 then
        camera.scale = math.max(1, math.min(settings.ZOOM, camera.scale + (y > 0 and 1 or (y < 0 and -1 or 0))))
    end
end

function love.focus(f)
	if f then
		am:resumeAllAudio()
	else
		am:pauseAllAudio()
	end
end

function scanImages(rootDir, opts)
    opts = opts or {}
    local incremental = opts.incremental or false
    local filesPerTick = opts.filesPerTick or 6
    local validExt = { png=true, jpg=true, jpeg=true, webp=true, bmp=true }

    local imgs = {}
    local imgsdata = {}

    local function isImageFile(name)
        local ext = name:match("%.([^%.]+)$")
        if not ext then return false end
        return validExt[ext:lower()] == true
    end

    local fileList = {}
    local function collect(dir)
        for _, item in ipairs(love.filesystem.getDirectoryItems(dir)) do
            local full = dir .. "/" .. item
            local info = love.filesystem.getInfo(full)
            if info and info.type == "directory" then
                collect(full)
            else
                if isImageFile(item) then
                    table.insert(fileList, full)
                end
            end
        end
    end

    collect(rootDir)

    local function loadSync()
        for _, full in ipairs(fileList) do
            local ok, data = pcall(love.image.newImageData, full)
            if ok and data then
                imgsdata[full] = data
                local ok2, img = pcall(love.graphics.newImage, data)
                if ok2 and img then
                    imgs[full] = img
					imgs[full]:setFilter("nearest", "nearest")
                else
                    local ok3, img2 = pcall(love.graphics.newImage, full)
                    if ok3 and img2 then imgs[full] = img2 end
                end
            else
                local ok4, img = pcall(love.graphics.newImage, full)
                if ok4 and img then
                    imgs[full] = img
                    local ok5, data2 = pcall(function() return img:getData() end)
                    if ok5 and data2 then imgsdata[full] = data2 end
                end
            end
        end
        return imgs, imgsdata
    end

    local function loadIncremental(doneCallback)
        local i = 1
        local total = #fileList
        Timer.every(0, function(t)
            local count = 0
            while i <= total and count < filesPerTick do
                local full = fileList[i]
                local ok, data = pcall(love.image.newImageData, full)
                if ok and data then
                    imgsdata[full] = data
                    local ok2, img = pcall(love.graphics.newImage, data)
                    if ok2 and img then imgs[full] = img end
                else
                    local ok3, img2 = pcall(love.graphics.newImage, full)
                    if ok3 and img2 then
                        imgs[full] = img2
                        local ok4, d = pcall(function() return img2:getData() end)
                        if ok4 and d then imgsdata[full] = d end
                    end
                end
                i = i + 1
                count = count + 1
            end

            if i > total then
                if type(doneCallback) == "function" then doneCallback(imgs, imgsdata) end
                return false
            end
        end)
    end

    if incremental then
        return loadIncremental, fileList
    else
        return loadSync()
    end
end

function scanAudio(rootDir, opts)
    opts = opts or {}
    local incremental = opts.incremental or false
    local filesPerTick = opts.filesPerTick or 6
    local defaultMode = opts.defaultMode or "static"
    local validExt = { ogg = true, wav = true, mp3 = true, aac = true }

    local sfx = {}

    local function isAudioFile(name)
        local ext = name:match("%.([^%.]+)$")
        if not ext then return false end
        return validExt[ext:lower()] == true
    end

    local fileList = {}
    local function collect(dir)
        for _, item in ipairs(love.filesystem.getDirectoryItems(dir)) do
            local full = dir .. "/" .. item
            local info = love.filesystem.getInfo(full)
            if info and info.type == "directory" then
                collect(full)
            else
                if isAudioFile(item) then
                    table.insert(fileList, full)
                end
            end
        end
    end
    collect(rootDir)

    local function modeForPath(full)
        local path = full:gsub("\\", "/"):lower()
        if path:find("/musics/") or path:find("/music/") then
            return "stream"
        elseif path:find("/sounds/") or path:find("/sfx/") then
            return "static"
        else
            return defaultMode
        end
    end

    local function relKey(full)
        local prefix = rootDir
        local normFull = full:gsub("\\", "/")
        local normPrefix = prefix:gsub("\\", "/")
        if normFull:sub(1, #normPrefix) == normPrefix then
            local k = normFull:sub(#normPrefix + 2)
            return k
        else
            return normFull
        end
    end

    local function loadSync()
        for _, full in ipairs(fileList) do
            local mode = modeForPath(full)
            local key = relKey(full)
            local ok, src = pcall(love.audio.newSource, full, mode)
            if ok and src then
                sfx[full] = src
            else
                local alt = (mode == "static") and "stream" or "static"
                local ok2, src2 = pcall(love.audio.newSource, full, alt)
                if ok2 and src2 then
                    sfx[full] = src2
                end
            end
        end
        return sfx
    end

    local function loadIncremental(doneCallback)
        local i = 1
        local total = #fileList
        Timer.every(0, function(t)
            local count = 0
            while i <= total and count < filesPerTick do
                local full = fileList[i]
                local key = relKey(full)
                local mode = modeForPath(full)
                local ok, src = pcall(love.audio.newSource, full, mode)
                if ok and src then
                    sfx[key] = src
                else
                    local alt = (mode == "static") and "stream" or "static"
                    local ok2, src2 = pcall(love.audio.newSource, full, alt)
                    if ok2 and src2 then
                        sfx[key] = src2
                    end
                end
                i = i + 1
                count = count + 1
            end

            if i > total then
                if type(doneCallback) == "function" then doneCallback(sfx) end
                return false
            end
        end)
    end

    if incremental then
        return loadIncremental, fileList
    else
        return loadSync()
    end
end

function getTimer(name)
    local t = timers[name]

    if not t then
        t = Timer:new()
        timers[name] = t
        return t
    end

    t:clear()

    return t
end

function makeTween(name, target, time, props, method)
    method = method or "in-out-quad"
	
	if not time or time <= 0 then
		getTimer(name):clear()
        for k, v in pairs(props) do
            target[k] = v
        end
		timers[name] = nil
		return
	end
	
    getTimer(name):tween(time, target, props, method, function()
        for k, v in pairs(props) do
            target[k] = v
        end
		timers[name] = nil
    end)
end