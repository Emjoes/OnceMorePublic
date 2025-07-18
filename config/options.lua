local json = require "libraries.dkjson"

local options = {}

local defaultSettings = {
    controls = {
        up       = "w",
        down     = "s",
        left     = "a",
        right    = "d",
		restart  = "r",
        skip     = "space"
    },
    video = {
        shake    = 1,
		fps      = 60
    },
	audio = {
		master   = 1,
		music    = 1,
		sound    = 1
	},
	game = {
		skipSeen = 1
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

function options.reset()
    local merged = deepMerge(defaultSettings, {})
    for k, v in pairs(merged) do
        options[k] = v
    end
    options.save()
end

return options
