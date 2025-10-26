local Gamestate = require "libraries.hump.gamestate"

local ScoreManager = {}

local love_timer = love and love.timer

local function now()
    if love_timer and love_timer.getTime then
        return love_timer.getTime()
    end
    return os.time()
end

ScoreManager.timeBonusMax = 5000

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

ScoreManager.time = 0
ScoreManager.fixedTime = nil

ScoreManager.deaths = 0

ScoreManager.levelMax = {6900, 16000, 13500}

ScoreManager.config = {
    kill = {base = 100, step = 25, window = 4, boss = 10}
}

function ScoreManager:add(tag, enemy, weapon)
    if enemy and enemy.hp and enemy.hp > (weapon and weapon.damage or 1) or (enemy and enemy.exclude) or (enemy and enemy.unscored) then return end

    local curGM = Gamestate.current()
    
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

        if tag == "kill" and curGM and curGM.state == "level" and not curGM.startName
                and not curGM.leaving and curGM:isActiveSelectedPerk("reload")
                and self.active and self.active["kill"] and self.active["kill"].count and self.active["kill"].count % 2 == 0
                and curGM.player and curGM.player:isAlive()
                and curGM.player.weapon and curGM.player.weapon.ammo < curGM.player.weapon.maxAmmo then

            curGM.player.weapon.ammo = curGM.player.weapon.ammo + 1
            curGM:playSound("perks/reload")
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
    self.fixedTime = self.time
end

function ScoreManager:loadFixed()
    local curGM = Gamestate.current()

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

    if curGM.state ~= "ui" then
        self.active = {}
        self.lastMessage = nil
    end

    if self.fixedTime then
        self.time = self.fixedTime
    else
        self.time = 0
    end
end

function ScoreManager:getMessage()
    if not self.lastMessage then return nil end
    return string.format('x%s', self.lastMessage.count), self.lastMessage.timeLeft
end

local function pad2(n)
    n = math.floor(n)
    if n < 10 then return "0" .. tostring(n) end
    return tostring(n)
end

function ScoreManager:getTimeFormatted()
    local secs = self:getTimeSeconds()
    local minutes = math.floor(secs / 60)
    local seconds = secs % 60
    return string.format("%s:%s", pad2(minutes), pad2(seconds))
end

function ScoreManager:getTimeSeconds()
    return math.floor(self.time or 0)
end

function ScoreManager:update(dt)
    local curGM = Gamestate.current()

    if self.lastMessage then
        self.lastMessage.timeLeft = self.lastMessage.timeLeft - dt
        if self.lastMessage.timeLeft <= 0 then
            self.lastMessage = nil
        end
    end

    if curGM and curGM.state == "level" 
            and not curGM.startName and not curGM.switchedComplete
            and curGM.player and curGM.player:isAlive() then
        self.time = (self.time or 0) + dt
    end
end

function ScoreManager:getStats(level)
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
    
    local timeBonus = math.max((ScoreManager.timeBonusMax - self:getTimeSeconds() * 15), 0)
    table.insert(out, {"stat_timebonus", timeBonus})

    table.insert(out, {"stat_total", self:getTotalScore()})

    table.insert(out, {"stat_death", tonumber(self.deaths or 0)})

    return out
end

function ScoreManager:getTotalScore()
    local timeBonus = math.max((ScoreManager.timeBonusMax - self:getTimeSeconds() * 15), 0)
    return math.floor(self.total or 0) + timeBonus
end

function ScoreManager:countDeath()
    self.deaths = (self.deaths or 0) + 1
end

function ScoreManager:getGrade()
	local levelIdx = level
    local maxForLevel = ScoreManager.levelMax[levelIdx] or ScoreManager.levelMax[1] or 1
    local ratio = 0
    if maxForLevel > 0 then
        ratio = self:getTotalScore() / maxForLevel
    end

    local grade
    if ratio >= 0.9 then
        if (self.deaths or 0) == 0 then
            grade = "S"
        else
            grade = "A"
        end
    elseif ratio >= 0.7 then
        grade = "B"
    elseif ratio >= 0.5 then
        grade = "C"
    else
        grade = "D"
    end
	
	return grade
end

function ScoreManager:gradeIsBetter(grade1, grade2)
    local order = { S = 5, A = 4, B = 3, C = 2, D = 1 }
    local v1 = order[grade1] or 0
    local v2 = order[grade2] or 0
    return v1 > v2
end

function ScoreManager:reload()
    self.total = 0
    self.fixed = 0
    self:reloadMults()
    self.stats = { kill = 0, multikill = 0, boss = 0 }
    self.fixedStats = nil

    self.time = 0
    self.fixedTime = nil

    self.deaths = 0
end

function ScoreManager:reloadMults()
    self.active = {}
    self.lastMessage = nil
end

return ScoreManager