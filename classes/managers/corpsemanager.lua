local hf = require "classes.helpers.helpfunctions"

local settings = require "config.settings"

local CorpseManager = {
    corpses = {},
    corpseImages = {},
	corpseImageDatas = {},
    corpseQuads = {},
	tileSize = 64,
	scale = 0.75,
}

function CorpseManager:create(world, name, x, y, angle, inplace, speed)
    if not self.corpseImages[name] then
        local path = "assets/gfx/imgs/entities/" .. name .. "_bodies.png"
        self.corpseImages[name] = love.graphics.newImage(path)
        self.corpseImageDatas[name] = love.image.newImageData(path)
    end

    if not self.corpseQuads[name] then
        local pose = settings.BODY_POSES.corpse
        local quad = love.graphics.newQuad(
            (pose[2] - 1) * CorpseManager.tileSize, (pose[1] - 1) * CorpseManager.tileSize,
            CorpseManager.tileSize, CorpseManager.tileSize,
            self.corpseImages[name]:getDimensions()
        )
        self.corpseQuads[name] = quad
    end

    local corpse = {}
    local b = hf.getQuadBounds(self.corpseImageDatas[name], self.corpseQuads[name])
	local w, h = b.width * CorpseManager.scale, b.height * CorpseManager.scale
	
	corpse.name = name
	corpse.angle = angle
    corpse.image = self.corpseImages[name]
    corpse.quad = self.corpseQuads[name]

    local dx, dy = 0, h / 2
	local offsetX = dx * math.cos(angle + math.pi / 2) - dy * math.sin(angle + math.pi / 2)
	local offsetY = dx * math.sin(angle + math.pi / 2) + dy * math.cos(angle + math.pi / 2)

	local cx = x - offsetX
	local cy = y - offsetY
	
	local ww = w / 3
	local hh = h / 3

	corpse.body = world:newRectangleCollider(
		inplace and x - ww or cx - ww,
		inplace and y - hh or cy - hh,
		ww * 2, hh * 2
	)
	
    corpse.body:setType("dynamic")
    corpse.body:setCollisionClass("Corpse")
	
    corpse.body:setFixedRotation(true)
    corpse.body:setLinearDamping(8)
    corpse.body:setRestitution(0.2)
	
	if not inplace then
		corpse.body:setLinearVelocity(
			(speed or settings.CORPSE_VELOCITY) * math.cos(angle),
			(speed or settings.CORPSE_VELOCITY) * math.sin(angle)
		)
	end
    corpse.body:setAngle(angle + math.pi / 2)

    corpse.body:setPreSolve(function(corpseCollider, other, contact)
        local otherClass = other.collision_class
        if otherClass == "Wall" or otherClass == "Glass" or otherClass == "Door" then
			if not corpse.stopped then
				corpse.stopped = true
				corpse.body:setLinearVelocity(0, 0)
				corpse.body:setAngularVelocity(0)
			end
			contact:setEnabled(false)
        end
    end)

    table.insert(self.corpses, corpse)
	
	return corpse
end

function CorpseManager:draw(camera)
	camera:attach()

	local zoom = settings.ZOOM
	
	local screenW, screenH = canvas:getDimensions()
	local camX, camY = camera.x - screenW / zoom / 2, camera.y - screenH / zoom / 2
	local buffer = 16
	
    for _, corpse in ipairs(self.corpses) do
        local x, y = corpse.body:getPosition()
        local angle = corpse.body:getAngle()
		
		if x > camX - buffer and x < camX + screenW / zoom + buffer and
           y > camY - buffer and y < camY + screenH / zoom + buffer then
        
			love.graphics.draw(
				corpse.image,
				corpse.quad,
				x, y,
				angle,
				CorpseManager.scale, CorpseManager.scale,
				CorpseManager.tileSize / 2, CorpseManager.tileSize / 2
			)
		end
    end
	
	camera:detach()
end

function CorpseManager:destroy()
    for _, corpse in ipairs(self.corpses) do
        if corpse.body and not corpse.body:isDestroyed() then
            corpse.body:destroy()
        end
    end
    self.corpses = {}
end

return CorpseManager