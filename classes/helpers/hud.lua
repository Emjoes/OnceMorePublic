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

function Hud:drawUpperText()
	local text = self.gm:getLowerText() or self.gm:getHintText()

	if text then
		local font = love.graphics.getFont()
		local textW = font:getWidth(text)
		local textH = font:getHeight()
		
		love.graphics.setColor(1, 1, 1)

		hf.drawLayeredOutlineText(text, (self.gm.screenW - textW) / 2, self.marginY, {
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

function Hud:drawSlow(unlock, drawX, drawY)
	if not unlock and (not self.gm or not self.gm.slow) then return end
	
	local slow
	if not unlock then
		slow = self.gm.slow
	end
	
	local maxTime = unlock and 1 or slow.maxTime
	local timeLeft = unlock and 1 or slow.timeLeft
	local tickTimeBig = unlock and 1 or slow.tickTimeBig
	local tickTime = unlock and 1 or slow.tickTime
	local gap = 10

	local mainBarW = 80 * (tickTimeBig / tickTime)
	local mainBarH = 24
	local border = 3

	local groups = {}
	local t = 0
	local eps = 1e-9
	while t < maxTime - eps do
		local dur = math.min(tickTimeBig, maxTime - t)
		table.insert(groups, { start = t, dur = dur })
		t = t + dur
	end

	local n = #groups
	if n == 0 then return end

	local blockWidths = {}
	local totalW = 0
	for i, g in ipairs(groups) do
		local w = math.floor(mainBarW * (g.dur / tickTimeBig))
		if w < 6 then w = 6 end
		blockWidths[i] = w
		totalW = totalW + w
	end
	totalW = totalW + gap * (n - 1)

	local startX = unlock and drawX - totalW / 2 or (self.gm.screenW - totalW) / 2
	local y = unlock and drawY + 12 or self.gm.screenH - self.marginY - mainBarH - 8

	local emptyR, emptyG, emptyB, emptyA = 0.2, 0.2, 0.2, 1
	local function drawStyledBar(px, py, pw, ph, fillFrac)
		love.graphics.setColor(wm.dropColor)
		love.graphics.rectangle("fill", px - border * 2, py - border * 2, pw + border * 4, ph + border * 4, 6, 6)
		
		love.graphics.setColor(0, 0, 0)
		love.graphics.rectangle("fill", px - border, py - border, pw + border * 2, ph + border * 2, 6, 6)
		
		love.graphics.setColor(emptyR, emptyG, emptyB, emptyA)
		love.graphics.rectangle("fill", px, py, pw, ph, 4, 4)
		
		if fillFrac and fillFrac > 0 then
			local fw = math.floor(pw * math.max(0, math.min(1, fillFrac)))
			if fw > 0 then
				love.graphics.setColor(1, 1, 1)
				love.graphics.rectangle("fill", px, py, fw, ph, 4, 4)
				local innerPad = 2
				if fw - innerPad * 2 > 0 then
					love.graphics.setColor(wm.dropColor)
					love.graphics.rectangle("fill", px + innerPad, py + innerPad, math.max(0, fw - innerPad * 2), math.max(0, ph - innerPad * 2), 3, 3)
				end
			end
		end
	end

	love.graphics.push()
	
	local curX = startX
	for i, g in ipairs(groups) do
		local bw = blockWidths[i]

		local covered = math.max(0, math.min(g.dur, timeLeft - g.start))
		local localFill = (g.dur > 0) and (math.max(0, math.min(1, covered / g.dur))) or 0

		drawStyledBar(curX, y, bw, mainBarH, localFill)

		local smallW = 2
		local smallH = math.max(2, math.floor(mainBarH * 0.45))
		love.graphics.setColor(0, 0, 0, 1)

		local k = 1
		while true do
			local tpos = g.start + k * tickTime
			
			if tpos > g.start + eps then
				if tpos >= g.start + g.dur - eps then
					break
				end
				
				local rel = (tpos - g.start) / g.dur
				local px = curX + rel * bw
				local drawX = math.floor(px) + 0.5 - (smallW / 2)
				local drawY = y + math.floor((mainBarH - smallH) / 2)
				
				if drawX >= curX - 1 and drawX <= curX + bw - 1 then
					love.graphics.rectangle("fill", drawX, drawY, smallW, smallH)
				end
			end
			
			k = k + 1
		end

		curX = curX + bw
		if i < n then curX = curX + gap end
	end

	love.graphics.setColor(1, 1, 1)
	
	if unlock then
		hf.drawLayeredOutlineText("+1", drawX - 32, drawY - 36, {
			{6, wm.dropColor},
			{3, {0, 0, 0}},
		})
	end
	
	love.graphics.pop()

	love.graphics.setColor(1, 1, 1)
end

function Hud:drawEnemyMarks()
	if not self.gm then return end
	
	for _, enemy in ipairs(self.gm.enemies) do
		enemy:drawMark()
	end
end

function Hud:draw()
	self:drawEnemyMarks()
	
	local prevFont = love.graphics.getFont()
	love.graphics.setFont(self.gm.params.fonts.pixel28)
	
	self:drawUpperText()
	
	if self.gm.player and self.gm.player:isAlive() then
		self:drawBossBar()
	
		hf.timeDelayEffect(function()
			self:drawWeapon()
		end, self.gm:getTimeRate("hud_weapon"))
		
		self:drawPerk()
		
		hf.timeDelayEffect(function()
			self:drawTimer()
			self:drawScore()
			self:drawSlow()
		end, self.gm:getTimeRate("hud_counts"))
	end
	
	love.graphics.setFont(prevFont)

    love.graphics.setColor(1, 1, 1)
end

return Hud