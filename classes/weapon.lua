local options = require "options"

options.load()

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

function Weapon:canShoot()
    return self.cooldown == 0 and self.ammo > 0
end

function Weapon:tryShoot(camera, bm, owner)
    if self:canShoot() then
        self.cooldown = self.fireDelay
        self.ammo = self.ammo - 1

        local cosR = math.cos(owner.rotation)
        local sinR = math.sin(owner.rotation)
        local offsetX = self.offsetX * cosR - self.offsetY * sinR
        local offsetY = self.offsetX * sinR + self.offsetY * cosR

        local startX = owner.x + offsetX
        local startY = owner.y + offsetY

        if options.video.shake == 1 and owner.name == "Player" then
            camera:shake(3, 0.15, 144)
        end

        if self.ammo == 0 then
            owner:setWeapon(nil)
        end

        bm:shoot(startX, startY, owner.rotation, owner.name)
    end
end


return Weapon