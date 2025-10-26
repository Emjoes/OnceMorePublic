local utf8 = require "utf8"

local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"

local console = GameManager:new("ui")

local WIN_W, WIN_H = settings.BASE_WIDTH - 95, settings.BASE_HEIGHT - 95
local PADDING = 12
local LOG_LINES = 39

local ALLOWED = {
    GOD_MODE        = { type = "number", min = 0, max = 3 },
    SHOW_HITBOX     = { type = "number", min = 0, max = 1 },
    SHOW_AREAS      = { type = "number", min = 0, max = 1 },
    SHOW_PATHFIND   = { type = "number", min = 0, max = 1 },
    SHOW_PATHMAP    = { type = "number", min = 0, max = 1 },
    SHOW_BEHAVIOR   = { type = "number", min = 0, max = 1 },
    SHOW_GRID       = { type = "number", min = 0, max = 1 },
}

local function splitWords(s)
    local t = {}
    for w in s:gmatch("%S+") do t[#t+1] = w end
    return t
end

console._log = console._log or {{text = "Console opened. Type 'help' for commands.", kind = "info"}}
console._hist = console._hist or {}
console._hist_i = (console._hist_i or 0)

local function addLog(text, kind)
    console._log[#console._log+1] = { text = text, kind = kind or "info" }
    if #console._log > 200 then table.remove(console._log, 1) end
end

function console:load()
    self:setIdentity("console")
    self.input = ""
    self.cursorBlink = 0
    self.cursorOn = true
end

function console:script()

end

function console:enter(old_state, params)
    self:defaultEnter(old_state, params)
end

local function applySet(optionName, valueStr)
    local meta = ALLOWED[optionName]
    if not meta then
        return false, ("Option '%s' is not allowed"):format(optionName)
    end

    if meta.type == "number" then
        local n = tonumber(valueStr)
        if not n then return false, ("Value for %s must be a number"):format(optionName) end
        if meta.min and n < meta.min then return false, ("Value for %s < min(%d)"):format(optionName, meta.min) end
        if meta.max and n > meta.max then return false, ("Value for %s > max(%d)"):format(optionName, meta.max) end
        settings[optionName] = n
        return true, ("Set %s = %s"):format(optionName, tostring(n))
    elseif meta.type == "string" then
        local s = valueStr
        s = s:gsub("^%s*", ""):gsub("%s*$", "")
        if (#s >= 2) and ((s:sub(1,1) == '"' and s:sub(-1) == '"') or (s:sub(1,1) == "'" and s:sub(-1) == "'")) then
            s = s:sub(2, -2)
        end
        settings[optionName] = s
        return true, ("Set %s = \"%s\""):format(optionName, s)
    else
        return false, "Unknown option type"
    end
end

local function handleCommand(line)
    local parts = splitWords(line)
    if #parts == 0 then return end
    local cmd = parts[1]:lower()

    if cmd == "set" and parts[2] and parts[2]:lower() == "weapon" then
        local name = parts[3]
        if not name or name == "" then
            addLog("Usage: set weapon <NAME>", "err")
            return
        end
        name = name:lower()

        local player = console.old_state and console.old_state.player

        if not player then
            addLog("Player not found (no player in old_state or global)", "err")
            return
        end

        if not wm.weaponPresets or not wm.weaponPresets[name] then
            addLog(("Weapon preset '%s' not found"):format(name), "err")
            return
        end

        local ok, weapon = pcall(function() return wm:createWeapon(name) end)
        if not ok or not weapon then
            addLog(("Failed to create weapon '%s'"):format(name), "err")
            return
        end

        player.weapon = weapon
        player.currentWeapon = weapon
        if weapon.owner == nil then weapon.owner = player end

        addLog(("Set weapon to %s"):format(name), "ok")
        return
    end

    if cmd == "help" then
        addLog("Commands: set <OPTION> <VALUE> | get <OPTION> | debug ON / OFF | list", "info")
        addLog("Allowed OPTIONS:", "info")
        for k,_ in pairs(ALLOWED) do 
            addLog(k, "info")
        end
        return
    end

    if cmd == "debug" then
        if not parts[2] then
            addLog("Usage: debug ON / debug OFF", "err")
            return
        end
        local mode = parts[2]:lower()
        if mode == "on" then
            settings.DEBUG = 1
            addLog("debug ON", "ok")
        elseif mode == "off" then
            settings.DEBUG = 0
            for k,_ in pairs(ALLOWED) do 
                settings[k] = 0
            end
            addLog("debug OFF", "ok")
        else
            addLog("Unknown debug argument: use ON/OFF", "err")
        end
        return
    end

    if cmd == "set" then
        if settings.DEBUG ~= 1 then
            addLog("Cannot set options. Use 'debug ON' to enable.", "err")
            return
        end
        if not parts[2] then addLog("Usage: set <OPTION> <VALUE>", "err"); return end
        local opt = parts[2]:upper()
        local valueStr = ""
        if #parts >= 3 then
            local idx = line:find("%s")
            if idx then
                valueStr = line:sub(idx+1)
                local trimmed = valueStr:match("^%s*(.-)%s*$")
                local afterOpt = trimmed:sub(#parts[2] + 2)
                if afterOpt and #afterOpt > 0 then
                    valueStr = afterOpt
                else
                    valueStr = parts[3] or ""
                end
            else
                valueStr = parts[3] or ""
            end
        end

        local _, _, rest = line:find("^%s*set%s+%S+%s*(.*)$")
        if rest then valueStr = rest end

        local ok, msg = applySet(opt, valueStr)
        if ok then addLog(msg, "ok") else addLog(msg, "err") end
        return
    end

    if cmd == "get" then
        if not parts[2] then addLog("Usage: get <OPTION>", "err"); return end
        local opt = parts[2]:upper()
        if settings[opt] == nil or ALLOWED[opt] == nil then addLog(("Option %s not found"):format(opt), "err")
        else addLog(("%s = %s"):format(opt, tostring(settings[opt])), "info") end
        return
    end

    if cmd == "list" then
        for k,v in pairs(ALLOWED) do
            addLog(("%s = %s"):format(k, tostring(settings[k])), "info")
        end
        return
    end

    addLog("Unknown command: " .. cmd .. " (type 'help')", "err")
end

function console:textinput(t)
	if (settings.WEB_BUILD == 0 or t ~= " ") and #self.input < 48 then
		self.input = self.input .. t
	end
end

function console:keypressed(key, scancode)
    if scancode == "`" or key == "escape" then
        return Gamestate.pop()
    end
	
	if settings.WEB_BUILD == 1 and key == "space" then
        if #self.input < 48 then
            self.input = self.input .. " "
        end
        return
    end

    if key == "return" or key == "kpenter" then
        local line = (self.input or ""):gsub("^%s*(.-)%s*$", "%1")
        if #line > 0 then
            table.insert(self._hist, line)
            self._hist_i = #self._hist + 1
            addLog("> " .. line, "command")
            handleCommand(line)
        end
        self.input = ""
        return
    end

    if key == "backspace" then
		if #self.input > 0 then
			local byteoffset = utf8.offset(self.input, -1)
			if byteoffset then
				self.input = string.sub(self.input, 1, byteoffset - 1)
			else
				self.input = ""
			end
		end
		return
	end

    if key == "up" then
        if #self._hist > 0 and self._hist_i > 1 then
            self._hist_i = self._hist_i - 1
            self.input = self._hist[self._hist_i] or ""
        elseif #self._hist > 0 and self._hist_i == #self._hist + 1 then
            self._hist_i = #self._hist
            self.input = self._hist[self._hist_i] or ""
        end
        return
    end

    if key == "down" then
        if self._hist_i <= #self._hist then
            self._hist_i = math.min(#self._hist + 1, self._hist_i + 1)
            self.input = self._hist[self._hist_i] or ""
        end
        return
    end
end

function console:update(dt)
    self:defaultUpdate(dt)
    self.cursorBlink = self.cursorBlink + dt
    if self.cursorBlink > 0.5 then
        self.cursorBlink = self.cursorBlink - 0.5
        self.cursorOn = not self.cursorOn
    end
end

function console:draw()
	if self.old_state then
		self.old_state.withoutSuit = true
		self.old_state:draw()
		self.old_state.withoutSuit = nil
	end

    love.graphics.setColor(0, 0, 0, 0.9)
    love.graphics.rectangle("fill", 0, 0, canvas:getWidth(), canvas:getHeight())
	
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(self.params.fonts.pixel12)
	
    local ww, wh = WIN_W, WIN_H
    local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
    local x, y = cx - ww / 2, cy - wh / 2

    love.graphics.setColor(0.06, 0.06, 0.06, 1)
    love.graphics.rectangle("fill", x, y, ww, wh, 6, 6)

    love.graphics.setColor(1, 1, 1, 0.06)
    love.graphics.rectangle("line", x, y, ww, wh, 6, 6)

    local logsX = x + PADDING
    local logsY = y + PADDING
    local logsW = ww - PADDING * 2
    local logsH = wh - PADDING * 3 - 24

    local start = math.max(1, #self._log - LOG_LINES + 1)
    local yy = logsY
    for i = start, #self._log do
        local entry = self._log[i]
		
        local col = {1, 1, 1}
        if entry.kind == "ok" then col = {0.25, 0.95, 0.25}
        elseif entry.kind == "err" then col = {1, 0.25, 0.25}
		elseif entry.kind == "command" then col = {1, 1, 1, 0.6}
        end
		
        love.graphics.setColor(col)
        love.graphics.printf(entry.text, logsX, yy, logsW)
        yy = yy + 18
    end

    local inputY = y + wh - PADDING - 24
    love.graphics.setColor(0.1, 0.1, 0.1, 1)
    love.graphics.rectangle("fill", x + PADDING, inputY - 18, ww - PADDING * 2, 26, 4, 4)

    love.graphics.setColor(1, 1, 1, 0.9)
    local showCursor = self.cursorOn and ((#self.input % 2) == 0 or true)
    local displayInput = (self.input ~= "" and self.input) or ""
    if showCursor then displayInput = displayInput .. "|" end

    love.graphics.print("> " .. displayInput, x + PADDING + 8, inputY - 10)

    love.graphics.setColor(1, 1, 1, 0.6)
    love.graphics.print("set / get / list / debug / help", x + PADDING, y + wh - 6 - 14)
    love.graphics.setColor(1, 1, 1)
	
	love.graphics.setFont(prevFont)
end

function console:leave()
    self:reset()
end

return console