local GameManager = require "classes.managers.gamemanager"
local wm = require "classes.managers.weaponmanager"

local hf = require "classes.helpers.helpfunctions"

local settings = require "config.settings"

local scene = GameManager:new("scene")

local DEFAULT_TITLE_SIZE  = "pixel32"
local DEFAULT_BODY_SIZE   = "pixel24"
local DEFAULT_SLOGAN_SIZE = "pixel32"
local TEXT_WRAP_RATIO     = 0.80
local TITLE_Y_RATIO       = 0.10
local BODY_Y_RATIO        = 0.38
local SLOGAN_OFFSET       = 110

function scene:load()
	self:setIdentity("scene_end")
	self:setNextState("main_menu")
	self:setMusicContinue(false)

	self.END_STYLE = {
		title = {
			font = self.params.fonts[DEFAULT_TITLE_SIZE],
			color = wm.dropColor,
		},
		body = {
			font = self.params.fonts[DEFAULT_BODY_SIZE],
			color = {1, 1, 1},
		},
		slogan = {
			font = self.params.fonts[DEFAULT_SLOGAN_SIZE],
			color = wm.dropColor,
		}
	}
end

function scene:script()
	self:setDayTime(false)
	
	self:createLayout()
end

function scene:enter(old_state, params)
	self:defaultEnter(old_state, params)
end

function scene:update(dt)
	self:defaultUpdate(dt)
end

function scene:draw()
	self:defaultDraw()
end

function scene:drawDemo()
	local cw, ch = canvas:getWidth(), canvas:getHeight()

	love.graphics.push()

	local titleText  = tostring(self:getGlobal("demo_thanks") or "")
	local bodyText   = tostring(self:getGlobal("demo_text") or "")
	local sloganText = tostring(self:getGlobal("demo_slogan") or "")

	local wrapW = math.floor(cw * TEXT_WRAP_RATIO)
	local centerX = cw * 0.5

	local titleStyle = self.END_STYLE.title
	if titleStyle and titleStyle.font then
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(titleStyle.font)
		local tr = titleStyle.color or {1,1,1,1}
		love.graphics.setColor(tr)
		local titleY = math.floor(ch * TITLE_Y_RATIO)
		
		hf.drawLayeredOutlineText(titleText, centerX - titleStyle.font:getWidth(titleText) / 2, titleY, {{4, {0, 0, 0}}})
		love.graphics.setFont(prevFont)
	end

	local bodyStyle = self.END_STYLE.body
	if bodyStyle and bodyStyle.font then
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(bodyStyle.font)
		love.graphics.setColor(bodyStyle.color or {1,1,1,1})

		local bodyY = math.floor(ch * BODY_Y_RATIO)

		local bodyLines = {}
		for line in bodyText:gmatch("([^\n]*)\n?") do
			if line ~= "" then 
				table.insert(bodyLines, line) 
			end
		end
		
		local lineCount = #bodyLines
		local padding = 20
		local bodyHeight = lineCount * (bodyStyle.font:getHeight() + padding) - padding
		
		for i, line in ipairs(bodyLines) do
			local cleanLine = line:match("^%s*(.-)%s*$")
			hf.drawOutlineText(
				cleanLine,
				(self.screenW - bodyStyle.font:getWidth(cleanLine)) / 2,
				(self.screenH - bodyHeight) / 2 + (i - 1) * (bodyStyle.font:getHeight() + padding),
				3
			)
		end

		love.graphics.setFont(prevFont)

		local sloganStyle = self.END_STYLE.slogan
		if sloganStyle and sloganStyle.font then
			local prevFont2 = love.graphics.getFont()
			love.graphics.setFont(sloganStyle.font)
			love.graphics.setColor(sloganStyle.color or {1,1,1,1})

			local sloganY = math.floor(self.screenH - SLOGAN_OFFSET)
			hf.drawLayeredOutlineText(sloganText, centerX - sloganStyle.font:getWidth(sloganText) / 2, sloganY, {{4, {0, 0, 0}}})

			love.graphics.setFont(prevFont2)
		end
	end

	love.graphics.setColor(1,1,1,1)
	love.graphics.pop()
end

function scene:keypressed(key, scancode)
	self:defaultKeypressed(key, scancode)
end

function scene:leave()
	self:defaultLeave()
end

function scene:createLayout()
	self:setMusic("scenes/scene_end")
end

return scene