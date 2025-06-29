local TileSheet = {}
TileSheet.__index = TileSheet

function TileSheet:new(imagePath, tileWidth, tileHeight)
    local self = setmetatable({}, TileSheet)
	
    self.image = love.graphics.newImage(imagePath)
	self.imageData = love.image.newImageData(imagePath)
	
    self.tileWidth = tileWidth or 16
    self.tileHeight = tileHeight or 16
    self.tiles = {}
	
    self.image:setFilter("nearest", "nearest")

    local imageWidth = self.image:getWidth()
    local imageHeight = self.image:getHeight()

    local cols = math.floor(imageWidth / self.tileWidth)
    local rows = math.floor(imageHeight / self.tileHeight)

    for row = 1, rows do
        self.tiles[row] = {}
        for col = 1, cols do
            local quad = love.graphics.newQuad(
                (col - 1) * self.tileWidth,
                (row - 1) * self.tileHeight,
                self.tileWidth,
                self.tileHeight,
                self.image:getDimensions()
            )
            self.tiles[row][col] = quad
        end
    end

    return self
end

return TileSheet