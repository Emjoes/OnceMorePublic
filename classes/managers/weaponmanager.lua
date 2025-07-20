local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"

local WeaponManager = {
    weaponSheet = TileSheet:new("assets/gfx/imgs/hud/weapon_icons.png", 64, 64),

    weaponPresets = {
        pistol = { 0.4, false, 8 },
        rifle = { 0.09, true, 24 },
        minigun = { 0.025, true, 999 },
    },

    weaponShifts = {
        player_01 = {
            pistol = { -2, -22 },
			rifle = { -1.4, -18 },
			minigun = { -1.4, -18 },
        },
        enemy_01 = {
            pistol = { 2, -23 },
			rifle = { 1.4, -18 },
			minigun = { 1.4, -18 },
        },
    },
	
	weaponIcons = {
		pistol = { 1, 1 },
		rifle = { 1, 2 },
		minigun = { 1, 2 },
	},
	
	droppedWeapons = {}
}
WeaponManager.__index = WeaponManager

function WeaponManager:createWeapon(name, owner)
    local preset = self.weaponPresets[name]
	local number = owner and owner.number or "player_01"
	local shift = self.weaponShifts[number][name] or self.weaponShifts[number].pistol
	
    return Weapon:new(name, preset[1], preset[2], preset[3], shift[1], shift[2], owner, self)
end

function WeaponManager:drawDroppedWeapons(camera)
    for _, weapon in ipairs(self.droppedWeapons) do
        weapon:drawDropped(camera)
    end
end

return WeaponManager