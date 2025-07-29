local HelpFunctions = {}

function HelpFunctions.getQuadBounds(imageData, quad)
    local qx, qy, qw, qh = quad:getViewport()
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

    if not found then
        return { x = 0, y = 0, width = 0, height = 0 }
    end

    return {
        x = minX,
        y = minY,
        width = maxX - minX + 1,
        height = maxY - minY + 1
    }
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
end

function HelpFunctions.drawGrid(camera, tileSize)
    tileSize = tileSize or 16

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

	local lw = love.graphics.getLineWidth()
	love.graphics.setLineWidth(2 / camera.scale)
	
    love.graphics.setColor(0, 1, 0, 1)

	camera:attach()
	
    for x = startX, endX, tileSize do
        love.graphics.line(x, top, x, bottom)
    end

    for y = startY, endY, tileSize do
        love.graphics.line(left, y, right, y)
    end

    love.graphics.circle("fill", 0, 0, tileSize / 8)
	
	camera:detach()

    love.graphics.setColor(1, 1, 1, 1)
		
	love.graphics.setLineWidth(lw)
end

function HelpFunctions.getEdgeRectsMapper(imageData, quad, width)
    local qx, qy, qw, qh = quad:getViewport()
    width = width or 3

    local sideCandidates = {
        { name = "left", x = 0, y = 0, w = width, h = qh },
        { name = "right", x = qw - width, y = 0, w = width, h = qh },
        { name = "top", x = 0, y = 0, w = qw, h = width },
        { name = "bottom", x = 0, y = qh - width,w = qw, h = width },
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

    local solidRects = {}
    for _, rect in ipairs(sideCandidates) do
        if sideSolid[rect.name] then
            table.insert(solidRects, rect)
        end
    end

    local cornerCandidates = {
        { sides = {"left", "top"},    x = 0,          y = 0           },
        { sides = {"right","top"},    x = qw - width, y = 0           },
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

return HelpFunctions