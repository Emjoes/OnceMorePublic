local settings = require "config.settings"

local TileLayer = {}
TileLayer.__index = TileLayer

function TileLayer:new(world, tileSheet, mapData, hitboxDefs, colClass)
    local self = setmetatable({}, TileLayer)
	
    self.tileSheet = tileSheet
    self.mapData = mapData
    self.hitboxDefs = hitboxDefs or {}
	
    self.colliders = {}
	self.colliderMap = {}

    self.height = #mapData
    self.width = #mapData[1]

    local tileW, tileH = tileSheet.tileWidth, tileSheet.tileHeight

    for y = 1, self.height do
        for x = 1, self.width do
            local row, col = mapData[y][x][1], mapData[y][x][2]
            if row ~= 0 and col ~= 0 then
                local key = string.format("%d_%d", row, col)
                local worldX = (x - 1) * tileW
                local worldY = (y - 1) * tileH

                if self.hitboxDefs[key] then
                    local shapes = self.hitboxDefs[key](worldX, worldY)
                    for _, shape in ipairs(shapes) do
                        local collider
						
                        if shape.r then
                            collider = world:newCircleCollider(shape.x, shape.y, shape.r)
                        else
                            collider = world:newRectangleCollider(shape.x, shape.y, shape.w, shape.h)
                        end
						
                        collider:setType("static")
						collider:setFriction(0)
						
						if colClass then
							collider:setCollisionClass(colClass)
						end
        
						self.colliderMap[y] = self.colliderMap[y] or {}
						self.colliderMap[y][x] = collider
						
                        table.insert(self.colliders, collider)
                    end
                end
            end
        end
    end

    return self
end

function TileLayer:draw(offsetRow, offsetCol)
    for y = 1, self.height do
        for x = 1, self.width do
            local row, col = self.mapData[y][x][1], self.mapData[y][x][2]
            if row ~= 0 and col ~= 0 then
                local collider = self.colliderMap[y] and self.colliderMap[y][x]
                if not (collider and collider.broken) then
                    local quad = self.tileSheet.tiles[row][col]
                    love.graphics.draw(
                        self.tileSheet.image,
                        quad,
                        (x - 1 + offsetCol) * self.tileSheet.tileWidth,
                        (y - 1 + offsetRow) * self.tileSheet.tileHeight
                    )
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