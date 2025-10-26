local hf = require "classes.helpers.helpfunctions"

local options = require "config.options"

local AudioManager = {}
AudioManager.__index = AudioManager

local musicCache = {}
local soundInstances = {}
local pausedMusic = {}
local pausedSounds = {}

function AudioManager:getTypeFromPath(path)
	if path:match("musics") then
		return "music"
	end
	return "sound"
end

function AudioManager:calculateVolume(atype)
    return options.audio.master * (atype == "music" and options.audio.music or options.audio.sound)
end

function AudioManager:get(path)
    if not musicCache[path] then
        local atype = self:getTypeFromPath(path)
        local mode = atype == "music" and "stream" or "static"
        
        local success, source = pcall(love.audio.newSource, path, mode)
        if not success or not source then
            return nil
        end

        source:setVolume(self:calculateVolume(atype))
        if atype == "music" then 
            source:setLooping(true) 
        end

        musicCache[path] = { source = source, type = atype }
    end
    return musicCache[path]
end

function AudioManager:play(path, loop)
    local entry = self:get(path)
    if not entry then return end

    local source = entry.source
    local atype = entry.type
	
    if atype == "sound" then
        local s = source:clone()
        s:setVolume(self:calculateVolume(atype))
        s:setLooping(loop or false)
        s:play()

        soundInstances[#soundInstances + 1] = {s, path}
    elseif atype == "music" then
        source:setVolume(self:calculateVolume(atype))
        if not source:isPlaying() then
            source:setLooping(loop or false)
            source:play()
        end
    end
end

function AudioManager:stop(path)
    local entry = musicCache[path]
    if entry and entry.type == "music" then
        entry.source:stop()
    end
end

function AudioManager:updateVolumes()
    for _, entry in pairs(musicCache) do
        -- pcall на случай если source не валиден
        pcall(function() entry.source:setVolume(self:calculateVolume(entry.type)) end)
    end
    for i = #soundInstances, 1, -1 do
        local s = soundInstances[i][1]
        if s and s.setVolume then
            pcall(function() s:setVolume(self:calculateVolume("sound")) end)
        end
        if not s or not s.isPlaying or not s:isPlaying() then
            hf.removeByIndex(soundInstances, i)
        end
    end
end

function AudioManager:setVolume(type, value)
    if options.audio[type] ~= nil then
        options.audio[type] = value
        self:updateVolumes()
    end
end

function AudioManager:getVolume(type)
    return options.audio[type]
end

function AudioManager:stopAllSounds()
    for i = #soundInstances, 1, -1 do
        local s = soundInstances[i][1]
        if s and s.stop then pcall(function() s:stop() end) end
        hf.removeByIndex(soundInstances, i)
    end
end

function AudioManager:stopSounds(path)
    if not path then return end
    for i = #soundInstances, 1, -1 do
        local instPath = soundInstances[i][2]
        if instPath == path then
            local s = soundInstances[i][1]
            if s and s.stop then pcall(function() s:stop() end) end
            hf.removeByIndex(soundInstances, i)
        end
    end
end

function AudioManager:isPlayingSound(path)
	for _, s in ipairs(soundInstances) do
		if s[2] == path and s[1] and s[1].isPlaying and s[1]:isPlaying() then
			return true
		end
	end
	return false
end

function AudioManager:safePlaySound(path)
	if not self:isPlayingSound(path) then
		self:play(path)
	end
end

function AudioManager:isPlayingMusic(path)
	if path then
		local entry = musicCache[path]
		return entry and entry.type == "music" and entry.source:isPlaying() or false
	else
		for _, entry in pairs(musicCache) do
			if entry.type == "music" and entry.source:isPlaying() then
				return true
			end
		end
		return false
	end
end

function AudioManager:pauseAllAudio()
    pausedMusic = {}
    pausedSounds = {}

    for path, entry in pairs(musicCache) do
        if entry and entry.type == "music" and entry.source and entry.source.isPlaying then
            local ok, playing = pcall(function() return entry.source:isPlaying() end)
            if ok and playing then
                pausedMusic[path] = true
                pcall(function() entry.source:pause() end)
            end
        end
    end

    for i = #soundInstances, 1, -1 do
        local inst = soundInstances[i]
        local src = inst and inst[1]
        if src and src.isPlaying then
            local ok, playing = pcall(function() return src:isPlaying() end)
            if ok and playing then
                pcall(function() src:pause() end)
                pausedSounds[#pausedSounds + 1] = src
            end
        end
    end
end

function AudioManager:resumeAllAudio()
    for path, _ in pairs(pausedMusic) do
        local entry = musicCache[path]
        if entry and entry.type == "music" and entry.source and entry.source.play then
            pcall(function() entry.source:play() end)
        end
    end
    pausedMusic = {}

    for i = 1, #pausedSounds do
        local src = pausedSounds[i]
        if src and src.play then
            pcall(function() src:play() end)
        end
    end
    pausedSounds = {}
end

return AudioManager