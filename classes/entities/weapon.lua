local am = require "classes.managers.audiomanager"
local bm = require "classes.managers.bulletmanager"

local options = require "config.options"

local Weapon = {}
Weapon.__index = Weapon

function Weapon:new(name, fireDelay, isAutomatic, ammo, offsetX, offsetY, owner, wm)
    local self = setmetatable({}, Weapon)

    self.name = name
    self.fireDelay = fireDelay
    self.isAutomatic = isAutomatic
    self.ammo = ammo
	self.maxAmmo = ammo
	self.offsetX = offsetX or 0
	self.offsetY = offsetY or 0
	self.owner = owner
	self.wm = wm

    self.cooldown = 0

    return self
end

function Weapon:update(dt)
    if self.cooldown > 0 then
        self.cooldown = math.max(0, self.cooldown - dt)
    end
end

function Weapon:canShoot(world)
	if self.cooldown > 0 or self.ammo <= 0 then
		return false
	end

	return not self:checkWall(world)
end

function Weapon:checkWall(world, rotation)
	local cosR, sinR
	if rotation then
		cosR = math.cos(rotation)
		sinR = math.sin(rotation)
	else
		cosR = math.cos(self.owner.rotation)
		sinR = math.sin(self.owner.rotation)
	end
	
	local offsetX = self.offsetX * cosR - self.offsetY * sinR
	local offsetY = self.offsetX * sinR + self.offsetY * cosR

	local startX = self.owner.x
	local startY = self.owner.y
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

function Weapon:tryShoot(camera, world)
	if not self:canShoot(world) then return end
	
	self.cooldown = self.fireDelay
	self.ammo = self.ammo - 1

	local cosR = math.cos(self.owner.rotation)
	local sinR = math.sin(self.owner.rotation)
	local offsetX = self.offsetX * cosR - self.offsetY * sinR
	local offsetY = self.offsetX * sinR + self.offsetY * cosR

	local startX = self.owner.x + offsetX
	local startY = self.owner.y + offsetY

	if options.video.shake == 1 and self.owner.name == "Player" then
		camera:shake(3, 0.15, options.video.fps)
	end
	
	am:play("assets/sfx/sounds/weapons/" .. self.name .. ".wav")

	bm:shoot(world, startX, startY, self.owner.rotation, self.owner.name)
end

function Weapon:drop(r, c, tw, th)
	if self.owner and self.owner:isAlive() then
		am:play("assets/sfx/sounds/weapons/drop.wav")
	end
	
    self.dropX = self.owner and self.owner.x or (c - 0.5) * (tw or 16)
    self.dropY = self.owner and self.owner.y or (r - 0.5) * (th or 16)

	if self.owner then
		self.owner.weapon = nil
		self.owner = nil
	end

	table.insert(self.wm.droppedWeapons, self)
end

function Weapon:pick(owner)
    if not self.dropX or not self.dropY then return false end
	
	am:play("assets/sfx/sounds/weapons/pick.wav")
	
	if owner.weapon then
		owner.weapon:drop()
	end

	owner:setWeapon(self)

	self.dropX = nil
	self.dropY = nil
	
	self.offsetX = (self.wm.weaponShifts[owner.number][self.name] or self.wm.weaponShifts[owner.number].pistol)[1]
	self.offsetY = (self.wm.weaponShifts[owner.number][self.name] or self.wm.weaponShifts[owner.number].pistol)[2]
	
	for i = #self.wm.droppedWeapons, 1, -1 do
        if self.wm.droppedWeapons[i] == self then
            table.remove(self.wm.droppedWeapons, i)
            break
        end
    end
end

function Weapon:drawDropped(camera)
    if not self.dropX or not self.dropY then return end

    camera:attach()
	
	local row = (self.wm.weaponIcons[self.name] or self.wm.weaponIcons.pistol)[1]
	local col = (self.wm.weaponIcons[self.name] or self.wm.weaponIcons.pistol)[2]
	
	if self.wm.weaponSheet.tiles[row] == nil or self.wm.weaponSheet.tiles[row][col] == nil then
		row = 1
		col = 1
	end

    local quad = self.wm.weaponSheet.tiles[row][col]
    love.graphics.draw(
        self.wm.weaponSheet.image,
        quad,
        self.dropX,
        self.dropY,
        0,
        0.25, 0.25,
        self.wm.weaponSheet.tileWidth / 2,
        self.wm.weaponSheet.tileHeight / 2
    )
	
    camera:detach()
end

return Weapon