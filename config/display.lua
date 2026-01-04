local Display = {}

local function getDesktopSize(displayIndex)
    displayIndex = displayIndex or 1
    if love.window.getDesktopDimensions then
        return love.window.getDesktopDimensions(displayIndex)
    else
        return love.graphics.getWidth(), love.graphics.getHeight()
    end
end

local function clamp(val, minv, maxv)
    if not val then return minv end
    if val < minv then return minv end
    if val > maxv then return maxv end
    return val
end

function Display.applyMode(mode, opts)
    opts = opts or {}
    local targetW = opts.width
    local targetH = opts.height
    local display = opts.display or 1
    local vsync = (opts.vsync == nil) and 1 or opts.vsync
    local resizable = opts.resizable or false
    local allowHighDPI = opts.highdpi or false

    local desktopW, desktopH = getDesktopSize(display)

    if mode == "windowed" then
		local w, h
		if settings.WEB_BUILD == 0 then
			local defaultW = math.min(1280, desktopW)
			local defaultH = math.min(720, desktopH)
			w = clamp(targetW or defaultW, 1, desktopW)
			h = clamp(targetH or defaultH, 1, desktopH)
		else
			w = targetW
			h = targetH
		end
		
        love.window.setMode(w, h, {
            fullscreen = false,
            resizable = resizable,
            borderless = false,
            vsync = vsync,
            highdpi = allowHighDPI,
            display = display,
        })
		love.mouse.setRelativeMode(false)
    elseif mode == "desktop" or mode == "borderless" then
        love.window.setMode(desktopW, desktopH, {
            fullscreen = true,
            fullscreentype = "desktop",
            resizable = false,
            borderless = false,
            vsync = vsync,
            highdpi = allowHighDPI,
            display = display,
        })
		love.mouse.setRelativeMode(settings.WEB_BUILD == 0)
    elseif mode == "fullscreen" or mode == "exclusive" then
        local w = clamp(targetW or desktopW, 1, desktopW)
        local h = clamp(targetH or desktopH, 1, desktopH)
        love.window.setMode(w, h, {
            fullscreen = true,
            fullscreentype = "exclusive",
            resizable = false,
            borderless = false,
            vsync = vsync,
            highdpi = allowHighDPI,
            display = display,
        })
		love.mouse.setRelativeMode(settings.WEB_BUILD == 0)
    else
        Display.applyMode("windowed", opts)
		love.mouse.setRelativeMode(settings.WEB_BUILD == 0)
    end

    return { mode = mode, width = love.graphics.getWidth(), height = love.graphics.getHeight(), fullscreen = love.window.getFullscreen() }
end

return Display