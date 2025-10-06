local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"

local ui = GameManager:new("ui")

local PRE_BLACK = 1.2
local FADE_IN = 0.6
local HOLD = 2
local FADE_OUT = 0.6
local POST_BLACK = 0.6

local TOTAL_SHOW = PRE_BLACK + FADE_IN + HOLD + FADE_OUT + POST_BLACK

local SCALE_START = 0.975
local SCALE_END = 1.025

function ui:load()
    self:setMusicContinue(false)
    self:setIdentity("logo")
	self:setNextState("main_menu")
end

function ui:script()
    self.logoImg = love.graphics.newImage("assets/gfx/imgs/logos/logo.png")
	self.logoImg:setFilter("linear", "linear")

    self.time = 0
    self.finished = false
    self.skipped = false

    self.preBlack = PRE_BLACK
    self.fadeIn = FADE_IN
    self.hold = HOLD
    self.fadeOut = FADE_OUT
    self.postBlack = POST_BLACK
	
    self.time = 0
    self.finished = false
    self.skipped = false
end

function ui:enter(old_state, params)
    self:defaultEnter(old_state, params)
end

function ui:update(dt)
    self:defaultUpdate(dt)

    if self.finished then return end

    self.time = self.time + dt

    if self.time >= TOTAL_SHOW then
        self.finished = true
        self:setFadeOnLeave(true, 0.2, 0.1)
        self:setMusicContinue(true)
        self:switchToNextState()
    end
end

local function compute_progress(time, pre, fin, fadeIn, hold, fadeOut, post)
    local showStart = pre
    local showEnd = pre + fadeIn + hold + fadeOut

    if time < showStart then
        return 0, SCALE_START, 0
    end

    if time >= showEnd then
        return 0, SCALE_END, 1
    end

    local localT = time - showStart
    local totalShowDur = fadeIn + hold + fadeOut

    local alpha
    if localT < fadeIn then
        alpha = localT / fadeIn
    elseif localT < fadeIn + hold then
        alpha = 1
    else
        alpha = 1 - (localT - fadeIn - hold) / fadeOut
    end

    local progress = math.min(1, math.max(0, localT / totalShowDur))
    local scale = SCALE_START + (SCALE_END - SCALE_START) * progress

    return alpha, scale, progress
end

function ui:draw()
    local w, h = canvas:getWidth(), canvas:getHeight()
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, w, h)

    if not self.logoImg then
        love.graphics.setColor(1, 1, 1, 1)
        return
    end

    local alpha, scale = compute_progress(self.time, self.preBlack, nil, self.fadeIn, self.hold, self.fadeOut, self.postBlack)
    if alpha <= 0 then
        love.graphics.setColor(1, 1, 1, 1)
        return
    end

    local imgW, imgH = self.logoImg:getWidth(), self.logoImg:getHeight()
    local cx, cy = w / 2, h / 2

    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.draw(self.logoImg,
        cx - (imgW * scale) / 2,
        cy - (imgH * scale) / 2,
        0,
        scale, scale)
    love.graphics.setColor(1, 1, 1, 1)
end

function ui:leave()
    self:defaultLeave()
end

return ui