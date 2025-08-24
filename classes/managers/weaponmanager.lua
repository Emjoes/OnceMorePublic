local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"

local WeaponManager = {
    weaponSheet = TileSheet:new("assets/gfx/imgs/hud/weapon_icons.png", 64, 64),

    weaponPresets = {
        pistol = { 0.4, false, 8 },
        rifle = { 0.09, true, 24 },
        minigun = { 0.025, true, 999 },
		knife = { 0, false, -1 },
        shotgun = { 0.8, false, 6, 30, 8 },
        pistol_silent = { 0.4, false, 8 },
        pistol_alex = { 0.4, false, 8 },
    },

    weaponShifts = {
        player_01 = {
            pistol = { -2, -22 },
			rifle = { -1.4, -18 },
			minigun = { -1.4, -18 },
			knife = { 0, 0 },
			shotgun = { -1.4, -15 },
            pistol_silent = { -2, -27 },
            pistol_alex = { -2, -22 },
        },
        enemy_01 = {
            pistol = { 2, -23 },
			rifle = { 1.4, -18 },
			minigun = { 1.4, -18 },
			knife = { 0, 0 },
			shotgun = { 1.4, -15 },
            pistol_silent = { 2, -28 },
        },
        enemy_02 = {
            pistol = { 2, -23 },
			rifle = { 1.4, -18 },
			minigun = { 1.4, -18 },
			knife = { 0, 0 },
			shotgun = { 1.4, -15 },
            pistol_silent = { 2, -28 },
        },
    },
	
	weaponIcons = {
		pistol = { 1, 1 },
		rifle = { 1, 2 },
		minigun = { 1, 2 },
		knife = { 1, 3, 45 },
		shotgun = { 1, 4 },
		pistol_silent = { 1, 5 },
		pistol_alex = { 2, 1 },
	},
	
	droppedWeapons = {},
	dropColor = { 0.8, 0.4, 0 },
	dropRadius = 4,
}
WeaponManager.__index = WeaponManager

function WeaponManager:createWeapon(name, owner)
    local preset = self.weaponPresets[name]
	local number = owner and owner.number or "player_01"
	local shift = self.weaponShifts[number][name] or self.weaponShifts[number].pistol
	
    local weapon = Weapon:new(name, preset[1], preset[2], preset[3], shift[1], shift[2], owner, self)
	
	if preset[4] and preset[5] then
		weapon.shootAngle = preset[4]
		weapon.shootBullets = preset[5]
	end
	
	weapon.silent = name:lower():find("silent") ~= nil
	
	return weapon
end

function WeaponManager:drawDroppedWeapons(camera, thrown)
    for _, weapon in ipairs(self.droppedWeapons) do
		if weapon.isThrown == thrown then
			weapon:drawDropped(camera)
		end
    end
end

function WeaponManager:update(dt, world, camera)
    for _, weapon in ipairs(self.droppedWeapons) do
        weapon:update(dt, world, camera)
    end
end

return WeaponManager