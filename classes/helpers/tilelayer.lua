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

function TileLayer:draw(camera, offsetRow, offsetCol)
    local zoom = settings.ZOOM
	
    local screenW, screenH = canvas:getDimensions()
    local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2

    local tileW, tileH = self.tileSheet.tileWidth, self.tileSheet.tileHeight

    local scaledTileW = tileW * zoom
    local scaledTileH = tileH * zoom

    local offRow = offsetRow or 0
    local offCol = offsetCol or 0
	local buffer = 16

    for y = 1, self.height do
        for x = 1, self.width do
            local worldX = (x - 1 + offCol) * tileW
            local worldY = (y - 1 + offRow) * tileH

            if worldX > camX - buffer and worldX < camX + screenW / zoom + buffer and
               worldY > camY - buffer and worldY < camY + screenH / zoom + buffer then

                local row, col = self.mapData[y][x][1], self.mapData[y][x][2]
                if row ~= 0 and col ~= 0 then
                    local cell = self.colliderMap[y] and self.colliderMap[y][x]
                    local skip = false
                    if cell then
                        for _, c in ipairs(cell) do
                            if c:isDestroyed() then skip = true; break end
                        end
                    end
                    if not skip then
                        local quad = self.tileSheet.tiles[row][col]
                        love.graphics.draw(
                            self.tileSheet.image,
                            quad,
                            worldX,
                            worldY
                        )
                    end
                end
            end
        end
    end
end

function TileLayer:destroy()
    for _, collider in ipairs(self.colliders) do
        if not collider:isDestroyed() then
            collider:destroy()
        end
    end
end

return TileLayer
