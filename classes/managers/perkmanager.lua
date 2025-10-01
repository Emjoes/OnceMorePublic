local TileSheet = require "classes.helpers.tilesheet"

local PerkManager = {
    perkSheet = TileSheet:new("assets/gfx/imgs/hud/perk_icons.png", 64, 64),
	
	perkIcons = {
		dash = { 1, 1 },
		reload = { 1, 2 },
	},

	cooldown = 0
}
PerkManager.__index = PerkManager

function PerkManager:usePerk(cooldown)
    if self.cooldown <= 0 then
        self.cooldown = cooldown or 1
        return true
    end
    return false
end

function PerkManager:isActive()
    return self.cooldown <= 0
end

function PerkManager:update(dt)
    if self.cooldown > 0 then
        self.cooldown = math.max(0, self.cooldown - dt)
    end
end

return PerkManager
