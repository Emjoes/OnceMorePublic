local ScoreManager = {}

local love_timer = love and love.timer

local function now()
    if love_timer and love_timer.getTime then
        return love_timer.getTime()
    end
    return os.time()
end

ScoreManager.total = 0
ScoreManager.fixed = 0
ScoreManager.active = {}
ScoreManager.lastMessage = nil

ScoreManager.stats = {
    kill = 0,
    multikill = 0,
    boss = 0
}
ScoreManager.fixedStats = nil

ScoreManager.config = {
    kill = {base = 100, step = 25, window = 4, boss = 10}
}

function ScoreManager:add(tag, enemy, weapon)
    if enemy and enemy.hp and enemy.hp > (weapon and weapon.damage or 1) or (enemy and enemy.exclude) or (enemy and enemy.unscored) then return end

    local cfg = self.config[tag]
    if not cfg then return end

    local t = now()
    local act = self.active[tag]
    if not act then
        act = {count = 0, last = 0}
        self.active[tag] = act
    end

    if t - act.last <= cfg.window then
        act.count = act.count + 1

        if tag == "kill" and self.gm and self.gm.state == "level" and not self.gm.startName
                and not self.gm.leaving and self.gm:isActiveSelectedPerk("reload")
                and self.active and self.active["kill"] and self.active["kill"].count and self.active["kill"].count % 3 == 0
                and self.gm.player and self.gm.player:isAlive()
                and self.gm.player.weapon and self.gm.player.weapon.ammo < self.gm.player.weapon.maxAmmo then

            self.gm.player.weapon.ammo = self.gm.player.weapon.ammo + 1
            self.gm:playSound("perks/reload")
        end
    else
        act.count = 1
    end
    act.last = t

    local basePoints = cfg.base
    if enemy and enemy.bossName then
        basePoints = cfg.base * cfg.boss
    end

    local multBonus = 0
    if act.count > 1 then
        multBonus = (act.count - 1) * cfg.step / 100 * basePoints
    end

    local points = basePoints + multBonus

    self.total = self.total + points

    if tag == "kill" then
        if multBonus and multBonus > 0 then
            self.stats.multikill = (self.stats.multikill or 0) + multBonus
        end
        if enemy and enemy.bossName then
            self.stats.boss = (self.stats.boss or 0) + basePoints
		else
			self.stats.kill = (self.stats.kill or 0) + basePoints
        end
    end

    self.lastMessage = {
        tag = tag,
        count = act.count,
        points = points,
        timeLeft = cfg.window
    }

    return points
end

function ScoreManager:fix()
    self.fixed = self.total
    self.fixedStats = {
        kill = self.stats.kill,
        multikill = self.stats.multikill,
        boss = self.stats.boss
    }
end

function ScoreManager:loadFixed()
    self.total = self.fixed or 0
	
    if self.fixedStats then
        self.stats.kill = self.fixedStats.kill or 0
        self.stats.multikill = self.fixedStats.multikill or 0
        self.stats.boss = self.fixedStats.boss or 0
    else
        self.stats.kill = 0
        self.stats.multikill = 0
        self.stats.boss = 0
    end
	
	if self.gm.state ~= "ui" then
		self.active = {}
		self.lastMessage = nil
	end
end

function ScoreManager:getMessage()
    if not self.lastMessage then return nil end
    return string.format('x%s', self.lastMessage.count), self.lastMessage.timeLeft
end

function ScoreManager:update(dt)
    if self.lastMessage then
        self.lastMessage.timeLeft = self.lastMessage.timeLeft - (dt or 0)
        if self.lastMessage.timeLeft <= 0 then
            self.lastMessage = nil
        end
    end
end

function ScoreManager:getStats()
    local out = {}
    local killPoints = math.floor(self.stats.kill or 0)
    local multPoints = math.floor(self.stats.multikill or 0)
    if killPoints > 0 then
        table.insert(out, {"stat_kill", killPoints})
    else
        table.insert(out, {"stat_kill", 0})
    end
    table.insert(out, {"stat_multikill", multPoints})
    if self.stats.boss and self.stats.boss > 0 then
        table.insert(out, {"stat_boss", math.floor(self.stats.boss)})
    end
    table.insert(out, {"stat_total", math.floor(self.total or 0)})
    return out
end

function ScoreManager:reload()
    self.total = 0
    self.fixed = 0
    self:reloadMults()
    self.stats = { kill = 0, multikill = 0, boss = 0 }
    self.fixedStats = nil
end

function ScoreManager:reloadMults()
    self.active = {}
    self.lastMessage = nil
end

return ScoreManager