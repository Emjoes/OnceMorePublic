local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"

local WeaponManager = {
    weaponSheet = TileSheet:new("assets/gfx/imgs/hud/weapon_icons.png", 64, 64),

    weaponPresets = {
        pistol = { 0.4, false, 8 },
        minigun = { 0.025, true, 999 },
    },

    weaponShifts = {
        player_01 = {
            pistol = { -2, -22 },
            minigun = { -2, -22 },
        },
        enemy_01 = {
            pistol = { 3, -23 },
            minigun = { 3, -23 },
        },
    },
	
	weaponIcons = {
		pistol = { 1, 1 },
		minigun = { 1, 1 },
	},
	
	droppedWeapons = {}
}
WeaponManager.__index = WeaponManager

function WeaponManager:createWeapon(name, owner)
    local preset = self.weaponPresets[name]
	local shift = self.weaponShifts[owner.number][name]

    return Weapon:new(name, preset[1], preset[2], preset[3], shift[1], shift[2], owner, self)
end

function WeaponManager:drawDroppedWeapons(camera)
    for _, weapon in ipairs(self.droppedWeapons) do
        weapon:drawDropped(camera)
    end
end


return WeaponManager