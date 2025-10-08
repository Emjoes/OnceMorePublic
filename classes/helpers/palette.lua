local Palette = {}
Palette.__index = Palette

Palette.path = "assets/gfx/imgs/palettes/apollo.png"
Palette.colors = {}
Palette.width = 0
Palette.height = 0

function Palette:loadImage()
    local ok, imagedata_or_err = pcall(love.image.newImageData, self.path)
    if not ok or not imagedata_or_err then
        self.colors = { {1,1,1,1} }
        self.width = 1
        self.height = 1
        return
    end

    local imagedata = imagedata_or_err
    local w, h = imagedata:getDimensions()
    self.width = w
    self.height = h

    self.colors = {}
    for yy = 0, h - 1 do
        for xx = 0, w - 1 do
            local r,g,b,a = imagedata:getPixel(xx, yy)
            if r > 1 or g > 1 or b > 1 or a > 1 then
                r, g, b, a = r / 255, g / 255, b / 255, a / 255
            end
            table.insert(self.colors, { r, g, b, a or 1 })
        end
    end
end

function Palette:count()
    return #self.colors
end

function Palette:getColorByIndex(idx)
    if not idx or idx < 1 or idx > #self.colors then return nil end
    local c = self.colors[idx]
    return { c[1], c[2], c[3], c[4] or 1 }
end

function Palette:computeIndex(row, col, inRow)
    inRow = tonumber(inRow) or 6
    row = tonumber(row) or 1
    col = tonumber(col) or 1
    if row < 1 or col < 1 then return nil end
    local idx = (row - 1) * inRow + (col - 1) + 1
    if idx < 1 or idx > #self.colors then return nil end
    return idx
end

function Palette:getColor(row, col, inRow)
    local idx = self:computeIndex(row, col, inRow)
    if not idx then return nil end
    return self:getColorByIndex(idx)
end

function Palette:setColor(row, col, alpha, inRow)
    if type(row) == "table" then
        local c = row
        local r, g, b, a = c[1], c[2], c[3], c[4]
        if not r or not g or not b then
            return false, "Palette: invalid color table"
        end
        if type(col) == "number" then
            a = col
        end
        if (r > 1 or g > 1 or b > 1 or (a and a > 1)) then
            r, g, b, a = r / 255, g / 255, b / 255, a and (a / 255) or a
        end
        love.graphics.setColor(r, g, b, col or a or 1)
        return true
    end

    local color = self:getColor(row, col, inRow)
    if not color then
		love.graphics.setColor(1, 1, 1, alpha or 1)
	else
		love.graphics.setColor(color[1], color[2], color[3], alpha or color[4] or 1)
    end
	
    return true
end

function Palette:setColorIndex(idx)
    local color = self:getColorByIndex(idx)
    if not color then
        return false, ("Palette: invalid index %s"):format(tostring(idx))
    end
    love.graphics.setColor(color[1], color[2], color[3], color[4] or 1)
    return true
end

function Palette:use(row, col, inRow)
    local color = self:getColor(row, col, inRow)
    if color then
        love.graphics.setColor(color[1], color[2], color[3], color[4] or 1)
    end
    return color
end

function Palette:reload()
    self:loadImage()
end

Palette:loadImage()

return Palette
