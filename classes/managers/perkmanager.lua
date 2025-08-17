local TileSheet = require "classes.helpers.tilesheet"

local PerkManager = {
    perkSheet = TileSheet:new("assets/gfx/imgs/hud/perk_icons.png", 64, 64),
	
	perkIcons = {
		pistol_silent = { 1, 1 },
	},
}
PerkManager.__index = PerkManager

return PerkManager