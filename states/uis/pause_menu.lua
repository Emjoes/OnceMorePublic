local Gamestate = require "libraries.hump.gamestate"

local GameManager = require "classes.managers.gamemanager"
local sm = require "classes.managers.savemanager"

local settings = require "config.settings"

local ui = GameManager:new("ui")

function ui:load()
	self:setMusicContinue(true)
	self:setIdentity("pause_menu")
end

function ui:script()
	self.needReloadStates = nil
	
	self:setFillColor({0, 0, 0, 0})
	self:fadeCamera({0, 0, 0, 0.9}, 0)
	
	self:createLayout()

	local buttons = {
		{ "continue", function()
			Gamestate.pop()
		end },
		{ "make_restart", function()
			self:setFadeOnLeave(false)
			self:setMusicContinue(true)
			self:switchToConfirmMenu("restart_confirm", function()
				self:setFadeOnLeave(true, 0.2, 1)
				self:setMusicContinue(false)
				self:setNextState(self.level_state.identity:match("(.+)_%d+$").. "_01")
				self.needReloadStates = true
				self:switchToNextState()
			end)
		end },
		{ "options", function()
			self:setFadeOnLeave(false)
			self:setMusicContinue(true)
			self:setNextState("options_menu")
			self.nextState.level_state = self.level_state
			self:switchToNextState()
		end },
		{ "main_menu", function()
			self:setFadeOnLeave(false)
			self:setMusicContinue(true)
			self:switchToConfirmMenu("main_menu_confirm", function()
				self.level_state:cancelGlobalTimer()
				self.level_state.wasLevelComplete = self.level_state.completeScene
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
	local lmt = 150
	local bw, bh, bp, bmt = 480, 60, 20, 50
	local totalH = #buttons * (bh + bp) - bp

	for i, btn in ipairs(buttons) do
		local name, callback = btn[1], btn[2]
		self:createButton({
			self:getGlobal(name),
			cx - bw / 2, cy - totalH / 2 + (i - 1) * (bh + bp) + bmt,
			bw, bh
		}, callback, nil, nil, true)
	end
	
	self:createLabel({self:getGlobal("paused"), {align = "center"}, 0, lmt, cx * 2}, "pixel72", true)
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
	self.level_state.withoutSuit = true
	self.level_state:draw()
	self.level_state.withoutSuit = nil
	self:defaultDraw()
end

function ui:mousepressed(x, y, button)
	self:defaultMousepressed(x, y, button)
end

function ui:keypressed(key, scancode)
	if key == "escape" and not self.leaving then
		return Gamestate.pop()
	end
	
	self:defaultKeypressed(key, scancode)
end

function ui:leave()
	if self.level_state and self.nextState 
			and (self.nextState.identity == "main_menu" or self.needReloadStates) then

		self.level_state:leave()
	end
	
	self:reset()
	
	if self.needReloadStates then
		self:reloadAllStates()
	end
end

function ui:createLayout()
	self.musicPath = self.level_state.musicPath
end

return ui