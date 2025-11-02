local hf = require "classes.helpers.helpfunctions"

local settings = require "config.settings"

local TileLayer = {}
TileLayer.__index = TileLayer

function TileLayer:new(world, tileSheet, mapData, colClass, stairs)
    local self = setmetatable({}, TileLayer)

    self.world = world
    self.tileSheet = tileSheet
    self.mapData = mapData

    if stairs then
        self.stairs = {}
        for _, stair in ipairs(stairs) do
            self.stairs[stair[1] * 1000 + stair[2]] = true
        end
    end

    self.colliders = {}
    self.colliderMap = {}

    self.height = #mapData
    self.width = #mapData[1]

    local tileW, tileH = tileSheet.tileWidth, tileSheet.tileHeight
    local imageData = tileSheet.imageData

    if colClass == "Wall" then
        local tilesTable = tileSheet.tiles

        local uniqueKeys = {}
        for ty = 1, self.height do
            for tx = 1, self.width do
                local cell = mapData[ty][tx]
                if cell then
                    local row, col = cell[1], cell[2]
                    if row and row ~= 0 and col and col ~= 0 then
                        local key = tostring(row) .. ":" .. tostring(col)
                        if not uniqueKeys[key] then
                            uniqueKeys[key] = { row = row, col = col }
                        end
                    end
                end
            end
        end

        local mapperCache = {}
        if imageData then
            for k, v in pairs(uniqueKeys) do
                local row, col = v.row, v.col
                local quad = tilesTable[row] and tilesTable[row][col]
                if quad then
                    local ok, mapper = pcall(hf.getEdgeRectsMapper, imageData, quad)
                    if ok and mapper then
                        local ok2, relShapes = pcall(mapper, 0, 0)
                        if ok2 and relShapes and #relShapes > 0 then
                            local out = {}
                            for _, s in ipairs(relShapes) do
                                table.insert(out, {
                                    _rx = math.floor(s.x + 0.5),
                                    _ry = math.floor(s.y + 0.5),
                                    _rw = math.floor(s.w + 0.5),
                                    _rh = math.floor(s.h + 0.5),
                                })
                            end
                            mapperCache[k] = out
                        else
                            mapperCache[k] = nil
                        end
                    else
                        mapperCache[k] = nil
                    end
                end
            end
        end

        local rects = {}
        for ty = 1, self.height do
            for tx = 1, self.width do
                local cell = mapData[ty][tx]
                if cell then
                    local row, col = cell[1], cell[2]
                    if row ~= 0 and col ~= 0 then
                        local key = tostring(row) .. ":" .. tostring(col)
                        local relShapes = mapperCache[key]
                        if relShapes then
                            local worldX = (tx - 1) * tileW
                            local worldY = (ty - 1) * tileH
                            for _, s in ipairs(relShapes) do
                                table.insert(rects, { x = worldX + s._rx, y = worldY + s._ry, w = s._rw, h = s._rh })
                            end
                        end
                    end
                end
            end
        end

        local function merge_horiz(input, skip_squares)
            local groups = {}
            local standalone = {}

            for _, r in ipairs(input) do
                if skip_squares and r.w == r.h and r.w < tileW and r.h < tileH then
                    table.insert(standalone, r)
                else
                    local found = false
                    for _, g in ipairs(groups) do
                        if g.y == r.y and g.h == r.h then
                            table.insert(g, r)
                            found = true
                            break
                        end
                    end
                    if not found then
                        table.insert(groups, { y = r.y, h = r.h, r })
                    end
                end
            end

            local out = {}
            for _, g in ipairs(groups) do
                local items = {}
                for i = 1, #g do
                    if type(g[i]) == "table" and g[i].x then
                        table.insert(items, g[i])
                    end
                end

                if #items ~= 0 then
                    table.sort(items, function(a,b) return a.x < b.x end)
                    local cur = { x = items[1].x, y = items[1].y, w = items[1].w, h = items[1].h }

                    for i = 2, #items do
                        local r = items[i]
                        local cur_end = cur.x + cur.w

                        if r.x <= cur_end then
                            local r_end = r.x + r.w
                            cur.w = math.max(cur.w, r_end - cur.x)
                        else
                            table.insert(out, cur)
                            cur = { x = r.x, y = r.y, w = r.w, h = r.h }
                        end
                    end

                    table.insert(out, cur)
                end
            end

            for _, s in ipairs(standalone) do
                table.insert(out, s)
            end

            return out
        end

        local function merge_vert(input, skip_squares)
            local groups = {}
            local standalone = {}

            for _, r in ipairs(input) do
                if skip_squares and r.w == r.h and r.w < tileW and r.h < tileH then
                    table.insert(standalone, r)
                else
                    local found = false
                    for _, g in ipairs(groups) do
                        if g.x == r.x and g.w == r.w then
                            table.insert(g, r)
                            found = true
                            break
                        end
                    end
                    if not found then
                        table.insert(groups, { x = r.x, w = r.w, r })
                    end
                end
            end

            local out = {}
            for _, g in ipairs(groups) do
                local items = {}
                for i = 1, #g do
                    if type(g[i]) == "table" and g[i].y then
                        table.insert(items, g[i])
                    end
                end

                if #items ~= 0 then
                    table.sort(items, function(a,b) return a.y < b.y end)
                    local cur = { x = items[1].x, y = items[1].y, w = items[1].w, h = items[1].h }

                    for i = 2, #items do
                        local r = items[i]
                        local cur_end = cur.y + cur.h
                        if r.y <= cur_end then
                            local r_end = r.y + r.h
                            cur.h = math.max(cur.h, r_end - cur.y)
                        else
                            table.insert(out, cur)
                            cur = { x = r.x, y = r.y, w = r.w, h = r.h }
                        end
                    end

                    table.insert(out, cur)
                end
            end

            for _, s in ipairs(standalone) do
                table.insert(out, s)
            end

            return out
        end

        local prev_count = #rects + 1
        local iter = 0
        local SAFETY_CAP = 100
        while iter < SAFETY_CAP do
            iter = iter + 1
            local skip_squares = (iter == 1)
            rects = merge_horiz(rects, skip_squares)
            rects = merge_vert(rects, skip_squares)
            if #rects >= prev_count then
                break
            end
            prev_count = #rects
        end

        local floor = math.floor
        local max = math.max
        local min = math.min
        local insert = table.insert
        local tW, tH = tileW, tileH

        for _, r in ipairs(rects) do
            local collider = self.world:newRectangleCollider(r.x, r.y, r.w, r.h)
            collider.width = r.w
            collider.height = r.h
            collider:setType("static")
            collider:setFriction(0)
            if colClass then collider:setCollisionClass(colClass) end

            local tileStartX = floor(r.x / tW) + 1
            local tileStartY = floor(r.y / tH) + 1
            local tileEndX = floor((r.x + r.w - 1) / tW) + 1
            local tileEndY = floor((r.y + r.h - 1) / tH) + 1

            tileStartX = max(1, min(self.width, tileStartX))
            tileEndX = max(1, min(self.width, tileEndX))
            tileStartY = max(1, min(self.height, tileStartY))
            tileEndY = max(1, min(self.height, tileEndY))

            for tyi = tileStartY, tileEndY do
                self.colliderMap[tyi] = self.colliderMap[tyi] or {}
                for txi = tileStartX, tileEndX do
                    self.colliderMap[tyi][txi] = self.colliderMap[tyi][txi] or {}
                    insert(self.colliderMap[tyi][txi], collider)
                end
            end

            insert(self.colliders, collider)
        end
    end

    return self
end

function TileLayer:draw(camera, offsetRow, offsetCol, camX, camY, screenW, screenH, zoom, buffer)
    buffer = buffer or 0
    offsetRow = offsetRow or 0
    offsetCol = offsetCol or 0

    local tileW, tileH = self.tileSheet.tileWidth, self.tileSheet.tileHeight
    local tilesTable = self.tileSheet.tiles
    local tilesImage = self.tileSheet.image
    local map = self.mapData
    local cmap = self.colliderMap

    zoom = zoom or 1
    local invZoom = 1 / zoom
    local worldViewW = (screenW or 0) * invZoom
    local worldViewH = (screenH or 0) * invZoom

    local offsetPxX = offsetCol * tileW
    local offsetPxY = offsetRow * tileH

    local minX = math.floor((camX - buffer - offsetPxX) / tileW) + 1
    local minY = math.floor((camY - buffer - offsetPxY) / tileH) + 1
    local maxX = math.ceil((camX + worldViewW + buffer - offsetPxX) / tileW)
    local maxY = math.ceil((camY + worldViewH + buffer - offsetPxY) / tileH)

    if minX < 1 then minX = 1 end
    if minY < 1 then minY = 1 end
    if maxX > self.width then maxX = self.width end
    if maxY > self.height then maxY = self.height end

    local visibleW = maxX - minX + 1
    local visibleH = maxY - minY + 1
    local capacity = visibleW * visibleH
    if capacity < 1 then return end

    local MAX_BATCH_CAP = 65536
    local neededCap = math.max(1, capacity)
    local createCap = math.min(neededCap, MAX_BATCH_CAP)

    if not self.viewBatch or self.viewBatch:getTexture() ~= tilesImage or (not self._batchCapacity) or createCap > self._batchCapacity then
        self.viewBatch = love.graphics.newSpriteBatch(tilesImage, createCap, "dynamic")
        self._batchCapacity = createCap
    end

    self.viewBatch:clear()

    local added = 0
    for y = minY, maxY do
        local rowData = map[y]
        local cmapRow = cmap and cmap[y]
        local worldYBase = (y - 1) * tileH
        for x = minX, maxX do
            local cellData = rowData and rowData[x]
            if cellData then
                local rowIdx, colIdx
                if self.mapHoles and self.mapHoles[y] and self.mapHoles[y][x] then
                    rowIdx, colIdx = self.gm:getHoleData(y, x)
                end

                if not rowIdx or not colIdx then
                    rowIdx, colIdx = cellData[1], cellData[2]
                end

                if rowIdx ~= 0 and colIdx ~= 0 then
                    local skip = false
                    local cell = cmapRow and cmapRow[x]
                    if cell then
                        for i = 1, #cell do
                            local c = cell[i]
                            if c then
                                if c._destroyed or (c.isDestroyed and c:isDestroyed()) then
                                    skip = true
                                    break
                                end
                            end
                        end
                    end

                    if not skip then
                        local quad = tilesTable[rowIdx] and tilesTable[rowIdx][colIdx]
                        if quad then
                            local worldXBase = (x - 1) * tileW

                            if added >= self._batchCapacity then
                                love.graphics.draw(self.viewBatch, offsetPxX, offsetPxY)
                                self.viewBatch:clear()
                                added = 0
                            end

                            self.viewBatch:add(quad, worldXBase, worldYBase)
                            added = added + 1
                        end
                    end
                end
            end
        end
    end

    if added > 0 then
        love.graphics.draw(self.viewBatch, offsetPxX, offsetPxY)
    end

    love.graphics.setColor(1, 1, 1)
end

function TileLayer:destroy()
    for _, collider in ipairs(self.colliders) do
        if not collider:isDestroyed() then
            collider:destroy()
        end
    end
end

function TileLayer:isStairsCell(row, col)
    if not self.stairs or not self.mapData[row] or not self.mapData[row][col] then return false end
    local tile = self.mapData[row][col]
    return self.stairs[tile[1] * 1000 + tile[2]]
end

function TileLayer:setTile(row, col, tile)
    if row < 1 or row > self.height or col < 1 or col > self.width then return false end
    self.mapData[row][col] = { tile[1], tile[2] }
end

function TileLayer:setHole(row, col)
    if row < 1 or row > self.height or col < 1 or col > self.width then return false end
    if not self.mapHoles then self.mapHoles = {} end
    if not self.mapHoles[row] then self.mapHoles[row] = {} end
    self.mapHoles[row][col] = true
end

return TileLayer