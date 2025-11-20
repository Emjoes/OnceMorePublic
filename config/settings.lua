return {
	NAME = "Once More",                       -- game name
	VERSION = "0.0.6.0",                      -- game version
	
	DEBUG = 0,                                -- 0 - standard game
	                                          -- 1 - features for debug can be turned on
	
	START_STATE = "logo",                     -- state on game start
	
	WEB_BUILD = 0,                            -- 0 - standard game
											  -- 1 - some additions for web build
	
	GOD_MODE = 0,                             -- 0 - standard game
	                                          -- 1 - player can't be killed
											  -- 2 - player gets minigun
											  -- 3 - player can't be killed & gets minigun
											  
    SHOW_HITBOX = 0,                          -- 0 - standard game
	                                          -- 1 - shows world hitboxes
											  
	SHOW_AREAS = 0,                           -- 0 - standard game
	                                          -- 1 - shows areas of enemies vision and hearing & camera position
	
	SHOW_PATHFIND = 0,                        -- 0 - standard game
	                                          -- 1 - shows enemies pathfinding
											  
	SHOW_PATHMAP = 0,                         -- 0 - standard game
	                                          -- 1 - shows enemies pathmap
									
	SHOW_BEHAVIOR = 0,                        -- 0 - standard game
	                                          -- 1 - shows enemies behavior path
											  
	SHOW_GRID = 0,                            -- 0 - standard game
	                                          -- 1 - shows game grid
											
	WITHOUT_OBJECTS = 1,
	
	ZOOM = 4,
	
	FILL_COLOR_DAY   = { 0.47, 0.18, 0.20 },
	FILL_COLOR_NIGHT = { 0.20, 0.11, 0.30 },

    PLAYER_HITBOX_RADIUS = 5,
    PLAYER_WALK_SPEED = 120,
	PLAYER_PICK_WEAPON_RADIUS = 20,
	PLAYER_AIM_SCALE = 0.5,
	
	PLAYER_DASH_DISTANCE = 60,
	PLAYER_DASH_TIME = 0.135,
	PLAYER_DASH_COOLDOWN = 1,
	PLAYER_DASH_TRAIL_COUNT = 5,
	PLAYER_DASH_TRAIL_LIFE = 0.2,

    ENEMY_HITBOX_RADIUS = 5,
    ENEMY_WALK_SPEED = 60,
    ENEMY_RUN_SPEED = 140,
	ENEMY_HEAR_PLAYER_RADIUS = 60,
	ENEMY_HEAR_BULLET_RADIUS = 100,
	ENEMY_SHOOT_RADIUS = 125,
	ENEMY_VISION_RADIUS = 160,
	ENEMY_VISION_ANGLE = 90,
	ENEMY_TRIGGER_TIME = 3,
	ENEMY_REACTION_TIME = 0.75,
	ENEMY_SHOULDER_COLLIDER = {20, 10},
	
	CORPSE_VELOCITY = 100,
	
	STAIRS_SPEED_PERCENT = 30,
	
	AUTODOOR_RADIUS = 17.5,

    BULLET_SPEED = 600,
	BULLET_SIZE = {1.5, 7.5},
	BULLET_IMPULSE = 50,

	WEAPON_THROW_SPEED = 250,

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
		{ "rifle",        1 },
		{ "shotgun",      2 },
		{ "rifle_sniper", 3 },
	},
	
	LEVEL_PERKS = {
		{ "dash",         2 },
		{ "reload",       3 },
	},
	
	LEVEL_COUNT = 3,
	
	GRADE_COLORS = {
        S = { 1.00, 0.84, 0.00 },
        A = { 1.00, 0.55, 0.00 },
        B = { 0.30, 0.85, 0.30 },
        C = { 0.25, 0.60, 1.00 },
        D = { 0.65, 0.65, 0.65 },
    },
	
	BASE_WIDTH = 1536,
	BASE_HEIGHT = 864,
}