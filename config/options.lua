local json = require "libraries.dkjson"

local options = {}

local defaultSettings = {
    controls = {
        up       = "w",       -- Move up
        down     = "s",       -- Move down
        left     = "a",       -- Move left
        right    = "d",       -- Move right
        restart  = "r",       -- Restart level
        skip     = "space",   -- Skip scene
		confirm  = "return",  -- Confirm choice
    },
    video = {
        shake    = 1,         -- Enable or disable screen shake effect
        fps      = 60,        -- Target frames per second
    },
    audio = {
        master   = 0.75,      -- Master volume (0.0 - 1.0)
        music    = 0.75,      -- Music volume (0.0 - 1.0)
        sound    = 0.75,      -- Sound effects volume (0.0 - 1.0)
    },
    game = {
		language = "english", -- Translate language
        skipSeen = 1,         -- Cutscene in levels skip mode: 
                              -- 0 = never skip scenes
                              -- 1 = skip scenes after first view
                              -- 2 = always skip scenes
    }
}

local description = {
    controls = {
        { "up", "Control" },
        { "down", "Control" },
        { "left", "Control" },
        { "right", "Control" },
        { "restart", "Control" },
        { "skip", "Control" },
		{ "confirm", "Control" },
    },
    video = {
        { "shake", "Checkbox" },
    },
    audio = {
        { "master", { type = "Slider", min = 0, max = 1, mult = 100 } },
        { "music", { type = "Slider", min = 0, max = 1, mult = 100 } },
        { "sound", { type = "Slider", min = 0, max = 1, mult = 100 } },
    },
    game = {
        { "skipSeen", "Checkbox" },
    }
}

local optionsFile = "options.json"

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
			print("RESET 1")
            options.reset()
        end
    else
		print("RESET 2")
        options.reset()
    end
end

function options.save()
    local toSave = filterFunctions(options)
    local contents = json.encode(toSave, { indent = true })
    love.filesystem.write(optionsFile, contents)
end

function options.reset()
    local merged = deepMerge(defaultSettings, {})
    for k, v in pairs(merged) do
        options[k] = v
    end
    options.save()
end

function options.getDescription(cat)
	return description[cat]
end

return options
