local json = require "libraries.dkjson"

local settings = require "config.settings"
local display = require "config.display"

local options = {}

local defaultSettings = {
    controls = {
		move        = "wasd",        -- Just helper
        up          = "w",           -- Move up
        down        = "s",           -- Move down
        left        = "a",           -- Move left
        right       = "d",           -- Move right
		shoot       = "lmb",         -- Shoot with weapon
		aim         = "rmb",         -- Weapon aim
		pick        = "e",           -- Pick/drop weapon
		slow        = "space",       -- Use slowmotion
		perk        = "lshift",      -- Use perk
        restart     = "r",           -- Restart level
        skip        = "space",       -- Skip scene
    },
    video = {
		window      = "1920 x 1080", -- Window size
		mode        = 1,             -- Window mode
        shake       = 1,             -- Enable or disable screen shake effect
        fps         = 0,             -- Target frames per second
		showFps     = 0,             -- Shows FPS counter in corner
    },
    audio = {
        master      = 0.3,           -- Master volume (0.0 - 1.0)
        music       = 0.3,           -- Music volume (0.0 - 1.0)
        sound       = 0.3,           -- Sound effects volume (0.0 - 1.0)
    },
    game = {
		language    = "english",     -- Translate language
        skipSeen    = 1,             -- Cutscene in levels skip mode
		aimOnSwitch = 0,             -- Aim on switching stages if has weapon
		aimOnPick   = 0,             -- Aim on picking weapon
    }
}

local description = {
    controls = {
        { "move", { type = "Control" } },
        { "shoot", { type = "Control" } },
        { "aim", { type = "Control" } },
        { "pick", { type = "Control" } },
        { "restart", { type = "Control" } },
        { "perk", { type = "Control" } },
        { "slow", { type = "Control" } },
        { "skip", { type = "Control" } },
    },
    video = {
        { "window", { type = "Select", list = {
			"1280 x 720",
			"1366 x 768",
			"1600 x 900",
			"1920 x 1080",
			"2560 x 1440",
		},
		onChange = function(option, hf)
			local w, h = tostring(option):match("^(%d+)%s*[xX]%s*(%d+)$")
			if w and h then
				w = tonumber(w)
				h = tonumber(h)
				options.video.mode = 0
				display.applyMode("windowed", { width = w, height = h, resizable = true })
				hf.clearOutlineCache()
			end
			
			return "window"
		end } },
        { "mode", { type = "Select", list = { 
			0,
			1,
		}, drawList = {
			"windowed",
			"desktop",
		}, onChange = function(option, hf)
			local w, h = tostring(options.video.window):match("^(%d+)%s*[xX]%s*(%d+)$")
			if w and h then
				w = tonumber(w)
				h = tonumber(h)
			end
		
			if option == 0 then
				display.applyMode("windowed", { width = w, height = h, resizable = true })
			elseif option == 1 then
				display.applyMode("desktop", { width = w, height = h, resizable = false })
			end
			
			hf.clearOutlineCache()
			
			return "mode"
		end	} },
        { "shake", { type = "Select", list = { 
			1,
			0,
		}, drawList = {
			"yes",
			"no",
		} } },
        { "fps", { type = "Select", list = {
			30,
			60,
			144,
			240,
			0
		}, drawList = {
			30,
			60,
			144,
			240,
			"no",
		} } },
        { "showFps", { type = "Select", list = { 
			1,
			0,
		}, drawList = {
			"yes",
			"no",
		} } },
    },
    audio = {
        { "master", { type = "Slider", min = 0, max = 1, mult = 100 } },
        { "music", { type = "Slider", min = 0, max = 1, mult = 100 } },
        { "sound", { type = "Slider", min = 0, max = 1, mult = 100 } },
    },
    game = {
        { "language", { type = "Select", list = { 
			"russian",
			"english",
		}, drawList = {
			"русский",
			"english",
		} } },
        { "skipSeen", { type = "Select", list = { 
			0,
			1,
			2,
		}, drawList = {
			"skip_never",
			"skip_first",
			"skip_always",
		} } },
        { "aimOnSwitch", { type = "Select", list = { 
			1,
			0,
		}, drawList = {
			"yes",
			"no",
		} } },
        { "aimOnPick", { type = "Select", list = { 
			1,
			0,
		}, drawList = {
			"yes",
			"no",
		} } },
    }
}

local optionsFile = "options.json"

local function getHF()
    return require("classes.helpers.helpfunctions")
end

local function getAM()
    return require("classes.managers.audiomanager")
end

local function deepMerge(base, overrides)
    local result = {}
    for k, v in pairs(base) do
        if type(v) == "table" then
            result[k] = deepMerge(v, (overrides and overrides[k]) or {})
        else
            result[k] = (overrides and overrides[k]) ~= nil and overrides[k] or v
        end
    end
    if overrides then
        for k, v in pairs(overrides) do
            if result[k] == nil then
                result[k] = v
            end
        end
    end
    return result
end

local function filterFunctions(t)
    local out = {}
    for k, v in pairs(t) do
        if type(v) == "table" then
            out[k] = filterFunctions(v)
        elseif type(v) ~= "function" then
            out[k] = v
        end
    end
    return out
end

function options.load()
    if love.filesystem.getInfo(optionsFile) then
        local contents = love.filesystem.read(optionsFile)
        local data, _, err = json.decode(contents)
        if data then
            local merged = deepMerge(defaultSettings, data)
            for k, v in pairs(merged) do
                options[k] = v
            end
        else
            options.reset()
        end
    else
        options.reset()
    end
end

function options.save()
    local toSave = filterFunctions(options)
    local contents = json.encode(toSave, { indent = true })
    love.filesystem.write(optionsFile, contents)
end

function options.reset(manual)
    local merged = deepMerge(defaultSettings, {})
	
	if manual then
		merged.game.language = options.game.language
		
		if merged.video.mode ~= options.video.mode or merged.video.window ~= options.video.window then
			local w, h = tostring(merged.video.window):match("^(%d+)%s*[xX]%s*(%d+)$")
			if w and h then
				w = tonumber(w)
				h = tonumber(h)
			end
		
			if merged.video.mode == 0 then
				display.applyMode("windowed", { width = w, height = h, resizable = true })
			elseif merged.video.mode == 1 then
				display.applyMode("desktop", { width = w, height = h, resizable = false })
			end
			
			getHF().clearOutlineCache()
		end
	end
	
    for k, v in pairs(merged) do
		options[k] = v
    end
			
	getAM():updateVolumes()
	
    options.save()
end

function options.getDescription(cat)
    local desc = description[cat]

    if settings.WEB_BUILD == 1 then
        local newDesc = {}
        for i = 1, #desc do
            local key = desc[i][1]
            if not (cat == "video" and (key == "window" or key == "mode")
					or cat == "game" and key == "aimOnSwitch") then
				
                table.insert(newDesc, desc[i])
            end
        end
        return newDesc
    end

    return desc
end


return options
