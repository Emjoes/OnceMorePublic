local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"

local WeaponManager = {}
WeaponManager.__index = WeaponManager

function WeaponManager:new()
    local self = setmetatable({}, WeaponManager)

	self.weaponSheet = TileSheet:new("assets/gfx/imgs/hud/weapon_icons.png", 64, 64)

    self.weaponPresets = {
        pistol = {0.4, false, 24, -2, -22},
        minigun = {0.025, true, 999, -2, -22},
    }
	
	self.weaponShifts = {
		player_01 = {
			pistol = {-2, -22},
			minigun = {-2, -22},
		},
		enemy_01 = {
			pistol = {3, -23},
			minigun = {3, -23}
		}
	}

    return self
end

function WeaponManager:createWeapon(name, owner)
    local preset = self.weaponPresets[name]
	local shift = self.weaponShifts[owner][name]

    return Weapon:new(name, preset[1], preset[2], preset[3], shift[1], shift[2])
end

return WeaponManager