local hf = require "classes.helpers.helpfunctions"

local settings = require "config.settings"

local TileLayer = {}
TileLayer.__index = TileLayer

function TileLayer:new(world, tileSheet, mapData, colClass)
    local self = setmetatable({}, TileLayer)

    self.world = world
    self.tileSheet = tileSheet
    self.mapData = mapData

    self.colliders = {}
    self.colliderMap = {}

    self.height = #mapData
    self.width = #mapData[1]

    local tileW, tileH = tileSheet.tileWidth, tileSheet.tileHeight
    local imageData = tileSheet.imageData
	
	if colClass == "Wall" then
		local rects = {}
		for ty = 1, self.height do
			for tx = 1, self.width do
				local row, col = mapData[ty][tx][1], mapData[ty][tx][2]
				if row ~= 0 and col ~= 0 then
					local quad = tileSheet.tiles[row][col]
					local mapper = hf.getEdgeRectsMapper(imageData, quad)
					local worldX = (tx - 1) * tileW
					local worldY = (ty - 1) * tileH
					local shapes = mapper(worldX, worldY)
					if shapes then
						for _, s in ipairs(shapes) do
							table.insert(rects, { x = math.floor(s.x + 0.5), y = math.floor(s.y + 0.5),
												 w = math.floor(s.w + 0.5), h = math.floor(s.h + 0.5) })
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
				
				if #items == 0 then goto continue_group_h end
				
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
				::continue_group_h::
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
				
				if #items == 0 then goto continue_group_v end
				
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
				::continue_group_v::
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

		for _, r in ipairs(rects) do
			local collider = self.world:newRectangleCollider(r.x, r.y, r.w, r.h)
			collider:setType("static")
			collider:setFriction(0)
			if colClass then collider:setCollisionClass(colClass) end

			local tileStartX = math.floor(r.x / tileW) + 1
			local tileStartY = math.floor(r.y / tileH) + 1
			local tileEndX = math.floor((r.x + r.w - 1) / tileW) + 1
			local tileEndY = math.floor((r.y + r.h - 1) / tileH) + 1

			tileStartX = math.max(1, math.min(self.width, tileStartX))
			tileEndX = math.max(1, math.min(self.width, tileEndX))
			tileStartY = math.max(1, math.min(self.height, tileStartY))
			tileEndY = math.max(1, math.min(self.height, tileEndY))

			for tyi = tileStartY, tileEndY do
				self.colliderMap[tyi] = self.colliderMap[tyi] or {}
				for txi = tileStartX, tileEndX do
					self.colliderMap[tyi][txi] = self.colliderMap[tyi][txi] or {}
					table.insert(self.colliderMap[tyi][txi], collider)
				end
			end

			table.insert(self.colliders, collider)
		end
	end

    return self
end

function TileLayer:draw(camera, offsetRow, offsetCol, camX, camY, screenW, screenH, zoom, buffer)
    local tileW, tileH = self.tileSheet.tileWidth, self.tileSheet.tileHeight
    offsetRow = offsetRow or 0
    offsetCol = offsetCol or 0

    local tilesTable = self.tileSheet.tiles
    local tilesImage = self.tileSheet.image
    local map = self.mapData
    local cmap = self.colliderMap

    local invZoom = 1 / (zoom or 1)
    local worldViewW = (screenW or (canvas and canvas:getDimensions() or love.graphics.getWidth())) * invZoom
    local worldViewH = (screenH or (canvas and canvas:getDimensions() or love.graphics.getHeight())) * invZoom

    local minX = math.floor((camX - buffer) / tileW) + 1 - offsetCol
    local minY = math.floor((camY - buffer) / tileH) + 1 - offsetRow
    local maxX = math.ceil((camX + worldViewW + buffer) / tileW) - offsetCol
    local maxY = math.ceil((camY + worldViewH + buffer) / tileH) - offsetRow

    if minX < 1 then minX = 1 end
    if minY < 1 then minY = 1 end
    if maxX > self.width then maxX = self.width end
    if maxY > self.height then maxY = self.height end

    local visibleW = maxX - minX + 1
    local visibleH = maxY - minY + 1
    local capacity = visibleW * visibleH
    if capacity < 1 then return end

    if not self.viewBatch then
        local maxCap = math.max(1, math.min(self.width * self.height, 65536)) 
        self.viewBatch = love.graphics.newSpriteBatch(tilesImage, maxCap, "dynamic")
    else
        if self.viewBatch:getTexture() ~= tilesImage then
            self.viewBatch = love.graphics.newSpriteBatch(tilesImage, math.max(1, self.width * self.height), "dynamic")
        end
    end

    self.viewBatch:clear()

    for y = minY, maxY do
        local rowData = map[y]
        local cmapRow = cmap and cmap[y]
        local worldY = (y - 1 + offsetRow) * tileH
        for x = minX, maxX do
            local cellData = rowData and rowData[x]
            if cellData then
                local rowIdx = cellData[1]
                local colIdx = cellData[2]
                if rowIdx ~= 0 and colIdx ~= 0 then
                    local skip = false
                    local cell = cmapRow and cmapRow[x]
                    if cell then
                        for i = 1, #cell do
                            local c = cell[i]
                            if c then
                                if c._destroyed then
                                    skip = true
                                    break
                                end
                                if c.isDestroyed and c:isDestroyed() then
                                    skip = true
                                    break
                                end
                            end
                        end
                    end

                    if not skip then
                        local quad = tilesTable[rowIdx] and tilesTable[rowIdx][colIdx]
                        if quad then
                            local worldX = (x - 1 + offsetCol) * tileW
                            self.viewBatch:add(quad, worldX, worldY)
                        end
                    end
                end
            end
        end
    end

    love.graphics.draw(self.viewBatch)
end

function TileLayer:destroy()
    for _, collider in ipairs(self.colliders) do
        if not collider:isDestroyed() then
            collider:destroy()
        end
    end
end

return TileLayer
