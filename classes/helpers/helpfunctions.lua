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

    love.graphics.setColor(0, 0, 0, 1)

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

return HelpFunctions