local options = require "config.options"

local HelpFunctions = {}

HelpFunctions.outlineShader = love.graphics.newShader[[
	extern vec4 outlineColor;

	vec4 effect(vec4 color, Image texture, vec2 texture_coords, vec2 screen_coords)
	{
		vec4 texColor = Texel(texture, texture_coords);
		return vec4(outlineColor.rgb, outlineColor.a * texColor.a);
	}
]]

HelpFunctions.bossShader = love.graphics.newShader[[
	extern vec4 outlineColor;

	vec4 effect(vec4 color, Image texture, vec2 texture_coords, vec2 screen_coords)
	{
		vec4 texColor = Texel(texture, texture_coords);
		return vec4(outlineColor.rgb, texColor.a);
	}
]]

HelpFunctions.desaturateShader = love.graphics.newShader[[
	extern number desatAmount;
	extern number darkenAmount;

	vec4 effect(vec4 color, Image texture, vec2 texture_coords, vec2 screen_coords)
	{
		vec4 texColor = Texel(texture, texture_coords);

		vec3 src = texColor.rgb * color.rgb;

		float lum = dot(src, vec3(0.299, 0.587, 0.114));
		vec3 gray = vec3(lum, lum, lum);

		vec3 mixed = mix(src, gray, clamp(desatAmount, 0.0, 1.0));

		float darkFactor = clamp(darkenAmount * desatAmount, 0.0, 1.0);
		vec3 outCol = mix(mixed, vec3(0.0), darkFactor);

		float outA = texColor.a * color.a;

		return vec4(outCol, outA);
	}
]]

HelpFunctions._outlineCache = HelpFunctions._outlineCache or setmetatable({}, { __mode = "k" })
HelpFunctions._quadBoundsCache = HelpFunctions._quadBoundsCache or setmetatable({}, { __mode = "k" })

function HelpFunctions.clearOutlineCache()
    for k, v in pairs(HelpFunctions._outlineCache) do
        HelpFunctions._outlineCache[k] = nil
    end
end

function HelpFunctions.deepcopy(orig)
    if type(orig) ~= "table" then return orig end
    local copy = {}
    for k, v in pairs(orig) do copy[k] = deepcopy(v) end
    return copy
end

function HelpFunctions.clearQuadBoundsCache(imageData)
    if not imageData then return end
    HelpFunctions._quadBoundsCache[imageData] = nil
end

function HelpFunctions.clearAllQuadBoundsCache()
    HelpFunctions._quadBoundsCache = setmetatable({}, { __mode = "k" })
end

function HelpFunctions.getQuadBounds(imageData, quad)
	local function makeViewportKey(qx, qy, qw, qh)
		return qx .. ":" .. qy .. ":" .. qw .. ":" .. qh
	end
	
    if not imageData or not quad then
        return { x = 0, y = 0, width = 0, height = 0 }
    end

    local qx, qy, qw, qh = quad:getViewport()

    local cacheForImage = HelpFunctions._quadBoundsCache[imageData]
    if not cacheForImage then
        cacheForImage = {}
        HelpFunctions._quadBoundsCache[imageData] = cacheForImage
    end

    local key = makeViewportKey(qx, qy, qw, qh)
    local cached = cacheForImage[key]
    if cached then
        return cached
    end

    local minX, minY = qw, qh
    local maxX, maxY = 0, 0
    local found = false

    for y = 0, qh - 1 do
        for x = 0, qw - 1 do
            local r, g, b, a = imageData:getPixel(qx + x, qy + y)
            if a > 0 then
                found = true
                if x < minX then minX = x end
                if y < minY then minY = y end
                if x > maxX then maxX = x end
                if y > maxY then maxY = y end
            end
        end
    end

    local bounds
    if not found then
        bounds = { x = 0, y = 0, width = 0, height = 0 }
    else
        bounds = {
            x = minX,
            y = minY,
            width = maxX - minX + 1,
            height = maxY - minY + 1
        }
    end

    cacheForImage[key] = bounds

    return bounds
end

HelpFunctions._outlineCache = HelpFunctions._outlineCache or {}

local function split_lines(str)
    local t = {}
    if not str then return t end
    str = tostring(str)
    local pos = 1
    while true do
        local s, e = string.find(str, "\n", pos, true)
        if not s then
            table.insert(t, string.sub(str, pos))
            break
        else
            table.insert(t, string.sub(str, pos, s - 1))
            pos = e + 1
        end
    end
    return t
end

function HelpFunctions.drawOutlineText(text, x, y, w, r, sx, sy, ox, oy, kx, ky)
    r = r or 0
    sx = sx or 1
    sy = sy or sx
    ox = ox or 0
    oy = oy or 0
    kx = kx or 0
    ky = ky or 0
    w = w or 1

    if kx ~= 0 or ky ~= 0 then
        local r0, g0, b0, a0 = love.graphics.getColor()
        love.graphics.setColor(0, 0, 0, a0 == 1 and 1 or a0 / ((2 * w + 1) * (2 * w + 1) - 1))
        for dx = -w, w do
            for dy = -w, w do
                if dx ~= 0 or dy ~= 0 then
                    love.graphics.print(text, x + dx, y + dy, r, sx, sy, ox, oy, kx, ky)
                end
            end
        end
        love.graphics.setColor(r0, g0, b0, a0)
        love.graphics.print(text, x, y, r, sx, sy, ox, oy, kx, ky)
        return
    end

    local font = love.graphics.getFont()
    local txt = tostring(text)
    local lines = split_lines(txt)
    local textW = 0
    for _, line in ipairs(lines) do
        local lw = font:getWidth(line)
        if lw > textW then textW = lw end
    end
    local textH = #lines * font:getHeight()

    local r0, g0, b0, a0 = love.graphics.getColor()
    a0 = (a0 == nil) and 1 or a0

    local key = table.concat({
        "text", "|", txt, "|font", tostring(font), "|w", tostring(w), "|a", tostring(a0)
    }, ":")

    if not HelpFunctions._outlineCache[key] then
        local canvasW = math.max(1, math.ceil(textW + 2 * w))
        local canvasH = math.max(1, math.ceil(textH + 2 * w))

        local canvas = love.graphics.newCanvas(canvasW, canvasH)
        local prevCanvas = love.graphics.getCanvas()
        local prevBlendMode, prevAlphaMode = love.graphics.getBlendMode()
        local prevColor = {love.graphics.getColor()}

        love.graphics.setCanvas(canvas)
        love.graphics.clear()
        love.graphics.setBlendMode("alpha")

        local outlineAlpha = (a0 == 1) and 1 or a0 / ((2 * w + 1) * (2 * w + 1) - 1)
        love.graphics.setColor(0, 0, 0, outlineAlpha)

        for dx = -w, w do
            for dy = -w, w do
                if dx ~= 0 or dy ~= 0 then
                    local drawY = w + (font:getHeight() * 0)
                    love.graphics.print(txt, w + dx, w + dy)
                end
            end
        end

        love.graphics.setCanvas(prevCanvas)
        love.graphics.setBlendMode(prevBlendMode, prevAlphaMode)
        love.graphics.setColor(unpack(prevColor))

        HelpFunctions._outlineCache[key] = {canvas = canvas, w = w, tw = textW, th = textH}
    end

    local cached = HelpFunctions._outlineCache[key]
    local canvas = cached.canvas
    local pad = cached.w

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, x, y, r, sx, sy, ox + pad, oy + pad)
    love.graphics.setColor(r0, g0, b0, a0)
    love.graphics.print(text, x, y, r, sx, sy, ox, oy, kx, ky)
end

function HelpFunctions.drawLayeredOutlineText(text, x, y, layers, r, sx, sy, ox, oy, kx, ky)
    r = r or 0
    sx = sx or 1
    sy = sy or sx
    ox = ox or 0
    oy = oy or 0
    kx = kx or 0
    ky = ky or 0

    if kx ~= 0 or ky ~= 0 then
        local r0, g0, b0, a0 = love.graphics.getColor()
        a0 = (a0 == nil) and 1 or a0

        local function layerAlpha(baseAlpha, layerW)
            if baseAlpha == 1 then
                return 1
            else
                local count = (2 * layerW + 1) * (2 * layerW + 1) - 1
                return baseAlpha / count
            end
        end

        local function normalizeLayer(entry)
            if type(entry) == "table" then
                if entry.w then
                    return math.max(0, math.floor(entry.w)), (entry.color or {1,1,1,a0})
                else
                    return math.max(0, math.floor(entry[1] or 1)), (entry[2] or {1,1,1,a0})
                end
            else
                return math.max(0, math.floor(tonumber(entry) or 1)), {1,1,1,a0}
            end
        end

        local function drawCore(tx, ty, rot, sxx, syy, oxx, oyy, kkx, kky)
            love.graphics.print(tostring(text), tx, ty, rot, sxx, syy, oxx, oyy, kkx, kky)
        end

        for i = 1, #layers do
            local layerW, color = normalizeLayer(layers[i])
            local cr, cg, cb, ca = (color[1] or 1), (color[2] or 1), (color[3] or 1), (color[4] ~= nil and color[4] or a0)
            local alpha = layerAlpha(ca, layerW)

            love.graphics.setColor(cr, cg, cb, alpha)
            for dx = -layerW, layerW do
                for dy = -layerW, layerW do
                    if dx ~= 0 or dy ~= 0 then
                        drawCore(x + dx, y + dy, r, sx, sy, ox, oy, kx, ky)
                    end
                end
            end
        end

        love.graphics.setColor(r0, g0, b0, a0)
        drawCore(x, y, r, sx, sy, ox, oy, kx, ky)
        return
    end

    local font = love.graphics.getFont()
    local txt = tostring(text)
    local lines = split_lines(txt)
    local textW = 0
    for _, line in ipairs(lines) do
        local lw = font:getWidth(line)
        if lw > textW then textW = lw end
    end
    local textH = #lines * font:getHeight()

    local r0, g0, b0, a0 = love.graphics.getColor()
    a0 = (a0 == nil) and 1 or a0

    local layers_ser = {}
    local maxW = 0
    for i = 1, #layers do
        local entry = layers[i]
        local layerW, color
        if type(entry) == "table" then
            if entry.w then
                layerW = math.max(0, math.floor(entry.w))
                color = entry.color or {1,1,1,a0}
            else
                layerW = math.max(0, math.floor(entry[1] or 1))
                color = entry[2] or {1,1,1,a0}
            end
        else
            layerW = math.max(0, math.floor(tonumber(entry) or 1))
            color = {1,1,1,a0}
        end
        maxW = math.max(maxW, layerW)
        layers_ser[i] = layerW .. "," .. (color[1] or 1) .. "," .. (color[2] or 1) .. "," .. (color[3] or 1) .. "," .. (color[4] ~= nil and color[4] or a0)
    end

    local key = table.concat({
        "lt", "|", txt, "|font", tostring(font), "|maxW", tostring(maxW), "|layers", table.concat(layers_ser, ";"), "|a", tostring(a0)
    }, ":")

    if not HelpFunctions._outlineCache[key] then
        local canvasW = math.max(1, math.ceil(textW + 2 * maxW))
        local canvasH = math.max(1, math.ceil(textH + 2 * maxW))

        local canvas = love.graphics.newCanvas(canvasW, canvasH)
        local prevCanvas = love.graphics.getCanvas()
        local prevBlendMode, prevAlphaMode = love.graphics.getBlendMode()
        local prevColor = {love.graphics.getColor()}

        love.graphics.setCanvas(canvas)
        love.graphics.clear()
        love.graphics.setBlendMode("alpha")

        local function layerAlpha(baseAlpha, layerW)
            if baseAlpha == 1 then
                return 1
            else
                local count = (2 * layerW + 1) * (2 * layerW + 1) - 1
                return baseAlpha / count
            end
        end

        local function normalizeLayer(entry)
            if type(entry) == "table" then
                if entry.w then
                    return math.max(0, math.floor(entry.w)), (entry.color or {1,1,1,a0})
                else
                    return math.max(0, math.floor(entry[1] or 1)), (entry[2] or {1,1,1,a0})
                end
            else
                return math.max(0, math.floor(tonumber(entry) or 1)), {1,1,1,a0}
            end
        end

        for i = 1, #layers do
            local layerW, color = normalizeLayer(layers[i])
            local cr, cg, cb, ca = (color[1] or 1), (color[2] or 1), (color[3] or 1), (color[4] ~= nil and color[4] or a0)
            local alpha = layerAlpha(ca, layerW)

            love.graphics.setColor(cr, cg, cb, alpha)
            for dx = -layerW, layerW do
                for dy = -layerW, layerW do
                    if dx ~= 0 or dy ~= 0 then
                        love.graphics.print(txt, maxW + dx, maxW + dy)
                    end
                end
            end
        end

        love.graphics.setCanvas(prevCanvas)
        love.graphics.setBlendMode(prevBlendMode, prevAlphaMode)
        love.graphics.setColor(unpack(prevColor))

        HelpFunctions._outlineCache[key] = {canvas = canvas, w = maxW}
    end

    local cached = HelpFunctions._outlineCache[key]
    local canvas = cached.canvas
    local pad = cached.w

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, x, y, r, sx, sy, ox + pad, oy + pad)
    love.graphics.setColor(r0, g0, b0, a0)
    love.graphics.print(text, x, y, r, sx, sy, ox, oy, kx, ky)
end

function HelpFunctions.drawGrid(camera, font)
    local tileSize = 16

    local screenW, screenH = canvas:getDimensions()
    local camX, camY = camera.x, camera.y

    local left = camX - screenW
    local right = camX + screenW
    local top = camY - screenH
    local bottom = camY + screenH

    local startX = math.floor(left / tileSize) * tileSize
    local endX = math.ceil(right / tileSize) * tileSize
    local startY = math.floor(top / tileSize) * tileSize
    local endY = math.ceil(bottom / tileSize) * tileSize

    local mouseX, mouseY = love.mouse.getPosition()
    local worldX, worldY
    local ok = pcall(function() worldX, worldY = camera:toWorldCoords(mouseX, mouseY) end)
    if not ok or not worldX then
        local screenWpx, screenHpx = love.graphics.getDimensions()
        local scale = math.min(screenWpx / screenW, screenHpx / screenH)
        local drawW, drawH = screenW * scale, screenH * scale
        local offsetX = (screenWpx - drawW) / 2
        local offsetY = (screenHpx - drawH) / 2
        worldX = (mouseX - offsetX) / scale + (camX - screenW / 2)
        worldY = (mouseY - offsetY) / scale + (camY - screenH / 2)
    end

    local col = math.floor(worldX / tileSize)
    local row = math.floor(worldY / tileSize)
    local cellX = col * tileSize
    local cellY = row * tileSize

    local lw = love.graphics.getLineWidth()
    love.graphics.setLineWidth(1 / (camera.scale or 1))

    camera:attach()

    love.graphics.setColor(0, 1, 0, 0.25)
    love.graphics.rectangle("fill", cellX, cellY, tileSize, tileSize)

    love.graphics.setColor(0, 1, 0, 1)
    for x = startX, endX, tileSize do
        love.graphics.line(x, top, x, bottom)
    end

    for y = startY, endY, tileSize do
        love.graphics.line(left, y, right, y)
    end

    love.graphics.setColor(0, 1, 0, 1)
    love.graphics.circle("fill", 0, 0, tileSize / 8)

    camera:detach()

    local txtRow = "row: " .. tostring(row + 1)
    local txtCol = "col: " .. tostring(col + 1)
    local padX, padY = 8, 6
    local tw1 = font and font:getWidth(txtRow) or 0
    local tw2 = font and font:getWidth(txtCol) or 0
    local th = font and font:getHeight() or 12
    local boxW = math.max(tw1, tw2) + padX * 2
    local boxH = th + padY * 2
    local gap = 6

    local px = mouseX + 12
    local py = mouseY + 12

	local prevFont = love.graphics.getFont()
	love.graphics.setFont(font)

    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", px, py, boxW, boxH, 4, 4)
    love.graphics.rectangle("fill", px, py + boxH + gap, boxW, boxH, 4, 4)

    love.graphics.setColor(1, 1, 1)
    love.graphics.print(txtRow, px + padX, py + padY)
    love.graphics.print(txtCol, px + padX, py + boxH + gap + padY)

    love.graphics.setLineWidth(lw)
	
	love.graphics.setFont(prevFont)
end

function HelpFunctions.getEdgeRectsMapper(imageData, quad, width)
    local qx, qy, qw, qh = quad:getViewport()
    width = width or 3

    local sideCandidates = {
        { name = "left", x = 0, y = 0, w = width, h = qh },
        { name = "right", x = qw - width, y = 0, w = width, h = qh },
        { name = "top", x = 0, y = 0, w = qw, h = width },
        { name = "bottom", x = 0, y = qh - width, w = qw, h = width },
    }
    local sideSolid = {}

    for _, rect in ipairs(sideCandidates) do
        local isSolid = true
        for dy = 0, rect.h - 1 do
            for dx = 0, rect.w - 1 do
                local _, _, _, a = imageData:getPixel(qx + rect.x + dx, qy + rect.y + dy)
                if a == 0 then
                    isSolid = false
                    break
                end
            end
            if not isSolid then break end
        end
        sideSolid[rect.name] = isSolid
    end

    if sideSolid.left and sideSolid.right and sideSolid.top and sideSolid.bottom then
        return function(baseX, baseY)
            return { { x = baseX, y = baseY, w = qw, h = qh } }
        end
    end

    local solidRects = {}
    for _, rect in ipairs(sideCandidates) do
        if sideSolid[rect.name] then
            table.insert(solidRects, rect)
        end
    end

    local cornerCandidates = {
        { sides = {"left", "top"},    x = 0,          y = 0          },
        { sides = {"right","top"},    x = qw - width, y = 0          },
        { sides = {"left", "bottom"}, x = 0,          y = qh - width },
        { sides = {"right","bottom"}, x = qw - width, y = qh - width },
    }

    for _, corner in ipairs(cornerCandidates) do
        if not sideSolid[corner.sides[1]] and not sideSolid[corner.sides[2]] then
            local isCornerSolid = true
            for dy = 0, width - 1 do
                for dx = 0, width - 1 do
                    local _, _, _, a = imageData:getPixel(qx + corner.x + dx, qy + corner.y + dy)
                    if a == 0 then
                        isCornerSolid = false
                        break
                    end
                end
                if not isCornerSolid then break end
            end
            if isCornerSolid then
                table.insert(solidRects, { x = corner.x, y = corner.y, w = width, h = width })
            end
        end
    end

    return function(baseX, baseY)
        local out = {}
        for _, r in ipairs(solidRects) do
            table.insert(out, {
                x = baseX + r.x,
                y = baseY + r.y,
                w = r.w,
                h = r.h,
            })
        end
        return out
    end
end

function HelpFunctions.drawOutlineImage(image, quad, x, y, opts)
	opts = opts or {}

	local name = opts.name or ""
	local w = opts.width or 1
	local outlineColor = opts.color or {0, 0, 0, 1}
	local mainColor = opts.mainColor or {1, 1, 1, 1}
	local r = opts.rotation or 0
	local sx = opts.sx or 1
	local sy = opts.sy or sx
	local ox = opts.ox or 1
	local oy = opts.oy or ox
	local camera = opts.camera
	
	local withImage
	if opts.withImage == nil then
		withImage = true
	else
		withImage = opts.withImage
	end
	
	local withStart
	if opts.withStart == nil then
		withStart = true
	else
		withStart = opts.withStart
	end

	local qx, qy, qw, qh = quad:getViewport()
	local key = table.concat({
        tostring(quad),
		"name-" .. name,
        "size-" .. qw .. "x" .. qh,
        "w-" .. w,
        "c-" .. outlineColor[1],
        "_" .. outlineColor[2],
        "_" .. outlineColor[3],
		"ws-" .. (withStart and 1 or 0),
    }, ":")
	
	if not HelpFunctions._outlineCache[key] then
		local canvasW = qw + w * 2
		local canvasH = qh + w * 2

		local canvas = love.graphics.newCanvas(canvasW, canvasH)
		local prevCanvas = love.graphics.getCanvas()
		local prevShader = love.graphics.getShader()
		local prevBlendMode, prevAlphaMode = love.graphics.getBlendMode()
	
		local canvasColor = {outlineColor[1], outlineColor[2], outlineColor[3], 1}

		love.graphics.setCanvas(canvas)
		love.graphics.setBlendMode("alpha")
		
		love.graphics.setShader(HelpFunctions.outlineShader)
		HelpFunctions.outlineShader:send("outlineColor", canvasColor)
		
		love.graphics.setColor(canvasColor)
		
		for dx = -w, w do
			for dy = -w, w do
				if dx ~= 0 or dy ~= 0 or withStart then
					love.graphics.draw(image, quad, w + dx, w + dy)
				end
			end
		end
		
		love.graphics.setCanvas(prevCanvas)
		love.graphics.setBlendMode(prevBlendMode, prevAlphaMode)
		love.graphics.setShader(prevShader)
		
        HelpFunctions._outlineCache[key] = canvas
	end
	
	local canvas = HelpFunctions._outlineCache[key]
	
	local px, py = x, y
	local dx, dy = -w * sx, -w * sy
	local c, s = math.cos(r), math.sin(r)
	local rx = dx * c - dy * s
	local ry = dx * s + dy * c
	
	if camera then camera:attach() end

	love.graphics.setColor(mainColor[1], mainColor[2], mainColor[3], outlineColor[4])
	
	love.graphics.draw(canvas, px + rx, py + ry, r, sx, sy, ox, oy)
	
	if withImage then
		love.graphics.draw(image, quad, x, y, r, sx, sy, ox, oy)
	end
	
	if camera then camera:detach() end
	
	love.graphics.setColor(1, 1, 1)
end

function HelpFunctions.hexToRgb(hex)
	if not hex then return nil end
	hex = hex:gsub("#","")
	if #hex == 3 then
		local r = tonumber(hex:sub(1,1), 16)
		local g = tonumber(hex:sub(2,2), 16)
		local b = tonumber(hex:sub(3,3), 16)
		if r and g and b then
			r = r * 17
			g = g * 17
			b = b * 17
			return { r/255, g/255, b/255 }
		end
	elseif #hex == 6 then
		local r = tonumber(hex:sub(1,2), 16)
		local g = tonumber(hex:sub(3,4), 16)
		local b = tonumber(hex:sub(5,6), 16)
		if r and g and b then
			return { r/255, g/255, b/255 }
		end
	end
	return nil
end

function HelpFunctions.removeByIndex(t, i)
	if not i then
		t[#t] = nil
    else
		t[i] = t[#t]
		t[#t] = nil
	end
end

function HelpFunctions.timeDelayEffect(drawFn, rate)
    rate = rate or 0
    if rate == 0 then
        return drawFn()
    end

    local prevShader = love.graphics.getShader()

    if HelpFunctions.desaturateShader then
        HelpFunctions.desaturateShader:send("desatAmount", rate)
		HelpFunctions.desaturateShader:send("darkenAmount", rate / 1.75)
        love.graphics.setShader(HelpFunctions.desaturateShader)
    end

    drawFn()

    love.graphics.setShader(prevShader)
end

function HelpFunctions.drawTimeGrid(camera, alpha)
    local tileSize = 16

    local screenW, screenH = canvas:getDimensions()
    local camX, camY = camera.x, camera.y

    local left = camX - screenW
    local right = camX + screenW
    local top = camY - screenH
    local bottom = camY + screenH

    local startX = math.floor(left / tileSize) * tileSize
    local endX = math.ceil(right / tileSize) * tileSize
    local startY = math.floor(top / tileSize) * tileSize
    local endY = math.ceil(bottom / tileSize) * tileSize

    local mouseX, mouseY = love.mouse.getPosition()
    local worldX, worldY = camera:toWorldCoords(mouseX, mouseY)
	
    if not worldX then
        local screenWpx, screenHpx = love.graphics.getDimensions()
        local scale = math.min(screenWpx / screenW, screenHpx / screenH)
        local drawW, drawH = screenW * scale, screenH * scale
        local offsetX = (screenWpx - drawW) / 2
        local offsetY = (screenHpx - drawH) / 2
        worldX = (mouseX - offsetX) / scale + (camX - screenW / 2)
        worldY = (mouseY - offsetY) / scale + (camY - screenH / 2)
    end

    local col = math.floor(worldX / tileSize)
    local row = math.floor(worldY / tileSize)
    local cellX = col * tileSize
    local cellY = row * tileSize

    local lw = love.graphics.getLineWidth()
    love.graphics.setLineWidth(1 / (camera.scale or 1))

    love.graphics.setColor(1, 1, 0, alpha)

	camera:attach()

    for x = startX, endX, tileSize do
        love.graphics.line(x, top, x, bottom)
    end

    for y = startY, endY, tileSize do
        love.graphics.line(left, y, right, y)
    end
	
	camera:detach()

    love.graphics.setLineWidth(lw)
    love.graphics.setColor(1, 1, 1)
end

return HelpFunctions