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
		for y = 1, self.height do
			for x = 1, self.width do
				local row, col = mapData[y][x][1], mapData[y][x][2]
				if row ~= 0 and col ~= 0 then
					local quad = tileSheet.tiles[row][col]
					
					local mapper = hf.getEdgeRectsMapper(imageData, quad)
					
					local worldX = (x - 1) * tileW
					local worldY = (y - 1) * tileH
					
					local shapes = mapper(worldX, worldY)

					for _, shape in ipairs(shapes) do
						local collider = self.world:newRectangleCollider(
							shape.x, shape.y,
							shape.w, shape.h
						)
						
						collider:setType("static")
						collider:setFriction(0)
						if colClass then
							collider:setCollisionClass(colClass)
						end

						self.colliderMap[y] = self.colliderMap[y] or {}
						self.colliderMap[y][x] = self.colliderMap[y][x] or {}
						table.insert(self.colliderMap[y][x], collider)

						table.insert(self.colliders, collider)
					end
				end
			end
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
