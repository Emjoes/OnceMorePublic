local hf = require "classes.helpers.helpfunctions"

local pm = require "classes.managers.perkmanager"
local scm = require "classes.managers.scoremanager"
local wm = require "classes.managers.weaponmanager"

local settings = require "config.settings"

local Hud = {}
Hud.__index = Hud

function Hud:new(gm)
    local self = setmetatable({}, Hud)
	
	self.gm = gm
	
	self.scale = 3
	self.marginX = 32
	self.marginY = 24
	
    return self
end

function Hud:drawLowerText()
	local text = self.gm:getLowerText() or self.gm:getHintText()

	if text then
		local font = love.graphics.getFont()
		local textW = font:getWidth(text)
		local textH = font:getHeight()
		
		love.graphics.setColor(1, 1, 1)

		hf.drawLayeredOutlineText(text, (self.gm.screenW - textW) / 2, self.gm.screenH - textH - self.marginY, {
			{6, wm.dropColor},
			{3, {0, 0, 0}},
		})
	end
end

function Hud:drawWeapon()
    if self.gm.player.weapon then
		local weapon = self.gm.player.weapon
	
		local row = (wm.weaponIcons[weapon.name] or wm.weaponIcons.pistol)[1]
		local col = (wm.weaponIcons[weapon.name] or wm.weaponIcons.pistol)[2]
		
		if wm.weaponSheet.tiles[row] == nil or wm.weaponSheet.tiles[row][col] == nil then
			row = 1
			col = 1
		end

		local text = string.format("%d/%d", weapon.ammo, weapon.maxAmmo)
		local font = love.graphics.getFont()
		local textW = font:getWidth(text)
		local textH = font:getHeight()
		
		local bounds = hf.getQuadBounds(wm.weaponSheet.imageData, wm.weaponSheet.tiles[row][col])
		local qx, qy, qw, qh = wm.weaponSheet.tiles[row][col]:getViewport()
		
		hf.drawOutlineImage(
			wm.weaponSheet.image, 
			wm.weaponSheet.tiles[row][col], 
			math.ceil(self.marginX - bounds.x * self.scale + qw / 2 * self.scale),
			math.ceil(self.gm.screenH - self.marginY * 2 - textH - (qh + bounds.height) * self.scale / 2 + qh / 2 * self.scale),
			{
				width = weapon.ammo ~= 0 and 1 or 0,
				color = wm.dropColor,
				mainColor = weapon.ammo ~= 0 and { 1, 1, 1 } or { 0.5, 0.5, 0.5 },
				rotation = math.rad((wm.weaponIcons[weapon.name] or wm.weaponIcons.pistol)[3] or 0),
				sx = self.scale,
				sy = self.scale,
				ox = qw / 2,
				oy = qh / 2,
				withStart = false,
			}
		)
		
		if weapon.maxAmmo ~= -1 then
			if weapon.ammo ~= 0 then
				hf.drawLayeredOutlineText(text, self.marginX, self.gm.screenH - self.marginY - textH, {
					{6, wm.dropColor},
					{3, {0, 0, 0}},
				})
			else
				love.graphics.setColor({ 0.5, 0.5, 0.5 })
				hf.drawLayeredOutlineText(text, self.marginX, self.gm.screenH - self.marginY - textH, {
					{3, {0, 0, 0}},
				})
			end
		end
	end
end

function Hud:drawPerk()
    if self.gm.selectedStartPerk then
		local perkName = settings.LEVEL_PERKS[self.gm.selectedStartPerk][1]
		local row = pm.perkIcons[perkName][1]
		local col = pm.perkIcons[perkName][2]
		
		if pm.perkSheet.tiles[row] == nil or pm.perkSheet.tiles[row][col] == nil then
			row = 1
			col = 1
		end
		
		local bounds = hf.getQuadBounds(pm.perkSheet.imageData, pm.perkSheet.tiles[row][col])
		local qx, qy, qw, qh = wm.weaponSheet.tiles[row][col]:getViewport()
		
		if not self.gm:isActivePerk() then
			love.graphics.setColor(0.35, 0.35, 0.35, 1)
		else
			love.graphics.setColor(1, 1, 1, 1)
		end
		
		hf.drawOutlineImage(
			pm.perkSheet.image, 
			pm.perkSheet.tiles[row][col], 
			math.ceil(self.gm.screenW - self.marginX + (qw - bounds.width - bounds.x) * self.scale - qw / 2 * self.scale),
			math.ceil(self.gm.screenH - self.marginY + (qh - bounds.height - bounds.y) * self.scale - qh / 2 * self.scale),
			{
				width = self.gm:isActivePerk() and 1 or 0,
				color = wm.dropColor,
				mainColor = not self.gm:isActivePerk() and { 0.5, 0.5, 0.5 } or { 1, 1, 1 },
				rotation = 0,
				sx = self.scale,
				sy = self.scale,
				ox = qw / 2,
				oy = qh / 2,
				withStart = false,
			}
		)
	end
end

function Hud:drawScore()
	local text = string.format("%06d", scm.total or 0)
	local font = love.graphics.getFont()
	local textW = font:getWidth(text)
	local textH = font:getHeight()
	
	love.graphics.setColor(1, 1, 1)
	
	hf.drawLayeredOutlineText(text, self.gm.screenW - self.marginX - textW, self.marginY, {
		{6, wm.dropColor},
		{3, {0, 0, 0}},
	})
	
	local msg, time = scm:getMessage()
	if msg then
		local visible = true
		local showTime = 1.5
		if time and time <= showTime then
			local k = showTime - math.max(0, time)
			local freq = 4
			visible = math.sin(k * math.pi * 2 * freq) > 0
		end

		if visible then
			love.graphics.setColor(wm.dropColor)
			
			hf.drawLayeredOutlineText(msg, self.gm.screenW - self.marginX - font:getWidth(msg), textH + self.marginY + 12, {
				{6, wm.dropColor},
				{3, {0, 0, 0}},
			})
		end
	end
end

function Hud:drawBossBar()
	if not self.gm.boss or not self.gm.boss:isAlive()
			or not self.gm.boss.hp or not self.gm.boss.maxHp or self.gm.boss.hp == 0
			or not self.gm.boss.bossName or not self.gm.boss.bossColor
			or self.gm.state ~= "level" then
			
		return
	end

	local boss = self.gm.boss
	local font = self.gm.params.fonts.pixel20

	local barW = 720
	local barH = 18
	local x = (self.gm.screenW - barW) / 2
	local y = 25
	local border = 3

	local hp = math.max(0, boss.hp or 0)
	local maxHp = math.max(1, boss.maxHp or 1)
	local frac = math.min(1, hp / maxHp)

	local bgR, bgG, bgB, bgA = 0, 0, 0, 1
	local emptyR, emptyG, emptyB, emptyA = 0.2, 0.2, 0.2, 1

	local nameColor = boss.bossColor or {1, 1, 1, 1}
	local fillColor = boss.bossColor or {1, 1, 1, 1}
	local fr, fg, fb, fa = fillColor[1] or 1, fillColor[2] or 1, fillColor[3] or 1, fillColor[4] or 1

	love.graphics.push()
	
	love.graphics.setColor(wm.dropColor)
	love.graphics.rectangle("fill", x - border * 2, y - border * 2, barW + border * 4, barH + border * 4, 4, 4)
	
	love.graphics.setColor(0, 0, 0)
	love.graphics.rectangle("fill", x - border, y - border, barW + border * 2, barH + border * 2, 4, 4)

	love.graphics.setColor(emptyR, emptyG, emptyB, emptyA)
	love.graphics.rectangle("fill", x, y, barW, barH, 3, 3)

	local fillW = math.max(0, math.floor(barW * frac))
	if fillW > 0 then
		love.graphics.setColor(fr, fg, fb, fa)
		love.graphics.rectangle("fill", x, y, fillW, barH, 3, 3)
	end

	love.graphics.setColor(0, 0, 0, 0.08)
	love.graphics.rectangle("fill", x + fillW, y, barW - fillW, barH, 3, 3)
	
	love.graphics.setColor(0, 0, 0)
	love.graphics.rectangle("fill", x + barW / 2 - border / 2, y, border, barH)

	local nameText = tostring(boss.bossName)
	local nameW = font and font:getWidth(nameText) or 0
	local nameH = font and font:getHeight() or 0
	local nameX = (boss.gm.screenW - nameW) / 2
	local nameY = y + barH + 20

	love.graphics.setColor(nameColor[1] or 1, nameColor[2] or 1, nameColor[3] or 1, nameColor[4] or 1)
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(font)
	
	hf.drawLayeredOutlineText(nameText, nameX, nameY, {
		{6, wm.dropColor},
		{3, {0, 0, 0}},
	})

	love.graphics.setFont(prevFont)
	
	love.graphics.pop()
end

function Hud:drawTimer()
	local text = scm:getTimeFormatted()
	
	love.graphics.setColor(1, 1, 1)
	
	hf.drawLayeredOutlineText(text, self.marginX, self.marginY, {
		{6, wm.dropColor},
		{3, {0, 0, 0}},
	})
end

function Hud:drawEnemyMarks()
	if not self.gm then return end
	
	for _, enemy in ipairs(self.gm.enemies) do
		enemy:drawMark()
	end
end

function Hud:draw()
	self:drawEnemyMarks()

	self:drawBossBar()
	
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(self.gm.params.fonts.pixel28)
	
	self:drawLowerText()
	
	if self.gm.player and self.gm.player:isAlive() then
		hf.timeDelayEffect(function()
			self:drawWeapon()
		end, self.gm.identity == "level_02_03" and self.gm.timeDelay ~= 1 and (1 - self.gm.timeDelay) or 0)
		
		self:drawPerk()
		
		hf.timeDelayEffect(function()
			self:drawTimer()
			self:drawScore()
		end, 1 - self.gm.timeDelay)
	end
	
	love.graphics.setFont(prevFont)

    love.graphics.setColor(1, 1, 1)
end

return Hud