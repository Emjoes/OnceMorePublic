local am = require "classes.managers.audiomanager"

local options = require "config.options"

local Weapon = {}
Weapon.__index = Weapon

function Weapon:new(name, fireDelay, isAutomatic, ammo, offsetX, offsetY)
    local self = setmetatable({}, Weapon)

    self.name = name
    self.fireDelay = fireDelay
    self.isAutomatic = isAutomatic
    self.ammo = ammo
	self.maxAmmo = ammo
	self.offsetX = offsetX or 0
	self.offsetY = offsetY or 0

    self.cooldown = 0

    return self
end

function Weapon:update(dt)
    if self.cooldown > 0 then
        self.cooldown = math.max(0, self.cooldown - dt)
    end
end

function Weapon:canShoot(owner, world)
	if self.cooldown > 0 or self.ammo <= 0 then
		return false
	end

	return not self:checkWall(owner, world)
end

function Weapon:checkWall(owner, world)
	local cosR = math.cos(owner.rotation)
	local sinR = math.sin(owner.rotation)
	local offsetX = self.offsetX * cosR - self.offsetY * sinR
	local offsetY = self.offsetX * sinR + self.offsetY * cosR

	local startX = owner.x
	local startY = owner.y
	local endX = startX + offsetX
	local endY = startY + offsetY

	local hit = false

	world:rayCast(startX, startY, endX, endY, function(fixture)
		local collider = fixture:getUserData()
		local classes = { Wall = true, Glass = true, Door = true }
		if collider and classes[collider.collision_class] then
			hit = true
			return 0
		end
		return 1
	end)

	return hit
end

function Weapon:tryShoot(camera, bm, world, owner)
	if not self:canShoot(owner, world) then return end
	
	self.cooldown = self.fireDelay
	self.ammo = self.ammo - 1

	local cosR = math.cos(owner.rotation)
	local sinR = math.sin(owner.rotation)
	local offsetX = self.offsetX * cosR - self.offsetY * sinR
	local offsetY = self.offsetX * sinR + self.offsetY * cosR

	local startX = owner.x + offsetX
	local startY = owner.y + offsetY

	if options.video.shake == 1 and owner.name == "Player" then
		camera:shake(3, 0.15, options.video.fps)
	end
	
	am:play("assets/sfx/sounds/weapons/" .. self.name .. ".wav")

	bm:shoot(world, startX, startY, owner.rotation, owner.name)
end

return Weapon