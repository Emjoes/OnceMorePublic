return {
	NAME = "Once More",                       -- game name
	VERSION = "0.0.3.0",                      -- game version
	
	DEBUG = 0,                                -- 0 - standard game
	                                          -- 1 - features for debug can be turned on
	
	GOD_MODE = 0,                             -- 0 - standard game
	                                          -- 1 - player can't be killed
											  -- 2 - player gets minigun
											  -- 3 - player can't be killed & gets minigun
	
	START_STATE = "main_menu",                -- state on game start
	
	MOVE_CAMERA = 0,                          -- 0 - standard game
	                                          -- 1 - moves camera by arrow buttons
											  
    SHOW_HITBOX = 0,                          -- 0 - standard game
	                                          -- 1 - shows world hitboxes
											  
	SHOW_AREAS = 0,                           -- 0 - standard game
	                                          -- 1 - shows areas of enemies vision and hearing & camera position
	
	SHOW_PATHFIND = 0,                        -- 0 - standard game
	                                          -- 1 - shows enemies pathfinding
									
	SHOW_BEHAVIOR = 0,                        -- 0 - standard game
	                                          -- 1 - shows enemies behavior path
											  
	SHOW_GRID = 0,                            -- 0 - standard game
	                                          -- 1 - shows game grid
	
	NO_SNIPER_LINES = 0,                      -- 0 - standard game
											  -- 1 - prevent sniper lines from shooting player
	
	FILL_COLOR_DAY   = { 0.47, 0.18, 0.20 },
	FILL_COLOR_NIGHT = { 0.20, 0.11, 0.30 },

    ZOOM = 4,

    PLAYER_HITBOX_RADIUS = 5,
    PLAYER_WALK_SPEED = 120,
	PLAYER_PICK_WEAPON_RADIUS = 20,
	PLAYER_AIM_SCALE = 0.5,
	
	PLAYER_DASH_DISTANCE = 60,
	PLAYER_DASH_TIME = 0.135,
	PLAYER_DASH_COOLDOWN = 1,
	PLAYER_DASH_TRAIL_COUNT = 6,
	PLAYER_DASH_TRAIL_LIFE = 0.2,

    ENEMY_HITBOX_RADIUS = 5,
    ENEMY_WALK_SPEED = 60,
    ENEMY_RUN_SPEED = 140,
	ENEMY_HEAR_PLAYER_RADIUS = 60,
	ENEMY_HEAR_BULLET_RADIUS = 100,
	ENEMY_SHOOT_RADIUS = 125,
	ENEMY_VISION_RADIUS = 175,
	ENEMY_VISION_ANGLE = 120,
	ENEMY_TRIGGER_TIME = 3,
	ENEMY_HEAR_CHANCE = -1,
	ENEMY_REACTION_TIME = 0.5,
	ENEMY_SHOULDER_COLLIDER = {16, 8},
	
	CORPSE_VELOCITY = 100,
	
	AUTODOOR_RADIUS = 17.5,

    BULLET_SPEED = 600,
	BULLET_RADIUS = 1,
	BULLET_IMPULSE = 50,

    WEAPON_ICON_PADDING = { 42, 32 },
	WEAPON_THROW_SPEED = 250,
	WEAPON_DRAW_SCALE = 3,

    SCENE_LINES_HEIGHT = 96,
    SCENE_LINES_DURATION = 1,
	
	TEXT_MOVE_CAMERA = 1,
	TEXT_TO_CENTER = 0,
	TEXT_SLOW_DELAY = 0.05,
	TEXT_FAST_DELAY = 0.01,
	TEXT_LINE_SPACING = 8,
	
	MINIGUN_SPINUP = 0.75,
	MINIGUN_THRESHOLD = 0.1,
	
	BODY_POSES = {
		unarmed       = { 1, 1 },
		pistol        = { 1, 2 },
		bike          = { 1, 3 },
		rifle         = { 1, 4 },
		knife         = { 1, 5 },
		corpse        = { 2, 1 },
		shotgun       = { 2, 2 },
		pistol_silent = { 2, 3, 0, -16 },
		pistol_alex   = { 2, 4 },
		rifle_sniper  = { 2, 5 },
		minigun       = { 3, 1 },
	},
	
	LEVEL_WEAPONS = {
		{ "rifle",   1 },
		{ "shotgun", 2 },
		{ "rifle_sniper", 3 },
	},
	
	LEVEL_PERKS = {
		{ "dash", 2 },
	},
	
	LEVEL_COUNT = 3,
	
	BASE_WIDTH = 1536,
	BASE_HEIGHT = 864,
}