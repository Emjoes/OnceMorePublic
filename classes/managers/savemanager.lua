local json = require "libraries.dkjson"

local SaveManager = {}
SaveManager.__index = SaveManager

SaveManager.saveFile = "savefile.json"

SaveManager.data = {
    level = 1,
}

function SaveManager:save()
    local encoded, err = json.encode(self.data, { indent = true	 })
    if not encoded then return end

    love.filesystem.write(self.saveFile, encoded)
end

function SaveManager:load()
    if love.filesystem.getInfo(self.saveFile) then
        local contents, size = love.filesystem.read(self.saveFile)
        local decoded, pos, err = json.decode(contents, 1, nil)
        if decoded then
            self.data = decoded
        end
	else
		self:save()
    end
end

function SaveManager:set(key, value)
    self.data[key] = value
	self:save()
end

function SaveManager:get(key, default)
    return self.data[key] or default or 1
end

function SaveManager:clearLevelStats(levelCount)
	for i = 1, levelCount do
		local highKey = "level_" .. string.format("%02d", i) .. "_highscore"
		local gradeKey = "level_" .. string.format("%02d", i) .. "_grade"
		self.data[highKey] = nil
		self.data[gradeKey] = nil
	end
	self:save()
end

return SaveManager
