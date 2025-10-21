local Spritesheet = require "classes.helpers.spritesheet"
local settings = require "config.settings"

local Crane = {}
Crane.__index = Crane

-- small helper
local function clamp(v, a, b) if v < a then return a elseif v > b then return b else return v end end

function Crane:new(row, col, opts)
    opts = opts or {}
    local self = setmetatable({}, Crane)

    self.row = row - 0.5
    self.col = col - 0.5
    self.length = opts.length or 496
    self.rotation = opts.startAngle or 0
    self.tileSize = opts.tileSize or 16
    self.gm = opts.gm or error("Crane:new requires opts.gm with timer")

    self.opts = opts

    self.spritesheet = Spritesheet:new("assets/gfx/imgs/entities/crane.png", 64, 64)
    self.craneQuad = self.spritesheet:getQuad(1, 1, 8, 1)
    self.ballQuad = self.spritesheet:getQuad(1, 2, 1, 1)

    -- ballPos: normalized [0..1] along crane (0 = pivot, 1 = tip)
    self.ballPos = 0
    -- ballScale: visual squash/stretch; 1 default
    self.ballScale = 1
    -- default fraction to reduce scale at impact (0.25 -> scale becomes 0.75)
    self.ballScalePercent = opts.ballScalePercent or 0.25

    -- alpha for fade in/out
    self.alpha = opts.startAlpha or 0
    self.visibleAlpha = opts.visibleAlpha or 1

    -- tween handles & timers (store to cancel)
    self._tweenHandle = nil           -- rotation tween
    self._ballPosHandle = nil         -- ballPos tween
    self._ballScaleHandle = nil       -- ballScale tween
    self._fadeHandle = nil
    self._afterHandles = {}           -- after handles (if timer returns handles)

    return self
end

-- Helpers to cancel saved handles safely
function Crane:cancelHandle(h)
    if not h then return end
    if self.gm and self.gm.timer and self.gm.timer.cancel then
        pcall(function() self.gm.timer:cancel(h) end)
    end
end

function Crane:cancelAllTweens()
    if self._tweenHandle then
        pcall(function() self.gm.timer:cancel(self._tweenHandle) end)
        self._tweenHandle = nil
    end
    if self._ballPosHandle then
        pcall(function() self.gm.timer:cancel(self._ballPosHandle) end)
        self._ballPosHandle = nil
    end
    if self._ballScaleHandle then
        pcall(function() self.gm.timer:cancel(self._ballScaleHandle) end)
        self._ballScaleHandle = nil
    end
    if self._fadeHandle then
        pcall(function() self.gm.timer:cancel(self._fadeHandle) end)
        self._fadeHandle = nil
    end

    if self._afterHandles then
        for _, h in ipairs(self._afterHandles) do
            pcall(function() self.gm.timer:cancel(h) end)
        end
        self._afterHandles = {}
    end
end

-- pivot world
function Crane:getPivotWorld()
    local offR = self.opts.offsetRow or 0
    local offC = self.opts.offsetCol or 0
    local px = (self.col + offC) * self.tileSize
    local py = (self.row + offR) * self.tileSize
    return px, py
end

-- returns ball world coords from current rotation & ballPos
function Crane:getBallWorldPos()
    local px, py = self:getPivotWorld()
    local bx = px + math.sin(self.rotation) * (self.length * (self.ballPos or 0))
    local by = py + math.cos(self.rotation) * (self.length * (self.ballPos or 0))
    return bx, by
end

-- draw (ball first so it can overlap the crane; multiply color by alpha)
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

    -- draw ball
    love.graphics.setColor(1, 1, 1, 0.6 * curAlpha)
    local bx, by = self:getBallWorldPos()
    if tex and self.ballQuad then
        local _bx, _by, bw, bh = self.ballQuad:getViewport()
        local scale = self.ballScale or 1
        love.graphics.draw(tex, self.ballQuad, bx, by, 0, scale, scale, bw * 0.5, bh * 0.5)
    else
        love.graphics.circle("fill", bx, by, (self.opts.ballRadius or 8) * (self.ballScale or 1))
    end

    -- draw crane (flipped -rotation to match visual)
    love.graphics.setColor(1, 1, 1, 0.35 * curAlpha)
    if tex and self.craneQuad then
        love.graphics.draw(tex, self.craneQuad, px, py, -self.rotation, 1, 1, w * 0.5)
    else
        love.graphics.setColor(1, 1, 1, curAlpha)
        love.graphics.circle("fill", px, py, 4)
    end

    -- debug: line
    if settings.DEBUG == -1 then
        local offR = self.opts.offsetRow or 0
        local bx_end = px + math.sin(self.rotation) * self.length
        local by_end = py + math.cos(self.rotation) * self.length
        local ax = px - math.sin(self.rotation) * (offR * self.tileSize)
        local ay = py - math.cos(self.rotation) * (offR * self.tileSize)

        local prevW = love.graphics.getLineWidth()
        love.graphics.setLineWidth(2)
        love.graphics.setColor(1,1,1,1)
        love.graphics.line(ax, ay, bx_end, by_end)
        love.graphics.setLineWidth(prevW)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

-- rotate crane to target (keeps behavior if used elsewhere)
function Crane:moveCrane(row, col, time, inCoords)
    time = time or 0

    local ts = self.tileSize

    local offR = self.opts.offsetRow or 0
    local offC = self.opts.offsetCol or 0

    local px = (self.col + offC) * self.tileSize
    local py = (self.row + offR) * self.tileSize

    local tx = inCoords and row or (col - 0.5) * ts
    local ty = inCoords and col or (row - 0.5) * ts

    local targetAngle = math.atan2(tx - px, ty - py)

    if self._tweenHandle then
        pcall(function() self.gm.timer:cancel(self._tweenHandle) end)
        self._tweenHandle = nil
    end

    if not time or time <= 0 then
        self.rotation = targetAngle
        return
    end

    self._tweenHandle = self.gm.timer:tween(time, self, { rotation = targetAngle }, "in-out-quad", function()
        self.rotation = targetAngle
    end)
end

-- Fade helpers
function Crane:fade(toAlpha, time, easing, cb)
    time = time or 0
    easing = easing or "in-out-quad"
    if self._fadeHandle then
        pcall(function() self.gm.timer:cancel(self._fadeHandle) end)
        self._fadeHandle = nil
    end
    if not (self.gm and self.gm.timer and self.gm.timer.tween) or time <= 0 then
        self.alpha = toAlpha
        if cb then pcall(cb) end
        return
    end
    local ok, handle = pcall(function()
        return self.gm.timer:tween(time, self, { alpha = toAlpha }, easing, function()
            self.alpha = toAlpha
            if cb then pcall(cb) end
        end)
    end)
    if ok and handle then self._fadeHandle = handle end
end

function Crane:fadeIn(time, cb) self:fade(self.visibleAlpha, time, "in-out-quad", cb) end
function Crane:fadeOut(time, cb) self:fade(0, time, "in-out-quad", cb) end

-- compute normalized t (0..1) along crane for given world point (tx,ty) using given angle
function Crane:computeTForWorldPoint(tx, ty, angle)
    local px, py = self:getPivotWorld()
    local useAngle = angle or self.rotation
    local ux, uy = math.sin(useAngle), math.cos(useAngle)
    local vx, vy = tx - px, ty - py
    local proj = vx * ux + vy * uy
    local t = proj / self.length
    return clamp(t, 0, 1)
end

-- MAIN: attack(opts)
-- opts:
--   fromAngle, toAngle, row,col OR x,y,
--   fadeTime, stopTime, downTime, upTime, ballLerp, ballScalePercent, easing
--   onImpact, onEnd (callbacks)
function Crane:attack(opts)
    opts = opts or {}

    -- cancel anything active
    self:cancelAllTweens()

    -- defaults
    local fromAngle = opts.fromAngle or -math.pi/2
    local toAngle = opts.toAngle or math.pi/2
    local fadeTime = (opts.fadeTime ~= nil) and opts.fadeTime or 0.14
    local stopTime = (opts.stopTime ~= nil) and opts.stopTime or 0.6
    local downTime = (opts.downTime ~= nil) and opts.downTime or 0.35
    local upTime = (opts.upTime ~= nil) and opts.upTime or 0.35
    local ballLerp = (opts.ballLerp ~= nil) and opts.ballLerp or 0.9 -- <1 => lag (slower ball), >1 => faster
    ballLerp = clamp(ballLerp, 0.05, 4.0)
    local scalePercent = (opts.ballScalePercent ~= nil) and clamp(opts.ballScalePercent, 0, 0.95) or self.ballScalePercent
    local easing = opts.easing or "in-out-quad"
    local onImpact = opts.onImpact
    local onEnd = opts.onEnd

    -- target world point (priority x,y else row,col)
    local tx, ty
    if opts.x and opts.y then
        tx, ty = opts.x, opts.y
    elseif opts.row and opts.col then
        tx = (opts.col - 0.5) * self.tileSize
        ty = (opts.row - 0.5) * self.tileSize
    else
        tx, ty = self:getPivotWorld()
    end

    -- compute angle where rope would point directly at tx,ty
    local px, py = self:getPivotWorld()
    local angle_target = math.atan2(tx - px, ty - py) -- this is our computed stopAngle

    -- compute normalized target position along rope at that angle
    local t_target = self:computeTForWorldPoint(tx, ty, angle_target)

    -- set initial rotation (instant)
    if fromAngle then
        self.rotation = fromAngle
    end

    -- ensure visible
    if fadeTime and fadeTime > 0 then
        self:fadeIn(fadeTime)
    else
        self.alpha = self.visibleAlpha
    end

    -- Place ball initially at current position (don't teleport during attack) OR optionally instantly set to 0 start
    -- We'll not move ballPos instantly to t_target now — instead we'll tween it so it looks like it lags and then reaches t_target at impact.
    -- Ensure ballPos in [0,1]
    self.ballPos = clamp(self.ballPos or 0, 0, 1)

    -- Prepare impact scale
    local impactScale = math.max(0.01, 1 - scalePercent)

    ---------------------------------------------------------
    -- DOWN PHASE: rotate from current/fromAngle -> angle_target, ballPos goes toward t_target (with lag parameter ballLerp)
    ---------------------------------------------------------
    -- cancel existing handles (already done at top)
    -- rotation tween:
    if downTime <= 0 then
        self.rotation = angle_target
    else
        local okR, rHandle = pcall(function()
            return self.gm.timer:tween(downTime, self, { rotation = angle_target }, easing, function() self.rotation = angle_target end)
        end)
        if okR and rHandle then self._tweenHandle = rHandle end
    end

    -- ballPos tween: make its duration relative to downTime and ballLerp
    -- interpretation: effectiveBallTime = downTime * (1 / ballLerp).
    -- If ballLerp < 1 -> ball time > downTime -> ball lags and reaches t_target after rotation would finish
    -- If ballLerp > 1 -> ball time < downTime -> ball leads (less lag)
    local ballDownTime = math.max(0.01, downTime * (1 / ballLerp))

    if self._ballPosHandle then pcall(function() self.gm.timer:cancel(self._ballPosHandle) end) end
    local okB, bHandle = pcall(function()
        return self.gm.timer:tween(ballDownTime, self, { ballPos = t_target }, easing, function() self.ballPos = t_target end)
    end)
    if okB and bHandle then self._ballPosHandle = bHandle end

    -- ballScale tween toward impact during downTime (so it looks squashed at impact)
    if self._ballScaleHandle then pcall(function() self.gm.timer:cancel(self._ballScaleHandle) end) end
    local scaleDownTime = math.max(0.01, downTime * 0.6) -- scale slightly quicker than full down
    local okS, sHandle = pcall(function()
        return self.gm.timer:tween(scaleDownTime, self, { ballScale = impactScale }, easing, function() self.ballScale = impactScale end)
    end)
    if okS and sHandle then self._ballScaleHandle = sHandle end

    -- schedule impact callback at the moment when rotation AND ball reach the target.
    -- We want to call onImpact when BOTH rotation has reached angle_target AND ballPos reached t_target.
    -- Because durations can differ, we'll schedule after math.max(downTime, ballDownTime).
    local whenImpact = math.max(downTime, ballDownTime)

    local function schedule_after(dt, fn)
        if not (self.gm and self.gm.timer and self.gm.timer.after) then
            fn()
            return nil
        end
        local ok, h = pcall(function() return self.gm.timer:after(dt, fn) end)
        if ok and h then
            table.insert(self._afterHandles, h)
            return h
        end
        return nil
    end

    schedule_after(whenImpact, function()
        -- ensure final values (in case tween libs didn't call final callback exactly)
        self.rotation = angle_target
        self.ballPos = t_target
        self.ballScale = impactScale

        -- call onImpact if provided
        if onImpact then pcall(onImpact) end
    end)

    ---------------------------------------------------------
    -- HOLD (stopTime), then UP PHASE: rotate to toAngle and ballPos -> 0, scale -> 1
    ---------------------------------------------------------
    schedule_after(whenImpact + stopTime, function()
        -- UP: rotation to toAngle
        if upTime and upTime > 0 then
            if self._tweenHandle then pcall(function() self.gm.timer:cancel(self._tweenHandle) end) end
            local okRU, hRU = pcall(function()
                return self.gm.timer:tween(upTime, self, { rotation = toAngle }, easing, function() self.rotation = toAngle end)
            end)
            if okRU and hRU then self._tweenHandle = hRU end
        else
            self.rotation = toAngle
        end

        -- ballPos tween back to 0 (ball returns to pivot)
        if self._ballPosHandle then pcall(function() self.gm.timer:cancel(self._ballPosHandle) end) end
        local ballUpTime = math.max(0.01, upTime * (1 / ballLerp))
        local okBU, hBU = pcall(function()
            return self.gm.timer:tween(ballUpTime, self, { ballPos = 0 }, easing, function() self.ballPos = 0 end)
        end)
        if okBU and hBU then self._ballPosHandle = hBU end

        -- restore scale to 1
        if self._ballScaleHandle then pcall(function() self.gm.timer:cancel(self._ballScaleHandle) end) end
        local okS2, hS2 = pcall(function()
            return self.gm.timer:tween(math.max(0.01, upTime * 0.8), self, { ballScale = 1 }, easing, function() self.ballScale = 1 end)
        end)
        if okS2 and hS2 then self._ballScaleHandle = hS2 end

        -- schedule onEnd after up finishes (use ballUpTime vs upTime max)
        local whenEnd = math.max(upTime, ballUpTime)
        schedule_after(whenEnd + (opts.postUpDelay or 0.02), function()
            if onEnd then pcall(onEnd) end
            -- fade out if requested
            if fadeTime and fadeTime > 0 then
                self:fadeOut(fadeTime)
            else
                self.alpha = 0
            end
        end)
    end)
end

return Crane