local Weapon = require "classes.entities.weapon"

local TileSheet = require "classes.helpers.tilesheet"

local WeaponManager = {
    weaponSheet = TileSheet:new("assets/gfx/imgs/hud/weapon_icons.png", 64, 64),
    weaponAmmoSheet = TileSheet:new("assets/gfx/imgs/hud/weapon_ammo.png", 64, 64),

    weaponPresets = {
        pistol = { 0.4, false, 8 },
        rifle = { 0.09, true, 20 },
		knife = { 0, false, -1 },
        shotgun = { 0.8, false, 4, 20, 8 },
        pistol_silent = { 0.4, false, 8 },
        pistol_alex = { 0.4, false, 8 },
        rifle_sniper = { 2, false, 6, nil, nil, 80, 5 },
        minigun = { 0.025, true, 9999, 10, 1, 30 },
    },

    weaponShifts = {
        player_01 = {
            pistol = { -2, -22 },
			rifle = { -1.5, -18 },
			knife = { 0, 0 },
			shotgun = { -1.5, -15 },
            pistol_silent = { -2, -27 },
            pistol_alex = { -2, -22 },
			rifle_sniper = { -1.5, -21 },
			minigun = { -1.5, -18 },
        },
        enemy_01 = {
            pistol = { 2, -23 },
			rifle = { 1.5, -18 },
			knife = { 0, 0 },
			shotgun = { 1.5, -15 },
            pistol_silent = { 2, -28 },
			rifle_sniper = { 1.5, -24 },
			minigun = { 1.5, -18 },
        },
        enemy_02 = {
            pistol = { 2, -23 },
			rifle = { 1.5, -18 },
			knife = { 0, 0 },
			shotgun = { 1.5, -15 },
            pistol_silent = { 2, -28 },
			rifle_sniper = { 1.5, -19 },
			minigun = { 1.5, -18 },
        },
        enemy_03 = {
            pistol = { 2, -23 },
			rifle = { 1.5, -18 },
			knife = { 0, 0 },
			shotgun = { 1.5, -15 },
            pistol_silent = { 2, -28 },
			rifle_sniper = { 1.5, -19 },
			minigun = { 1.5, -18 },
        },
        enemy_04 = {
            pistol = { 2, -23 },
			rifle = { 1.5, -18 },
			knife = { 0, 0 },
			shotgun = { 1.5, -15 },
            pistol_silent = { 2, -28 },
			rifle_sniper = { 1.5, -19 },
			minigun = { 2.25, -18 },
        },
    },
	
	weaponIcons = {
		pistol = { 1, 1 },
		rifle = { 1, 2 },
		knife = { 1, 3, 45 },
		shotgun = { 1, 4 },
		pistol_silent = { 1, 5 },
		pistol_alex = { 2, 1 },
		rifle_sniper = { 2, 2 },
		minigun = { 1, 2 },
	},
	
	weaponOneHand = {
		pistol = true,
		rifle = false,
		knife = true,
		shotgun = false,
		pistol_silent = true,
		pistol_alex = true,
		rifle_sniper = false,
		minigun = false,
	},
	
	weaponAmmo = {
		pistol = {1, 1},
		rifle = {1, 2},
		shotgun = { 1, 3 },
	},
	
	droppedWeapons = {},
	dropColor = pl:getColor(5, 5),
	dropRadius = 4,
}
WeaponManager.__index = WeaponManager
WeaponManager.weaponSheet.tiles[WeaponManager.weaponIcons.rifle_sniper[1]][WeaponManager.weaponIcons.rifle_sniper[2]] = love.graphics.newQuad(
	(WeaponManager.weaponIcons.rifle_sniper[2] - 1) * WeaponManager.weaponSheet.tileWidth,
	(WeaponManager.weaponIcons.rifle_sniper[1] - 1) * WeaponManager.weaponSheet.tileHeight,
	WeaponManager.weaponSheet.tileWidth * 2,
	WeaponManager.weaponSheet.tileHeight,
	WeaponManager.weaponSheet.image:getDimensions()
)

function WeaponManager:createWeapon(name, owner)
    local preset = self.weaponPresets[name]
	local number = owner and owner.number or "player_01"
	local shift = self.weaponShifts[number][name] or self.weaponShifts[number].pistol
	
    local weapon = Weapon:new(name, preset[1], preset[2], preset[3], shift[1], shift[2], owner, self)
	
	if preset[4] and preset[5] then
		weapon.shootAngle = preset[4]
		weapon.shootBullets = preset[5]
	end
	
	if preset[6] then
		weapon.walkPercent = preset[6]
	end
	
	if preset[7] then
		weapon.damage = preset[7]
	end
	
	weapon.silent = name:lower():find("silent") ~= nil
	
	return weapon
end

function WeaponManager:drawDroppedWeapons(camera, thrown, camX, camY, screenW, screenH, zoom, buffer)
    for _, weapon in ipairs(self.droppedWeapons) do
		if weapon.isThrown == thrown then
			weapon:drawDropped(camera, camX, camY, screenW, screenH, zoom, buffer)
		end
    end
end

function WeaponManager:update(dt, world, camera)
    for _, weapon in ipairs(self.droppedWeapons) do
        weapon:update(dt, world, camera)
    end
end

return WeaponManager