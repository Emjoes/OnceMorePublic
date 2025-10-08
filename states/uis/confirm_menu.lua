local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
    self:setMusicContinue(true)
    self:setIdentity("confirm_menu")
end

function ui:script()
    self:setDayTime(false)
	if self.params.dayTime then
		self:setDayTime(self.params.dayTime)
		self.params.dayTime = nil
	end
	self:setFillColor({0, 0, 0, 0})
	self:fadeCamera({0, 0, 0, 0.9}, 0)

    local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2

    local boxW, boxH = 800, 225
    local btnW, btnH = 300, 60
    local btnPadding = 50

    local boxX, boxY = cx - boxW / 2, cy - boxH / 2

    local titleY = boxY + 30
    self:createLabel({self:getGlobal(self.params.confirmCaption), {align = "center"}, 0, titleY, cx * 2}, "pixel32")

    local yesX = cx - (btnW + btnPadding/2)
    local noX  = cx + (btnPadding/2)
    local btnY = boxY + boxH - 95
	
	local yesSound, noSound = false, true
	if self.params.confirmYesFuncSound ~= nil then
		yesSound = not self.params.confirmYesFuncSound
		self.params.confirmYesFuncSound = nil
	end
	if self.params.confirmNoFuncSound ~= nil then
		noSound = not self.params.confirmNoFuncSound
		self.params.confirmNoFuncSound = nil
	end
	
	self:createButton({ self:getGlobal("confirm_yes"), yesX, btnY, btnW, btnH }, self.params.confirmYesFunc, nil, nil, yesSound)
	
	self:createButton({ self:getGlobal("confirm_no"), noX, btnY, btnW, btnH }, self.params.confirmNoFunc, nil, nil, noSound)
	
	self:addBox(cx - boxW / 2, cy - boxH / 2, boxW, boxH)
end

function ui:enter(old_state, params)
    self:defaultEnter(old_state, params)
end

function ui:update(dt)
	if self.old_state and self.old_state.identity ~= self.identity then
		self.old_state:update(dt)
	end

    self:defaultUpdate(dt)
end

function ui:draw()
	if self.old_state then
		self.old_state:draw()
	end

    self:defaultDraw()
end

function ui:mousepressed(x, y, button)
    self:defaultMousepressed(x, y, button)
end

function ui:keypressed(key, scancode)
    if key == "escape" and not self.leaving then
        return self.params.confirmNoFunc()
    end
	
    self:defaultKeypressed(key, scancode)
end

function ui:leave()
	if self.params.confirmPrevState and self.params.confirmResult == "yes" then
		self.params.confirmPrevState:leave()
	end

    self:defaultLeave()
end

return ui