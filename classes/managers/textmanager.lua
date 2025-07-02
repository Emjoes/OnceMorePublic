local utf8 = require "utf8"
local json = require "libraries.dkjson"

local settings = require "config.settings"

local TextManager = {}
TextManager.__index = TextManager

TextManager.typingDelay = settings.TEXT_SLOW_DELAY
TextManager.fastTypingDelay = settings.TEXT_FAST_DELAY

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

function TextManager.init(font)
    TextManager.font = font
end

function TextManager.load(sceneName, lang)
    local data = love.filesystem.read("dialogs.json")
    local parsed = json.decode(data)
	
	if parsed[lang] and parsed[lang][sceneName] then
		TextManager.texts = parsed[lang][sceneName]
	else
		TextManager.texts = parsed["english"][sceneName]	
	end
	
    TextManager.currentIndex = 1
    TextManager.currentText = TextManager.texts[1] and TextManager.texts[1].text or ""
    TextManager.currentTextLength = TextManager.currentText and utf8.len(TextManager.currentText) or 0
    TextManager.visibleLength = 0
    TextManager.timer = 0
    TextManager.speedUp = false
    TextManager.active = true
end

function TextManager.update(dt)
    if not TextManager.active or not TextManager.currentText then return end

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

    local screenWidth = love.graphics.getWidth()
    local screenHeight = love.graphics.getHeight()

    local prevFont = love.graphics.getFont()
    love.graphics.setFont(TextManager.font)

    local bytePos = utf8.offset(TextManager.currentText, TextManager.visibleLength + 1)
    local visible = bytePos and TextManager.currentText:sub(1, bytePos - 1) or TextManager.currentText

    local lineCount = 0
    for _ in visible:gmatch("[^\n]+") do
        lineCount = lineCount + 1
    end
    local textHeight = TextManager.font:getHeight() * lineCount

    local current = TextManager.texts[TextManager.currentIndex]
    local y
    if current and current.pos == "up" then
        y = -textHeight / 2 + settings.SCENE_LINES_HEIGHT / 2
    else
        y = screenHeight - textHeight / 2 - settings.SCENE_LINES_HEIGHT / 2
    end

    love.graphics.printf(visible, 0, y, screenWidth, "center")

    love.graphics.setFont(prevFont)
end

function TextManager.mousepressed()
    if not TextManager.active then return end

    if TextManager.visibleLength < TextManager.currentTextLength then
        TextManager.speedUp = true
    else
        TextManager.speedUp = false
        TextManager.currentIndex = TextManager.currentIndex + 1

        if TextManager.texts[TextManager.currentIndex] then
            TextManager.currentText = TextManager.texts[TextManager.currentIndex].text
            TextManager.currentTextLength = utf8.len(TextManager.currentText)
            TextManager.visibleLength = 0
            TextManager.timer = 0
        else
            TextManager.active = false
            if TextManager.doneCallback then
                TextManager.doneCallback()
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

    if TextManager.doneCallback then
        TextManager.doneCallback()
    end
end

return TextManager