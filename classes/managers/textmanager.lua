local utf8 = require "utf8"
local json = require "libraries.dkjson"

local settings = require "config.settings"
local options = require "config.options"

local TextManager = {}
TextManager.__index = TextManager

TextManager.typingDelay = settings.TEXT_SLOW_DELAY
TextManager.fastTypingDelay = settings.TEXT_FAST_DELAY
TextManager.offsetY = settings.TEXT_LINE_SPACING

TextManager.texts = {}
TextManager.currentIndex = 1
TextManager.currentText = ""
TextManager.currentTextLength = 0
TextManager.visibleLength = 0
TextManager.timer = 0
TextManager.speedUp = false
TextManager.active = false
TextManager.font = nil
TextManager.doneCallback = nil
TextManager.gamemanager = nil
TextManager.lastCameraIndex = -1
TextManager.buttonSkipped = false
TextManager.characters = {}

function TextManager.load(sceneName, gamemanager)
	local lang = options.game.language

    local data = love.filesystem.read("config/dialogs.json")
    local parsed = json.decode(data)

    TextManager.characters = parsed[lang].meta.characters or parsed["english"].meta.characters
    if parsed[lang] and parsed[lang][sceneName] then
        TextManager.texts = parsed[lang][sceneName]
    else
        TextManager.texts = parsed["english"][sceneName]
    end

    TextManager.gamemanager = gamemanager
    TextManager.currentIndex = 1
    TextManager.currentText = TextManager.texts[1] and TextManager.texts[1].text or ""
    TextManager.currentTextLength = utf8.len(TextManager.currentText or "")
    TextManager.visibleLength = 0
    TextManager.timer = 0
    TextManager.speedUp = false
    TextManager.active = true
    TextManager.lastCameraIndex = -1
	TextManager.buttonSkipped = false
end

function TextManager.update(dt)
    if not TextManager.active or not TextManager.currentText then return end

    local current = TextManager.texts[TextManager.currentIndex]
    if current and current.camera and TextManager.lastCameraIndex ~= TextManager.currentIndex then
        local r, c, t = current.camera[1], current.camera[2], current.camera[3]
        if TextManager.gamemanager and TextManager.gamemanager.lockCamera and settings.TEXT_MOVE_CAMERA == 1 then
            TextManager.gamemanager:lockCamera(r, c, t or 0.25)
            TextManager.lastCameraIndex = TextManager.currentIndex
        end
    end

    local delay = TextManager.speedUp and TextManager.fastTypingDelay or TextManager.typingDelay
    TextManager.timer = TextManager.timer + dt

    while TextManager.timer >= delay do
        TextManager.timer = TextManager.timer - delay
        TextManager.visibleLength = TextManager.visibleLength + 1
        if TextManager.visibleLength >= TextManager.currentTextLength then
            TextManager.visibleLength = TextManager.currentTextLength
            break
        end
    end
end

function TextManager.draw()
    if not TextManager.active or not TextManager.currentText then return end

    local screenWidth = canvas:getWidth()
    local screenHeight = canvas:getHeight()
	
	local offsetY = TextManager.offsetY

    local font = love.graphics.newFont("assets/gfx/fonts/PressStart2P-Regular.ttf", 16)
    local prevFont = love.graphics.getFont()
    love.graphics.setFont(font)

    local bytePos = utf8.offset(TextManager.currentText, TextManager.visibleLength + 1)
    local visible = bytePos and TextManager.currentText:sub(1, bytePos - 1) or TextManager.currentText

    local lines = {}
    for line in visible:gmatch("([^\n]*)") do
        if line ~= "" then table.insert(lines, line) end
    end

    local lineHeight = font:getHeight()
    local totalHeight = #lines * (lineHeight + offsetY) - offsetY

    local current = TextManager.texts[TextManager.currentIndex]
    local startX = screenWidth / 2
    local startY = screenHeight - settings.SCENE_LINES_HEIGHT / 2
    if current.pos == "up" then
        startY = settings.SCENE_LINES_HEIGHT / 2
    end
    startY = startY - totalHeight / 2

    local nameMeta = TextManager.characters[current.char]
    local nameStr, nameWidth = "", 0
    if nameMeta then
        nameStr = nameMeta.name .. ": "
        nameWidth = font:getWidth(nameStr)
    end

    for i, line in ipairs(lines) do
        local y = startY + (i - 1) * (lineHeight + offsetY)

        if i == 1 and nameMeta then
            local hex = nameMeta.color
            local r = tonumber(hex:sub(2,3), 16) / 255
            local g = tonumber(hex:sub(4,5), 16) / 255
            local b = tonumber(hex:sub(6,7), 16) / 255
			
            love.graphics.setColor(r, g, b)
			
            love.graphics.print(nameStr, startX - (nameWidth + font:getWidth(line)) / 2, y)
			
            love.graphics.setColor(1, 1, 1)
			
            love.graphics.print(line, startX - font:getWidth(line) / 2 + nameWidth / 2, y)
        else
            love.graphics.print(line, startX - font:getWidth(line) / 2, y)
        end
    end

    love.graphics.setFont(prevFont)
    love.graphics.setColor(1, 1, 1)
end

function TextManager.mousepressed(x, y, button)
    if not TextManager.active then return end
	
	if settings.DEBUG == 1 and button == 3 then
        TextManager.active = false
		
		local current = TextManager.texts[#TextManager.texts]
		
		if current and current.camera and not TextManager.buttonSkipped then
			local r, c, t = current.camera[1], current.camera[2], current.camera[3]
			if TextManager.gamemanager and TextManager.gamemanager.lockCamera and settings.TEXT_MOVE_CAMERA == 1 then
				TextManager.buttonSkipped = true
				TextManager.gamemanager:lockCamera(r, c, t or 0.25)
				TextManager.lastCameraIndex = TextManager.currentIndex
			end
		end
		
        if TextManager.doneCallback then TextManager.doneCallback() end
		
        return
    end
	
	if button == 1 or button == 2 then
		if TextManager.visibleLength < TextManager.currentTextLength then
			TextManager.speedUp = true
		else
			TextManager.speedUp = false
			TextManager.currentIndex = TextManager.currentIndex + 1
			if TextManager.texts[TextManager.currentIndex] then
				local next = TextManager.texts[TextManager.currentIndex]
				TextManager.currentText = next.text
				TextManager.currentTextLength = utf8.len(next.text)
				TextManager.visibleLength = 0
				TextManager.timer = 0
			else
				TextManager.active = false
				if TextManager.doneCallback then TextManager.doneCallback() end
			end
		end
	end
end

function TextManager.isFinished()
    return not TextManager.active
end

function TextManager.onFinish(callback)
    TextManager.doneCallback = callback
end

function TextManager.clear()
    TextManager.texts = {}
    TextManager.currentIndex = 1
    TextManager.currentText = ""
    TextManager.currentTextLength = 0
    TextManager.visibleLength = 0
    TextManager.timer = 0
    TextManager.speedUp = false
    TextManager.active = false
    TextManager.lastCameraIndex = -1
	TextManager.buttonSkipped = false
    if TextManager.doneCallback then TextManager.doneCallback() end
end

function TextManager:getGlobal(name)
	local lang = options.game.language
	
    if not self.globals then
        local data = love.filesystem.read("config/dialogs.json")
        local parsed = json.decode(data)
        self.globals = parsed
    end
	
    return self.globals[lang].meta.globals[name]
end

function TextManager.upper(str, limit)
	local lang = options.game.language
	str = tostring(str)

	if lang == "russian" then
		local map = {
			["а"]="А", ["б"]="Б", ["в"]="В", ["г"]="Г", ["д"]="Д", ["е"]="Е",
			["ё"]="Ё", ["ж"]="Ж", ["з"]="З", ["и"]="И", ["й"]="Й", ["к"]="К",
			["л"]="Л", ["м"]="М", ["н"]="Н", ["о"]="О", ["п"]="П", ["р"]="Р",
			["с"]="С", ["т"]="Т", ["у"]="У", ["ф"]="Ф", ["х"]="Х", ["ц"]="Ц",
			["ч"]="Ч", ["ш"]="Ш", ["щ"]="Щ", ["ъ"]="Ъ", ["ы"]="Ы", ["ь"]="Ь",
			["э"]="Э", ["ю"]="Ю", ["я"]="Я"
		}

		local count = 0
		
		return (str:gsub("[%z\1-\127\194-\244][\128-\191]*", function(c)
			count = count + 1
			if not limit or count <= limit then
				return map[c] or string.upper(c)
			else
				return c
			end
		end))
	else
		if not limit then
			return string.upper(str)
		end
		
		local result = {}
		local i = 0
		
		for uchar in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			i = i + 1
			if i <= limit then
				table.insert(result, string.upper(uchar))
			else
				table.insert(result, uchar)
			end
		end
		
		return table.concat(result)
	end
end

function TextManager.upperfirst(str)
	return TextManager.upper(str, 1)
end

return TextManager