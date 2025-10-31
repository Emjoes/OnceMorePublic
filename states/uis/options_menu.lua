local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"
local options = require "config.options"

local ui = GameManager:new("ui")

function ui:load()
	self:setIdentity("options_menu")
end

function ui:script()
	if self.prevIdentity == "pause_menu" or self.prevIdentity == "main_menu" then
		self.fromIdentity = self.prevIdentity
	end

	if self.fromIdentity == "pause_menu" then
		self:setFillColor({0, 0, 0, 0})
		self:fadeCamera({0, 0, 0, 0.9}, 0)
	elseif self.fromIdentity == "main_menu" then
		self:setDayTime(false)
		self:setFillColor(nil)
	end
	
	self:setOptions("game")
	
	local buttons = {
		{ "game", function()
			self:setOptions("game")
		end },
		{ "video", function()
			self:setOptions("video")
		end },
		{ "audio", function()
			self:setOptions("audio")
		end },
		{ "controls", function()
			self:setOptions("controls")
		end },
	}
	
	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local bw, bh, bp, bmv, bmh = 350, 60, 20, 40, 40

	for i, btn in ipairs(buttons) do
		local name, callback = btn[1], btn[2]
		
		self:createButton({
			self:getGlobal(name),
			bmh + (i - 1) * (bw + bp), bmv,
			bw, bh
		}, callback, true, i == 1)
		
		if i == 1 then
			callback()
		end
	end
	
	if self.fromIdentity == "main_menu" then
		buttons = {
			{ "restore", function()
				self:setFadeOnLeave(false)
				self:setMusicContinue(true)
				self.params.confirmYesFuncSound = false
				self:switchToConfirmMenu("restore_confirm", function()
					options.reset(true)
					self:setFadeOnLeave(false)
					self:setMusicContinue(true)
					self:setNextState("options_menu")
					self:switchToNextState()
				end)
			end },
			{ "back", function()
				if self.fromIdentity == "pause_menu" then
					self:setFadeOnLeave(false)
				elseif self.fromIdentity == "main_menu" then
					self:setFadeOnLeave(true, 0.2, 0.1)
				end
				
				self:setMusicContinue(true)
				self:setNextState(self.fromIdentity)
				self:switchToNextState()
			end },
		}
		
		local bw, bh, bp, bmv, bmh = 450, 60, 20, 35, 40

		for i, btn in ipairs(buttons) do
			local name, callback = btn[1], btn[2]
			self:createButton({
				self:getGlobal(name),
				i ~= 1 and cx * 2 - bw - bmh or bmh, cy * 2 - bh - bmv,
				bw, bh
			}, callback, nil, nil, i == 1)
		end
	else
		buttons = {
			{ "back", function()
				if self.fromIdentity == "pause_menu" then
					self:setFadeOnLeave(false)
				elseif self.fromIdentity == "main_menu" then
					self:setFadeOnLeave(true, 0.2, 0.1)
				end
				
				self:setMusicContinue(true)
				self:setNextState(self.fromIdentity)
				self:switchToNextState()
			end },
		}
		
		local bw, bh, bp, bmv, bmh = 450, 60, 20, 35, 40

		for i, btn in ipairs(buttons) do
			local name, callback = btn[1], btn[2]
			self:createButton({
				self:getGlobal(name),
				cx * 2 - bw - bmh, cy * 2 - bh - bmv,
				bw, bh
			}, callback, nil, nil, i == 1)
		end
	end
end

function ui:enter(old_state, params)
    self:defaultEnter(old_state, params)
end

function ui:update(dt)
    self:defaultUpdate(dt)
end

function ui:draw()
	if self.fromIdentity == "pause_menu" and self.level_state then
		self.level_state.withoutSuit = true
		self.level_state:draw()
		self.level_state.withoutSuit = nil
	end
	self:defaultDraw()
end

function ui:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function ui:keypressed(key, scancode)
	if key == "escape" and not self.leaving and not self.isStartFading then
		return self.buttons[#self.buttons].action()
	end
	
	self:defaultKeypressed(key, scancode)
end

function ui:leave()
	self:saveOptions()
    self:defaultLeave()
end

return ui