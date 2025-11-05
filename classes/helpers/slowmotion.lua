local scm = require "classes.managers.scoremanager"

local SlowMotion = {}
SlowMotion.__index = SlowMotion

function SlowMotion:new(gm, opts)
    local self = setmetatable({}, SlowMotion)

    opts = opts or {}

    self.gm = gm

    self.delay = 1
    self.minDelay = opts.minDelay or 0.25
    self.tweenTime = opts.tweenTime or 0.25
    self.midDelay = self.minDelay

    self.maxTime = tonumber(opts.maxTime) or 6.0
    self.timeLeft = (opts.startTime ~= nil) and tonumber(opts.startTime) or self.maxTime
    if self.timeLeft > self.maxTime then self.timeLeft = self.maxTime end
    if self.timeLeft < 0 then self.timeLeft = 0 end
	
	self.tickTime = opts.tickTime or 2.0
	self.tickTimeBig = opts.tickTimeBig or 6.0

    self.regenDelay = tonumber(opts.regenDelay) or 3.0
    self.regenRate = tonumber(opts.regenRate) or 0.75
	self.regenFastDelay = tonumber(opts.regenFastDelay) or 3.0
    self.regenRateScale = tonumber(opts.regenRateScale) or 3.0

    self.addBonus = 0.25
    self.addBonusScale = 0.05

    self._tween = nil
    self._active = false

    self._idleTimer = 0
    self._regenActiveTimer = 0

    return self
end

function SlowMotion:_cancelTween()
    if self._tween and self.gm and self.gm.slowTimer and self.gm.slowTimer.cancel then
        pcall(function() self.gm.slowTimer:cancel(self._tween) end)
    end
    self._tween = nil
end

function SlowMotion:_tweenTo(target)
    if target < self.minDelay then target = self.minDelay end
    if target > 1 then target = 1 end

    self:_cancelTween()

    if math.abs(self.delay - target) < 1e-6 then
        self.delay = target
        self._tween = nil
        self._active = (target < 1)
        return
    end

    local ok, handle = pcall(function()
        return self.gm.slowTimer:tween(self.tweenTime, self, { delay = target }, 'linear',
            function()
                self.delay = target
                self._tween = nil
                self._active = (target < 1)
            end
        )
    end)

    if ok then
        self._tween = handle
    else
        self.delay = target
        self._tween = nil
        self._active = (target < 1)
    end
end

function SlowMotion:applyChange(x)
    if x == 1 then
        if self._active then
            return true
        end

        if self.timeLeft <= 0 then
            self:_tweenTo(1)
            return false
        end

        self._active = true
		
        self._idleTimer = 0
        self._regenActiveTimer = 0

        local target = math.max(self.minDelay, self.midDelay)
        self:_tweenTo(target)
        return true

    elseif x == -1 then
        if not self._active then
            return true
        end

        self._active = false
		
        self._idleTimer = 0
        self._regenActiveTimer = 0
        self:_tweenTo(1)
        return true

    else
        return false
    end
end

function SlowMotion:update(dt)
    if self._active then
        self.timeLeft = self.timeLeft - dt
        self._idleTimer = 0
        self._regenActiveTimer = 0

        if self.timeLeft <= 0 then
            self.timeLeft = 0
            self._active = false
            self:_tweenTo(1)
        end
        return
    end

    if self.timeLeft < self.maxTime then
        self._idleTimer = (self._idleTimer or 0) + dt

        if self._idleTimer >= self.regenDelay then
            self._regenActiveTimer = (self._regenActiveTimer or 0) + dt

            local rateMultiplier = 1
            if self._regenActiveTimer >= self.regenFastDelay then
                rateMultiplier = self.regenRateScale or 1
            end

            local regenDt = dt * (self.regenRate or 0)
            self.timeLeft = math.min(self.maxTime, self.timeLeft + regenDt * rateMultiplier)

            if self.timeLeft >= self.maxTime then
                self.timeLeft = self.maxTime
                self._idleTimer = 0
                self._regenActiveTimer = 0
            end
        else
            self._regenActiveTimer = 0
        end
    else
        self._idleTimer = 0
        self._regenActiveTimer = 0
    end
end

function SlowMotion:addTime(seconds)
    seconds = tonumber(seconds) or 0.5
    self.timeLeft = math.min(self.maxTime, self.timeLeft + seconds)
end

function SlowMotion:addBonusTime(enemy)
	if scm.lastMessage and scm.lastMessage.count and not enemy.hp then
		self:addTime(self.addBonus + self.addBonusScale * scm.lastMessage.count)
	end
end

function SlowMotion:setDelayImmediate(v)
    v = tonumber(v) or 1
    if v < self.minDelay then v = self.minDelay end
    if v > 1 then v = 1 end
    self:_cancelTween()
    self.delay = v
    self._active = (v < 1)
end

function SlowMotion:setTimeLeft(t)
    self.timeLeft = math.max(0, math.min(self.maxTime, tonumber(t) or 0))
    if self.timeLeft <= 0 then
        self._active = false
        self:_tweenTo(1)
    end
	
    self._idleTimer = 0
    self._regenActiveTimer = 0
end

function SlowMotion:getDelay()
    return self.delay
end

function SlowMotion:isActive()
    return self._active
end

function SlowMotion:getTimeLeft()
    return self.timeLeft
end

function SlowMotion:getMaxTime()
    return self.maxTime
end

function SlowMotion:getIdleTime()
    return self._idleTimer or 0
end

function SlowMotion:getRegenActiveTime()
    return self._regenActiveTimer or 0
end

return SlowMotion