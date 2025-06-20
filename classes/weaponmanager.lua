local Weapon = require "classes.weapon"
local TileSheet = require "classes.tilesheet"

local WeaponManager = {}
WeaponManager.__index = WeaponManager

function WeaponManager:new()
    local self = setmetatable({}, WeaponManager)

	self.weaponSheet = TileSheet:new("assets/hud/weapon_icons.png", 64, 64)

    self.weaponPresets = {
        pistol = {0.4, false, 12, -2, -22},
    }

    return self
end

function WeaponManager:createWeapon(name)
    local preset = self.weaponPresets[name]
    if not preset then
        error("Unknown weapon: " .. tostring(name))
    end

    return Weapon:new(
        name,
        preset[1],
        preset[2],
        preset[3],
        preset[4],
        preset[5]
    )
end

return WeaponManager