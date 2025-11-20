local Crane = {}
Crane.__index = Crane

function Crane:new(row, col, opts)
    opts = opts or {}
    local self = setmetatable({}, Crane)

    self.row = row - 0.5
    self.col = col - 0.5
    self.length = opts.length or 400
    self.rotation = opts.startAngle or 0
    self.tileSize = opts.tileSize or 16
    self.gm = opts.gm

    self.opts = opts

    self.spritesheet = SpriteSheet:new("assets/gfx/imgs/entities/crane.png", 64, 64)
    self.craneQuad = self.spritesheet:getQuad(1, 1, 9, 2)
    self.ballQuad = self.spritesheet:getQuad(1, 3, 2, 2)
    self.floorQuad = self.spritesheet:getQuad(1, 5, 9, 2)
    self.brokenCraneQuad = self.spritesheet:getQuad(1, 7, 9, 2)
    self.brokenGlassQuad = self.spritesheet:getQuad(1, 9, 9, 2)

    self.ballPos = 0
    self.ballScale = 1
	self.ballAlpha = 0.35

    self.alpha = opts.alpha or 1
	
	self._release = nil

    return self
end

function Crane:getPivotWorld()
    local offR = self.opts.offsetRow or 0
    local offC = self.opts.offsetCol or 0
    local px = (self.col + offC) * self.tileSize
    local py = (self.row + offR) * self.tileSize
    return px, py
end

function Crane:getBallPos()
    local ax, ay, _, _ = self:getLinePos()
    local bx = ax + math.sin(self.rotation) * (self.length * (self.ballPos or 0))
    local by = ay + math.cos(self.rotation) * (self.length * (self.ballPos or 0))
    return bx, by
end

function Crane:getLinePos(angle)
    local offR = self.opts.offsetRow or 0
    local offC = self.opts.offsetCol or 0
	
    local px = (self.col + offC) * self.tileSize
    local py = (self.row + offR) * self.tileSize
	
	local offR = self.opts.offsetRow or 0
	local ax = px - math.sin(angle or self.rotation) * (offR * self.tileSize)
	local ay = py - math.cos(angle or self.rotation) * (offR * self.tileSize)
	local bx = ax + math.sin(angle or self.rotation) * self.length
	local by = ay + math.cos(angle or self.rotation) * self.length
	
	return ax, ay, bx, by
end

function Crane:moveLine(row, col, time, inCoords)
	local ts = self.tileSize
    local tx = inCoords and row or (col - 1) * ts
	local ty = inCoords and col or (row - 1) * ts

    local px, py = self:getPivotWorld()
    local targetAngle = -math.atan2(ty - py, tx - px) + math.pi / 2

    makeTween("craneMoveLine", self, time, {rotation = targetAngle}, "in-out-sine")
end

function Crane:moveBall(row, col, time, inCoords)
    local ts = self.tileSize
    local tx = inCoords and row or (col - 1) * ts
    local ty = inCoords and col or (row - 1) * ts
	
	local px, py = self:getPivotWorld()
    local targetAngle = -math.atan2(ty - py, tx - px) + math.pi / 2

    local ax, ay, _, _ = self:getLinePos(targetAngle)

    local dx = tx - ax
    local dy = ty - ay

    local targetT = math.sqrt(dx * dx + dy * dy) / self.length
    if targetT < 0 then targetT = 0 elseif targetT > 1 then targetT = 1 end
	
	makeTween("craneMoveBall", self, time, { ballPos = targetT }, "in-out-sine")
end

function Crane:lower(time)
	makeTween("craneDropBall", self, time, { ballScale = 0.75, ballAlpha = 1 }, "in-back")
end

function Crane:upper(time)
	makeTween("craneDropBall", self, time, { ballScale = 1, ballAlpha = 0.35 }, "out-back")
end

function Crane:release(time)
	self._release = true
	makeTween("craneDropBall", self, time, { ballScale = 0.5, ballAlpha = 0 }, "in-sine")
end

function Crane:move(row, col, time, inCoords)
	self:moveBall(row, col, time, inCoords)
	self:moveLine(row, col, time, inCoords)
end

function Crane:draw()
    local offR = self.opts.offsetRow or 0
    local offC = self.opts.offsetCol or 0

    local px = (self.col + offC) * self.tileSize
    local py = (self.row + offR) * self.tileSize

    local tex = self.spritesheet.image
    local _, _, w, h = 1, 1, 0, 0
    if self.craneQuad then
        _, _, w, h = self.craneQuad:getViewport()
    end

    local curAlpha = (self.alpha ~= nil) and self.alpha or 1

    local bx, by = self:getBallPos()
    local scale = self.ballScale
    local ballRadius = 38 * scale
    local maskBuffer = ballRadius / 2
	
	local noAlpha = self.gm.state == "scene" or self.gm.state == "level" and self.gm:getProgress() > 4 and self.gm._attackDone
	
	local ballAlpha = noAlpha and not self._release and 1 or self.ballAlpha * curAlpha
	local craneAlpha = noAlpha and 1 or 0.5 * curAlpha

    love.graphics.setColor(1, 1, 1, ballAlpha)
    if tex and self.ballQuad then
        local _bx, _by, bw, bh = self.ballQuad:getViewport()
        love.graphics.draw(tex, self.ballQuad, bx, by, 0, scale, scale, bw * 0.5, bh * 0.5)
    end
	
	love.graphics.setColor(1, 1, 1, craneAlpha)
	if tex and self.craneQuad then
		love.graphics.draw(tex, self.craneQuad, px, py, -self.rotation, 1, 1, w * 0.5, 96)
	end

    love.graphics.setColor(1, 1, 1)
end

function Crane:drawDown()
	local offR = self.opts.offsetRow or 0
    local offC = self.opts.offsetCol or 0

    local px = (self.col + offC) * self.tileSize
    local py = (self.row + offR) * self.tileSize

    local tex = self.spritesheet.image
    local _, _, w, h = 1, 1, 0, 0
    if self.floorQuad then
        _, _, w, h = self.floorQuad:getViewport()
    end

    local curAlpha = (self.alpha ~= nil) and self.alpha or 1
	
	local noAlpha = self.gm.state == "scene" or self.gm.state == "level" and self.gm:getProgress() > 4 and self.gm._attackDone

	local downAlpha = noAlpha and 1 or 0.75 * curAlpha
	
	love.graphics.setColor(1, 1, 1, downAlpha)
	if tex and self.floorQuad then
		love.graphics.draw(tex, self.floorQuad, px, py, -self.rotation, 1, 1, w * 0.5, 96)
	end

    love.graphics.setColor(1, 1, 1)
end

function Crane:getRangedPivot(range)
    local px, py = self:getPivotWorld()

    px = px + math.sin(self.rotation) * range
    py = py + math.cos(self.rotation) * range

    return px, py
end

return Crane