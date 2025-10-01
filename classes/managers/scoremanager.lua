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

ScoreManager.config = {
    kill = {base = 100, step = 25, window = 4, boss = 5}
}

function ScoreManager:add(tag, enemy, weapon)
	if enemy.hp and enemy.hp > (weapon and weapon.damage or 1) or enemy.exclude or enemy.unscored then return end
	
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
	
    local points = (enemy.bossName and cfg.base * cfg.boss or cfg.base)
	points = points + (act.count - 1) * cfg.step / 100 * points
	
    self.total = self.total + points
	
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
end

function ScoreManager:loadFixed()
    self.total = self.fixed or 0
	self.active = {}
    self.lastMessage = nil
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

function ScoreManager:reload()
    self.total = 0
    self.fixed = 0
    self:reloadMults()
end

function ScoreManager:reloadMults()
    self.active = {}
    self.lastMessage = nil
end

return ScoreManager