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
TextManager.shown = {}

TextManager.dialogs = nil
TextManager.dialogIndex = 1
TextManager.dialogActive = false
TextManager.dialogVisibleLength = 0
TextManager.dialogTimer = 0
TextManager.dialogTimerSpeed = 1
TextManager.dialogSpeedUp = false
TextManager.dialogCurrentText = nil
TextManager.dialogCurrentLength = 0
TextManager.dialogCurrentPos = nil
TextManager.dialogHoldTime = 1.5
TextManager.dialogPauseTime = 0.75
TextManager._dialogState = "idle"
TextManager._dialogHoldTimer = 0
TextManager._dialogPauseTimer = 0

TextManager.buttonMarginHorizontal = 40
TextManager.buttonMarginVertical = 120
TextManager.buttonHeight = 40
TextManager.buttonPaddingHorizontal = 20
TextManager.buttonPaddingVertical = 10

TextManager.suicideTimers = nil
TextManager.suicideActive = false
TextManager._suicide_nxtIndex = nil
TextManager._suicide_prev = nil

TextManager._choiceDrawItems = {}

function TextManager._stripTags(s)
    if not s then return "" end
    return (s:gsub("<%/?[%w_]+>", ""))
end

function TextManager._getPlainLength(s)
    s = TextManager._stripTags(s or "")
    return utf8.len(s or "") or 0
end

function TextManager._buildVisibleLines(s, visibleChars)
    s = s or ""
    local len = #s
    local bytePos = 1
    local visibleLeft = visibleChars or 0

    local lines = {}
    local currLine = {}
    local currSegText = ""
    local currSegColor = nil

    local function flushSeg()
        if currSegText ~= "" then
            table.insert(currLine, { text = currSegText, color = currSegColor })
            currSegText = ""
        end
    end

    local function pushLine()
        flushSeg()
        table.insert(lines, currLine)
        currLine = {}
    end

    while bytePos <= len and visibleLeft > 0 do
        local ch = s:sub(bytePos, bytePos)
        if ch == "<" then
            local endpos = s:find(">", bytePos, true)
            if not endpos then
                local nxtByte = utf8.offset(s, 2, bytePos) or (len + 1)
                local uchar = s:sub(bytePos, nxtByte - 1)
                if uchar == "\n" then
                    flushSeg()
                    pushLine()
                else
                    currSegText = currSegText .. uchar
                    visibleLeft = visibleLeft - 1
                end
                bytePos = nxtByte
            else
                local tagContent = s:sub(bytePos + 1, endpos - 1)
                local isClosing = tagContent:sub(1,1) == "/"
                local tagName = isClosing and tagContent:sub(2) or tagContent
                flushSeg()
                if isClosing then
                    currSegColor = nil
                else
                    currSegColor = tagName
                end
                bytePos = endpos + 1
            end
        else
            local nxtByte = utf8.offset(s, 2, bytePos) or (len + 1)
            local uchar = s:sub(bytePos, nxtByte - 1)
            if uchar == "\n" then
                flushSeg()
                pushLine()
            else
                currSegText = currSegText .. uchar
                visibleLeft = visibleLeft - 1
            end
            bytePos = nxtByte
        end
    end

    flushSeg()
    if #currLine > 0 then
        table.insert(lines, currLine)
    end
    if #lines == 0 then table.insert(lines, {}) end
    return lines
end

function TextManager._buildAllSegments(s)
    s = s or ""
    local len = #s
    local bytePos = 1

    local segments = {}
    local currSegText = ""
    local currSegColor = nil

    local function flushSeg()
        if currSegText ~= "" then
            table.insert(segments, { text = currSegText, color = currSegColor })
            currSegText = ""
        end
    end

    while bytePos <= len do
        local ch = s:sub(bytePos, bytePos)
        if ch == "<" then
            local endpos = s:find(">", bytePos, true)
            if not endpos then
                local nxtByte = utf8.offset(s, 2, bytePos) or (len + 1)
                local uchar = s:sub(bytePos, nxtByte - 1)
                currSegText = currSegText .. uchar
                bytePos = nxtByte
            else
                local tagContent = s:sub(bytePos + 1, endpos - 1)
                local isClosing = tagContent:sub(1,1) == "/"
                local tagName = isClosing and tagContent:sub(2) or tagContent
                flushSeg()
                if isClosing then
                    currSegColor = nil
                else
                    currSegColor = tagName
                end
                bytePos = endpos + 1
            end
        else
            local nxtByte = utf8.offset(s, 2, bytePos) or (len + 1)
            local uchar = s:sub(bytePos, nxtByte - 1)
            if uchar == "\n" then
                flushSeg()
                table.insert(segments, { text = "\n", color = nil })
            else
                currSegText = currSegText .. uchar
            end
            bytePos = nxtByte
        end
    end

    flushSeg()
    return segments
end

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

	TextManager.textTag = sceneName
    TextManager.gamemanager = gamemanager
    TextManager.currentIndex = 1
    TextManager.currentText = TextManager.texts[1] and TextManager.texts[1].text or ""
    TextManager.currentTextLength = TextManager._getPlainLength(TextManager.currentText or "")
    TextManager.visibleLength = 0
    TextManager.timer = 0
    TextManager.speedUp = false
    TextManager.active = true
    TextManager.lastCameraIndex = -1
    TextManager.buttonSkipped = false
    TextManager.shown = {}
    TextManager.shown[TextManager.currentIndex] = true
	
	if TextManager.hasChoice() then
		local camera = TextManager.gamemanager.params.camera
		local mx, my = camera:toCameraCoords(camera.x, camera.y)
		local wx, wy = love.mouse.getPosition()
		love.mouse.setPosition(mx - TextManager.gamemanager.screenW / 2 + 64, my + TextManager.gamemanager.screenH / 2 - 44)
	end
end

function TextManager.loadDialog(sceneName, gamemanager)
    local lang = options.game.language

    local data = love.filesystem.read("config/dialogs.json")
    local parsed = json.decode(data)

    TextManager.characters = parsed[lang].meta.characters or parsed["english"].meta.characters
    local entries = nil
    if parsed[lang] and parsed[lang][sceneName] then
        entries = parsed[lang][sceneName]
    else
        entries = parsed["english"][sceneName]
    end

    TextManager.dialogs = {}
    if entries then
        for _, e in ipairs(entries) do
            if e and e.text and e.pos then
                table.insert(TextManager.dialogs, e)
            end
        end
    end

    TextManager.gamemanager = gamemanager
    TextManager.dialogIndex = 1
    TextManager.dialogActive = (#TextManager.dialogs > 0)
    TextManager.dialogVisibleLength = 0
    TextManager.dialogTimer = 0
    TextManager.dialogSpeedUp = false
    TextManager.dialogCurrentText = nil
    TextManager.dialogCurrentLength = 0
    TextManager.dialogCurrentPos = nil
    TextManager._dialogState = "idle"
    TextManager._dialogHoldTimer = 0
    TextManager._dialogPauseTimer = 0

    if TextManager.dialogActive then
        TextManager:_loadDialogEntry(TextManager.dialogIndex)
    end
end

function TextManager:_loadDialogEntry(index)
    local entry = TextManager.dialogs[index]
    if not entry then
        TextManager.dialogActive = false
        return
    end

    TextManager.dialogCurrentText = tostring(entry.text or "")
    TextManager.dialogCurrentLength = utf8.len(TextManager.dialogCurrentText)
	TextManager.dialogVisibleLength = 0
    TextManager.dialogTimer = 0
    TextManager.dialogSpeedUp = false

    TextManager.dialogCurrentPos = entry.pos

    TextManager._dialogState = "revealing"
    TextManager._dialogHoldTimer = 0
    TextManager._dialogPauseTimer = 0
end

function TextManager.isChoice()
    local current = TextManager.texts[TextManager.currentIndex]
    return current and current.choice
end

function TextManager.hasChoice()
	if not TextManager.texts then return false end
	
	for _, txt in ipairs(TextManager.texts) do
		if txt.choice then
			return true
		end
	end
	return false
end

function TextManager.hasCursor()
	if not TextManager.hasChoice() then return false end
	
	return TextManager.texts and TextManager.currentIndex and (TextManager.currentIndex > 1 or TextManager.visibleLength > 1)
end

function TextManager.update(dt)
    TextManager._choiceDrawItems = {}
	
	if settings.DEBUG == 1 and love.keyboard.isDown("v") then
		if TextManager.visibleLength < TextManager.currentTextLength then
			if not TextManager.speedUp then
				TextManager.speedUp = true
			end
		elseif not TextManager.isChoice() then
            TextManager.speedUp = false

            local prev = TextManager.texts[TextManager.currentIndex]

            local nxtIndex = nil
            if prev and prev["goto"] then
                nxtIndex = prev["goto"]
            else
                nxtIndex = TextManager.currentIndex + 1
            end

            if prev and prev.suicide and TextManager.gamemanager and not TextManager.suicideActive then
                TextManager.suicideActive = true
                TextManager._suicide_prev = prev
                TextManager._suicide_nxtIndex = nxtIndex

                TextManager.suicideTimers = {
                    { time = 0.25, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(true, 1)
                        end
                    end },
                    { time = 1, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(true, 2)
                        end
                    end },
                    { time = 1.2, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(true, 3)
                        end
                    end },
                    { time = 1.5, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(false)
                        end

                        TextManager.suicideActive = false
                        local ni = TextManager._suicide_nxtIndex
                        TextManager._suicide_nxtIndex = nil
                        TextManager._suicide_prev = nil

                        if ni and TextManager.texts[ni] and not (prev and prev["end"]) then
                            TextManager.currentIndex = ni
                            local nxt = TextManager.texts[TextManager.currentIndex]
                            TextManager.currentText = nxt.text
                            TextManager.currentTextLength = TextManager._getPlainLength(TextManager.currentText or "")
                            TextManager.visibleLength = TextManager.currentTextLength
                            TextManager.timer = 0
                            TextManager.shown[TextManager.currentIndex] = true
                        else
                            TextManager.active = false
                            if TextManager.doneCallback then TextManager.doneCallback() end
                        end
                    end }
                }

                return
            end

            if TextManager.texts[nxtIndex] and not prev["end"] then
                TextManager.currentIndex = nxtIndex
				local nxt = TextManager.texts[TextManager.currentIndex]
                TextManager.currentText = nxt.text
                TextManager.currentTextLength = TextManager._getPlainLength(TextManager.currentText or "")
                TextManager.visibleLength = 0
                TextManager.timer = 0
                TextManager.shown[TextManager.currentIndex] = true
            else
                TextManager.active = false
                if TextManager.doneCallback then TextManager.doneCallback() end
            end
        end
	end

    if TextManager.active and TextManager.currentText then
        local current = TextManager.texts[TextManager.currentIndex]

        if current and current.choice and not TextManager.suicideActive then
            local buttonFont = TextManager.gamemanager.params.fonts.pixel16
            local choices = TextManager.getAvailableChoices()

            local buttonWidth = -1
            for i, ch in ipairs(choices) do
                local plain = TextManager._stripTags(ch.text or "")
                local tw = buttonFont:getWidth(plain) + TextManager.buttonPaddingHorizontal * 2
                if buttonWidth < tw then
                    buttonWidth = tw
                end
            end

            local canvasH = canvas:getHeight()
            TextManager.pressedChoices = TextManager.pressedChoices or {}

            if TextManager.gamemanager and TextManager.gamemanager.dress then
                for i, ch in ipairs(choices) do
                    local x = TextManager.buttonMarginHorizontal
                    local y = canvasH - TextManager.buttonMarginVertical - (#choices - i + 1) * (TextManager.buttonHeight + TextManager.buttonPaddingVertical) + TextManager.buttonPaddingVertical
                    local w = buttonWidth
                    local h = TextManager.buttonHeight
					
					local key = TextManager.textTag .. "_" .. tostring(TextManager.currentIndex) .. "_" .. tostring(ch.order)
                    local isPressed = TextManager.pressedChoices[key] == true

                    local btnOpts = { font = buttonFont, id = i }
                    if isPressed then
                        btnOpts.color = theme.choiceMadeColor
                    end

                    local res = TextManager.gamemanager.dress:Button("", btnOpts, x, y, w, h)
                    local segments = TextManager._buildAllSegments(ch.text or "")
                    table.insert(TextManager._choiceDrawItems, {
                        segments = segments,
                        x = x, y = y, w = w, h = h,
                        font = buttonFont,
						alpha = isPressed and 0.6 or 1
                    })

                    if res.hit then
                        TextManager.pressedChoices[key] = not ch.alwaysSelected
                        TextManager.currentIndex = ch.id
                        TextManager.currentText = TextManager.texts[TextManager.currentIndex].text
                        TextManager.currentTextLength = TextManager._getPlainLength(TextManager.currentText or "")
                        TextManager.visibleLength = 0
                        TextManager.speedUp = false
                        TextManager.shown[TextManager.currentIndex] = true
                        return
                    end
                end
            end
        end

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

    if TextManager.dialogActive and TextManager.dialogCurrentText then
        local delay = TextManager.dialogSpeedUp and TextManager.fastTypingDelay or TextManager.typingDelay
        if TextManager._dialogState == "revealing" then
            TextManager.dialogTimer = TextManager.dialogTimer + dt * TextManager.dialogTimerSpeed
            while TextManager.dialogTimer >= delay do
                TextManager.dialogTimer = TextManager.dialogTimer - delay
                TextManager.dialogVisibleLength = TextManager.dialogVisibleLength + 1
                if TextManager.dialogVisibleLength >= TextManager.dialogCurrentLength then
                    TextManager.dialogVisibleLength = TextManager.dialogCurrentLength
                    TextManager._dialogState = "holding"
                    TextManager._dialogHoldTimer = 0
                    break
                end
            end
        elseif TextManager._dialogState == "holding" then
            TextManager._dialogHoldTimer = TextManager._dialogHoldTimer + dt
            if TextManager._dialogHoldTimer >= TextManager.dialogHoldTime then
                TextManager._dialogState = "pausing"
                TextManager._dialogPauseTimer = 0
                TextManager.dialogVisibleLength = 0
            end
        elseif TextManager._dialogState == "pausing" then
            TextManager._dialogPauseTimer = TextManager._dialogPauseTimer + dt
            if TextManager._dialogPauseTimer >= TextManager.dialogPauseTime then
                TextManager.dialogIndex = TextManager.dialogIndex + 1
                if TextManager.dialogs[TextManager.dialogIndex] then
                    TextManager:_loadDialogEntry(TextManager.dialogIndex)
                else
                    TextManager.dialogActive = false
                    TextManager.dialogCurrentText = nil
                    TextManager.dialogCurrentLength = 0
                    TextManager.dialogCurrentPos = nil
                    TextManager._dialogState = "idle"
                end
            end
        end
    end

    if TextManager.suicideActive and TextManager.suicideTimers then
        for i = #TextManager.suicideTimers, 1, -1 do
            local t = TextManager.suicideTimers[i]
            t.time = t.time - dt
            if t.time <= 0 then
                if t.action then pcall(t.action) end
                hf.removeByIndex(TextManager.suicideTimers, i)
            end
        end
        if #TextManager.suicideTimers == 0 then
            TextManager.suicideTimers = nil
        end
    end
end

function TextManager.draw(font)
    if TextManager.active and TextManager.currentText then
        local screenWidth = canvas:getWidth()
        local screenHeight = canvas:getHeight()

        local offsetY = TextManager.offsetY

        if not TextManager.font then
            TextManager.font = font
        end
        local font = TextManager.font

        local prevFont = love.graphics.getFont()
        love.graphics.setFont(font)

        local linesVisible = TextManager._buildVisibleLines(TextManager.currentText, TextManager.visibleLength)

        local linesFull = nil
        if settings.TEXT_TO_CENTER == 0 then
            linesFull = TextManager._buildVisibleLines(TextManager.currentText, TextManager.currentTextLength)
        end

        local lineHeight = font:getHeight()

        local totalLines = (linesFull and #linesFull) or #linesVisible
        local totalHeight = totalLines * (lineHeight + offsetY) - offsetY

        local current = TextManager.texts[TextManager.currentIndex]
        local startX = screenWidth / 2
        local startY = screenHeight - settings.SCENE_LINES_HEIGHT / 2
        if current and current.pos == "up" then
            startY = settings.SCENE_LINES_HEIGHT / 2
        end
        startY = startY - totalHeight / 2

        local nameMeta = (current and current.char) and TextManager.characters[current.char]
        local nameStr, nameWidth = "", 0
        if nameMeta then
            nameStr = nameMeta.name .. ": "
            nameWidth = font:getWidth(nameStr)
        end

        local function lineWidthFromSegments(segments)
            local w = 0
            for _, seg in ipairs(segments) do
                if seg.text and seg.text ~= "" then
                    w = w + font:getWidth(seg.text)
                end
            end
            return w
        end

        for i = 1, math.max(#linesVisible, 1) do
            local segmentsVisible = linesVisible[i] or {}
            local segmentsFullForLine = linesFull and linesFull[i] or nil

            local y = startY + (i - 1) * (lineHeight + offsetY)

            local cleanLineWidth
            if settings.TEXT_TO_CENTER == 0 and segmentsFullForLine then
                cleanLineWidth = lineWidthFromSegments(segmentsFullForLine)
            else
                cleanLineWidth = lineWidthFromSegments(segmentsVisible)
            end

            if i == 1 and nameMeta then
                local combinedWidth = nameWidth + cleanLineWidth

                local nameHex = nameMeta.color or "#FFFFFF"
                local r = tonumber(nameHex:sub(2,3), 16) / 255
                local g = tonumber(nameHex:sub(4,5), 16) / 255
                local b = tonumber(nameHex:sub(6,7), 16) / 255

                love.graphics.setColor(r, g, b)
                love.graphics.print(nameStr, startX - (combinedWidth) / 2, y)
                love.graphics.setColor(1, 1, 1)

                local x_base = startX - (combinedWidth) / 2 + nameWidth
                local x = x_base
                for _, seg in ipairs(segmentsVisible) do
                    if seg.text and seg.text ~= "" then
                        if seg.color and TextManager.characters[seg.color] and TextManager.characters[seg.color].color then
                            local hex2 = TextManager.characters[seg.color].color
                            if type(hex2) == "string" and #hex2 >= 7 and hex2:sub(1,1) == "#" then
                                local rr = tonumber(hex2:sub(2,3), 16) / 255
                                local gg = tonumber(hex2:sub(4,5), 16) / 255
                                local bb = tonumber(hex2:sub(6,7), 16) / 255
                                love.graphics.setColor(rr, gg, bb)
                            else
                                love.graphics.setColor(1, 1, 1)
                            end
                        else
                            love.graphics.setColor(1, 1, 1)
                        end
                        love.graphics.print(seg.text, x, y)
                        x = x + font:getWidth(seg.text)
                    end
                end
                love.graphics.setColor(1, 1, 1)
            else
                local x_start = startX - cleanLineWidth / 2
                local x = x_start
                for _, seg in ipairs(segmentsVisible) do
                    if seg.text and seg.text ~= "" then
                        if seg.color and TextManager.characters[seg.color] and TextManager.characters[seg.color].color then
                            local hex2 = TextManager.characters[seg.color].color
                            if type(hex2) == "string" and #hex2 >= 7 and hex2:sub(1,1) == "#" then
                                local rr = tonumber(hex2:sub(2,3), 16) / 255
                                local gg = tonumber(hex2:sub(4,5), 16) / 255
                                local bb = tonumber(hex2:sub(6,7), 16) / 255
                                love.graphics.setColor(rr, gg, bb)
                            else
                                love.graphics.setColor(1, 1, 1)
                            end
                        else
                            love.graphics.setColor(1, 1, 1)
                        end
                        love.graphics.print(seg.text, x, y)
                        x = x + font:getWidth(seg.text)
                    end
                end
                love.graphics.setColor(1, 1, 1)
            end
        end

        love.graphics.setFont(prevFont)
        love.graphics.setColor(1, 1, 1)
    end

    if TextManager.dialogActive and TextManager.dialogCurrentText and TextManager.dialogVisibleLength > 0 then
        if not TextManager.dialogFont then
            TextManager.dialogFont = font
        end
        local font = TextManager.dialogFont

        local cam = (TextManager.gamemanager and TextManager.gamemanager.params and TextManager.gamemanager.params.camera) and TextManager.gamemanager.params.camera or nil

        local bytePos = utf8.offset(TextManager.dialogCurrentText, TextManager.dialogVisibleLength + 1)
        local visible = bytePos and TextManager.dialogCurrentText:sub(1, bytePos - 1) or TextManager.dialogCurrentText

        local lines = {}
        for line in visible:gmatch("([^\n]*)") do
            table.insert(lines, line)
        end

        local lineHeight = font:getHeight() / settings.ZOOM
        local totalHeight = #lines * lineHeight

        local pos = TextManager.dialogCurrentPos
        local tileW = 16
        local tileH = 16
        if TextManager.gamemanager and TextManager.gamemanager.tileset then
            tileW = TextManager.gamemanager.tileset.tileWidth or tileW
            tileH = TextManager.gamemanager.tileset.tileHeight or tileH
        elseif TextManager.gamemanager and TextManager.gamemanager.spriteset then
            tileW = TextManager.gamemanager.spriteset.tileWidth or tileW
            tileH = TextManager.gamemanager.spriteset.tileHeight or tileH
        end

        local worldX, worldY = 0, 0
        if pos and pos[1] and pos[2] then
            worldX = (pos[2] - 0.5) * tileW
            worldY = (pos[1] - 0.5) * tileH
        end

        local screenX, screenY
        if cam then
            screenX, screenY = cam:toWorldCoords(worldX, worldY)
        end

        local prevFont = love.graphics.getFont()
        love.graphics.setFont(font)

        local camX, camY = cam.x, cam.y

        local startY = worldY - totalHeight / 2
        for i, line in ipairs(lines) do
            local y = startY + (i - 1) * lineHeight
            local w = font:getWidth(line)
            local h = font:getHeight()

            local screenX = (worldX - camX) * cam.scale + canvas:getWidth() / 2
            local screenY = (y - camY) * cam.scale + canvas:getHeight() / 2

            hf.drawOutlineText(
                line, screenX, screenY,
                2, 0,
                cam.scale / settings.ZOOM, cam.scale / settings.ZOOM,
                w / 2, h / 2
            )
        end

        love.graphics.setFont(prevFont)
    end
end

function TextManager.drawChoice()
    if TextManager._choiceDrawItems and #TextManager._choiceDrawItems > 0 then
		TextManager.pressedChoices = TextManager.pressedChoices or {}
		
        local prevFont = love.graphics.getFont()
		
        for _, it in ipairs(TextManager._choiceDrawItems) do
            love.graphics.setFont(it.font)
			
            local cleanW = 0
            for _, seg in ipairs(it.segments) do
                if seg.text ~= "\n" then cleanW = cleanW + it.font:getWidth(seg.text) end
            end
			
            local textX = it.x + (it.w / 2) - (cleanW / 2)
            local textY = it.y + (it.h / 2) - (it.font:getHeight() / 2)
            local x = textX
			
            for _, seg in ipairs(it.segments) do
                if seg.text == "\n" then
				
                elseif seg.text and seg.text ~= "" then
                    if seg.color and TextManager.characters[seg.color] and TextManager.characters[seg.color].color then
                        local hex2 = TextManager.characters[seg.color].color
                        if type(hex2) == "string" and #hex2 >= 7 and hex2:sub(1,1) == "#" then
                            local rr = tonumber(hex2:sub(2,3), 16) / 255
                            local gg = tonumber(hex2:sub(4,5), 16) / 255
                            local bb = tonumber(hex2:sub(6,7), 16) / 255
                            love.graphics.setColor(rr, gg, bb, it.alpha)
                        else
                            love.graphics.setColor(1, 1, 1, it.alpha)
                        end
                    else
                        love.graphics.setColor(1, 1, 1, it.alpha)
                    end
					
                    love.graphics.print(seg.text, x, textY)
					
                    x = x + it.font:getWidth(seg.text)
                end
            end
        end
		
		love.graphics.setColor(1, 1, 1)
        love.graphics.setFont(prevFont)
    end
end

function TextManager.getAvailableChoices()
    local current = TextManager.texts[TextManager.currentIndex]
    if not current or not current.choice then return {} end

    local available = {}
    for i, ch in ipairs(current.choice) do
        local show = true

        if ch.lockAfter and TextManager.shown[ch.lockAfter] then
            show = false
        end

        if ch.unlockAfter and not TextManager.shown[ch.unlockAfter] then
            show = false
        end

        if show then
			ch.order = i
            table.insert(available, ch)
        end
    end
    return available
end

function TextManager.mousereleased(x, y, button)
    if not TextManager.active then return end

    if TextManager.suicideActive then return end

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

    if button == 1 then
		if TextManager.gamemanager and TextManager.hasChoice() and y < TextManager.gamemanager.screenH - 96 then return end 
	
        if TextManager.visibleLength < TextManager.currentTextLength then
			if not TextManager.speedUp then
				TextManager.speedUp = true
			end
        elseif not TextManager.isChoice() then
            TextManager.speedUp = false

            local prev = TextManager.texts[TextManager.currentIndex]

            local nxtIndex = nil
            if prev and prev["goto"] then
                nxtIndex = prev["goto"]
            else
                nxtIndex = TextManager.currentIndex + 1
            end

            if prev and prev.suicide and TextManager.gamemanager and not TextManager.suicideActive then
                TextManager.suicideActive = true
                TextManager._suicide_prev = prev
                TextManager._suicide_nxtIndex = nxtIndex

                TextManager.suicideTimers = {
                    { time = 0.25, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(true, 1)
                        end
                    end },
                    { time = 1, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(true, 2)
                        end
                    end },
                    { time = 1.2, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(true, 3)
                        end
                    end },
                    { time = 1.5, action = function()
                        if TextManager.gamemanager and TextManager.gamemanager.setSuicideScreen then
                            TextManager.gamemanager:setSuicideScreen(false)
                        end

                        TextManager.suicideActive = false
                        local ni = TextManager._suicide_nxtIndex
                        TextManager._suicide_nxtIndex = nil
                        TextManager._suicide_prev = nil

                        if ni and TextManager.texts[ni] and not (prev and prev["end"]) then
                            TextManager.currentIndex = ni
                            local nxt = TextManager.texts[TextManager.currentIndex]
                            TextManager.currentText = nxt.text
                            TextManager.currentTextLength = TextManager._getPlainLength(TextManager.currentText or "")
                            TextManager.visibleLength = TextManager.currentTextLength
                            TextManager.timer = 0
                            TextManager.shown[TextManager.currentIndex] = true
                        else
                            TextManager.active = false
                            if TextManager.doneCallback then TextManager.doneCallback() end
                        end
                    end }
                }

                return
            end

            if TextManager.texts[nxtIndex] and not prev["end"] then
                TextManager.currentIndex = nxtIndex
                local nxt = TextManager.texts[TextManager.currentIndex]
                TextManager.currentText = nxt.text
                TextManager.currentTextLength = TextManager._getPlainLength(TextManager.currentText or "")
                TextManager.visibleLength = 0
                TextManager.timer = 0
                TextManager.shown[TextManager.currentIndex] = true
            else
                TextManager.active = false
                if TextManager.doneCallback then TextManager.doneCallback() end
            end
        end
    end
end

function TextManager.isFinished()
    return not TextManager.active and not TextManager.dialogActive
end

function TextManager.onFinish(callback)
    TextManager.doneCallback = callback
end

function TextManager.clear()
    TextManager.clearText()
    TextManager.clearDialog()
end

function TextManager.clearText()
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
    TextManager.shown = {}
    TextManager.suicideTimers = nil
    TextManager.suicideActive = false
    TextManager._suicide_nxtIndex = nil
    TextManager._suicide_prev = nil
    TextManager._choiceDrawItems = {}
    if TextManager.doneCallback then TextManager.doneCallback() end
end

function TextManager.clearDialog()
	TextManager.pressedChoices = {}
    TextManager.dialogs = nil
    TextManager.dialogIndex = 1
    TextManager.dialogActive = false
    TextManager.dialogVisibleLength = 0
    TextManager.dialogTimer = 0
    TextManager.dialogSpeedUp = false
    TextManager.dialogCurrentText = nil
    TextManager.dialogCurrentLength = 0
    TextManager.dialogCurrentPos = nil
    TextManager._dialogState = "idle"
    TextManager._dialogHoldTimer = 0
    TextManager._dialogPauseTimer = 0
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

function TextManager:getCharColor(name)
    local lang = options.game.language

    if not self.globals then
        local data = love.filesystem.read("config/dialogs.json")
        local parsed = json.decode(data)
        self.globals = parsed
    end

    return self.globals[lang].meta.characters[name].color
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