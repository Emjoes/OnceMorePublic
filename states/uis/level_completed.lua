local GameManager = require "classes.managers.gamemanager"

local settings = require "config.settings"
local options = require "config.options"

local ui = GameManager:new("ui")

function ui:load()
	self:setMusicContinue(false)
	self:setIdentity("level_completed")
end

function ui:script()
	self.needReloadStates = nil
	
	self:setDayTime(self.params.lastDayTime)
	
	self:createLayout()
	
	self:attachLines(0)
	
	local buttons = {
		{ "continue", function()
			self:loadNextState()
			self:setFadeOnLeave(true, 0.2, 0.1)
			self:setMusicContinue(false)
			self:switchToNextState()
		end },
		{ "make_restart", function()
			self:setFadeOnLeave(false)
			self:setMusicContinue(true)
			self.params.dayTime = self.params.lastDayTime
			self:switchToConfirmMenu("restart_confirm", function()
				self:setFadeOnLeave(true, 0.2, 1)
				self:setMusicContinue(false)
				self:setNextState(self.level_state.identity:match("(.+)_%d+$").. "_01")
				self.needReloadStates = true
				self:switchToNextState()
			end)
		end },
		{ "main_menu", function()
			self:setFadeOnLeave(false)
			self:setMusicContinue(true)
			self.params.dayTime = self.params.lastDayTime
			self:switchToConfirmMenu("main_menu_confirm", function()
				self.level_state:cancelGlobalTimer()
				self.level_state:setLevelComplete(false)
				self.level_state:setMusicContinue(false)
				self:setMusicContinue(false)
				self:setNextState("main_menu")
				self:setFadeOnLeave(true, 0.2, 0.1)
				self:switchToNextState()
			end)
		end },
	}
	
	local cx, cy = canvas:getWidth() / 2, canvas:getHeight() / 2
	local bw, bh, bp, bmv, bmh = 460, 60, 40, 15, 40

	for i, btn in ipairs(buttons) do
		local name, callback = btn[1], btn[2]
		
		self:createButton({
			self:getGlobal(name),
			bmh + (i - 1) * (bw + bp), cy * 2 - bmv - bh,
			bw, bh
		}, callback, nil, nil, i ~= 1)
	end
	
	self:createLabel({self:getGlobal("level_completed"), {align = "center"}, 0, 0, self.screenW, 96}, nil, true)
end

function ui:enter(old_state, params)
	if not self.level_state or old_state.state == "level" and self.level_state.identity ~= old_state.identity then
		self.level_state = old_state
	end
	
	self:defaultEnter(old_state, params)
end

function ui:update(dt)
	self:defaultUpdate(dt)
end

function ui:draw()
	self:defaultDraw()
end

function ui:keypressed(key, scancode)
	self:defaultKeypressed(key, scancode)
end

function ui:leave()
	self:reset()
	
	if self.needReloadStates then
		self:reloadAllStates()
	end
end

function ui:createLayout()
	self:setMusic("uis/level_completed")
end

return ui