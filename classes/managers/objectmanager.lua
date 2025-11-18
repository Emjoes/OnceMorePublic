local ObjectManager = {}
ObjectManager.__index = ObjectManager

function ObjectManager:new()
    local self = setmetatable({}, ObjectManager)

    self.presets = {}
    self.objects = {}
	
	self.presets.buttonPanel = {
		quad = {1, 1},
		colliders = { { type = "rect", x = 0, y = 0, w = 1, h = 1 }, },
		layer = "middle",
		defaultCloseCells = { {-0.5, 0}, {0.5, 0}, },
	}
	
	self.presets.bath = {
		quad = {1, 4},
		colliders = { { type = "rect", x = 0, y = 0, w = 2.8, h = 1.3 } },
		layer = "middle",
		defaultCloseCells = { 
			{-0.5, -1.5}, {0.5, -1.5},
			{-0.5, -0.5}, {0.5, -0.5},
			{-0.5, 0.5}, {0.5, 0.5},
			{-0.5, 1.5}, {0.5, 1.5},
		},
	}
	
	self.presets.bathCarpet = {
		quad = {1, 3},
		layer = "lower",
	}
	
	self.presets.sink = {
		quad = {1, 5},
		colliders = { { type = "rect", x = 0, y = 0, w = 0.9, h = 0.4 }, },
		layer = "middle",
		defaultCloseCells = { {0, -0.5}, {0, 0.5}, },
	}
	
	self.presets.toilet = {
		quad = {1, 6},
		colliders = { { type = "rect", x = 0, y = 0, w = 0.75, h = 1.15 }, },
		layer = "middle",
		defaultCloseCells = { 
			{0, -0.5}, {0, 0.5},
			{-1, -0.5}, {-1, 0.5},
		},
	}
	
	self.presets.tripleSofa = {
		quad = {1, 7},
		colliders = { { type = "rect", x = 0, y = 0, w = 3.75, h = 1.25 }, },
		layer = "middle",
		defaultCloseCells = { 
			{0, -2}, {0, -1}, {0, 0}, {0, 1}, {0, 2},
			{-1, -2}, {-1, -1}, {-1, 0}, {-1, 1}, {-1, 2},
		},
	}
	
	self.presets.weaponBox = {
		quad = {1, 8},
		colliders = { { type = "rect", x = 0, y = 0, w = 1, h = 1 }, },
		layer = "upper",
		slow = true,
		onDestroy = function(pos)
			am:play("assets/sfx/sounds/entities/box_crash.ogg")
			wm:createWeapon("shotgun"):drop(pos.x + 16, pos.y, nil, nil, true)
			wm:createWeapon("shotgun"):drop(pos.x - 16, pos.y, nil, nil, true)
			wm:createWeapon("rifle"):drop(pos.x, pos.y + (pos.y > 128 and -12 or 12), nil, nil, true)
		end
	}
	
	self.presets.tableWithTV = {
		quad = {2, 1},
		colliders = { { type = "rect", x = 0, y = 0, w = 2.2, h = 1.1 }, },
		layer = "middle",
		defaultCloseCells = { 
			{0, -0.75}, {0, 0}, {0, 0.75},
			{1, -0.75}, {1, 0}, {1, 0.75},
		},
	}

    return self
end

local function clamp(n, a, b) if n < a then return a elseif n > b then return b else return n end end

function ObjectManager:registerPreset(name, preset)
    assert(type(name) == "string" and type(preset) == "table", "Invalid preset registration")
    self.presets[name] = preset
end

function ObjectManager:setPathMap(pathMap)
    self.pathMap = pathMap
end

function ObjectManager:setObjectSet(objectset)
    self.objectset = objectset
end

function ObjectManager:blockCell(r, c)
    local pm = self.pathMap
    if not pm then return end
    if r < 1 or c < 1 or r > #pm or c > #pm[1] then return end
    pm[r][c].up = false
    pm[r][c].down = false
    pm[r][c].left = false
    pm[r][c].right = false
end

function ObjectManager:unblockCell(r, c)
    local pm = self.pathMap
    if not pm then return end
    if r < 1 or c < 1 or r > #pm or c > #pm[1] then return end
    pm[r][c].up = true
    pm[r][c].down = true
    pm[r][c].left = true
    pm[r][c].right = true
end

local function resolveOffsetsToCells(baseRow, baseCol, offsets)
    local cells = {}
    if not offsets then return cells end

    local function addOffset(off)
        if not off or #off < 2 then return end
        local rx = baseRow + off[1]
        local rc = baseCol + off[2]
        local tr = math.floor(rx + 0.5)
        local tc = math.floor(rc + 0.5)
        table.insert(cells, {tr, tc})
    end

    if type(offsets[1]) == "table" then
        for _, off in ipairs(offsets) do addOffset(off) end
    else
        addOffset(offsets)
    end

    return cells
end

function ObjectManager:createObjectFromPreset(name, row, col, rotation, opts)
    opts = opts or {}
    local preset = self.presets[name]
    assert(preset, "Preset not found: " .. tostring(name))

    local tileSize = opts.tileSize or preset.tileSize or 16

    local offsets = opts.closeOffsets or preset.defaultCloseCells
    local cellsToBlock = resolveOffsetsToCells(row, col, offsets)

    local ObjectClass = opts.objectClass or (require and require("classes.entities.object"))
    assert(ObjectClass, "Object class not provided (opts.objectClass) and not found by require")

    local quad = nil
    if preset.quad then
        if type(preset.quad) == "function" then
            quad = preset.quad(preset)
        else
            if opts.quadGetter then
                quad = opts.quadGetter(preset.quad)
            else
                quad = preset.quad
            end
        end
    end

    local obj = ObjectClass:new(
		name, 
		opts.image or preset.image or self.objectset.image, 
		quad, 
		row, 
		col, 
		rotation or 0,
		tileSize
	)
	obj.layer = preset.layer
	obj.slow = preset.slow
	obj.onDestroy = preset.onDestroy

    local createdColls = {}
    if self:withObjects(name) and preset.colliders then
        for _, c in ipairs(preset.colliders) do
            if c.type == "rect" then
                local realR = row + (c.y or 0) - (c.h / 2)
                local realC = col + (c.x or 0) - (c.w / 2)
                local created = self:createRectCollider(realR, realC, c.w or 1, c.h or 1, "Object", preset.layer, tileSize)
				created:setAngle(math.rad(rotation or 0))
				created.owner = obj
                table.insert(createdColls, created)
            elseif c.type == "circle" then
                local realR = row + (c.y or 0)
                local realC = col + (c.x or 0)
                local created = self:createCircleCollider(realR, realC, c.r or 0.5, "Object", preset.layer, tileSize)
				created.owner = obj
                table.insert(createdColls, created)
            end
        end
    end
	
	obj.colliders = createdColls

    obj._blockedCells = {}
    if self:withObjects(name) and self.pathMap and #cellsToBlock > 0 then
        for _, rc in ipairs(cellsToBlock) do
            local rr, cc = rc[1], rc[2]
            self:blockCell(rr, cc)
            table.insert(obj._blockedCells, {rr, cc})
        end
    end

    table.insert(self.objects, obj)
	
    return obj
end

function ObjectManager:create(name, row, col, rotation, opts)
    return self:createObjectFromPreset(name, row, col, rotation, opts)
end

function ObjectManager:removeObject(obj)
    for i, o in ipairs(self.objects) do
        if o == obj then
            if o._blockedCells then
                for _, rc in ipairs(o._blockedCells) do
                    self:unblockCell(rc[1], rc[2])
                end
            end
            table.remove(self.objects, i)
            return true
        end
    end
    return false
end

function ObjectManager:getObjectsAtCell(r, c)
    local res = {}
    for _, o in ipairs(self.objects) do
        if o._blockedCells then
            for _, rc in ipairs(o._blockedCells) do
                if rc[1] == r and rc[2] == c then
                    table.insert(res, o)
                    break
                end
            end
        end
    end
    return res
end

local function safeDestroyCollider(c)
    if not c then return end
    if type(c) == "table" then
        if c.destroy then
            pcall(function() c:destroy() end)
            return
        elseif c.remove then
            pcall(function() c:remove() end)
            return
        end
    end
    pcall(function()
        if c and type(c) == "userdata" and c.destroy then c:destroy() end
    end)
end

function ObjectManager:destroy()
    for i = #self.objects, 1, -1 do
        local o = self.objects[i]
		
        if o._blockedCells then
            for _, rc in ipairs(o._blockedCells) do
                self:unblockCell(rc[1], rc[2])
            end
            o._blockedCells = nil
        end
		
        if o.colliders then
            for _, c in ipairs(o.colliders) do
                safeDestroyCollider(c)
            end
            o.colliders = {}
        end
		
        table.remove(self.objects, i)
    end
end

function ObjectManager:draw(layer, slow)
	for _, o in ipairs(self.objects) do
		local sl = false
		if o.slow then
			sl = true
		end
		
		if self:withObjects(o.name) and o.layer == layer and sl == slow then
			o:draw()
		end
	end
end

function ObjectManager:createRectCollider(realRow, realCol, w, h, tag, layer, tileSize)
    local px = (realCol - 0.5) * tileSize
    local py = (realRow - 0.5) * tileSize
    local pw = (w or 1) * tileSize
    local ph = (h or 1) * tileSize

    local col = world:newRectangleCollider(px, py, pw, ph)
	col.width = pw
	col.height = ph
    col:setType("static")
    col:setCollisionClass(tag)
	col.layer = layer
    return col
end

function ObjectManager:createCircleCollider(realRow, realCol, r, tag, layer, tileSize)
    local px = (realCol - 0.5) * tileSize
    local py = (realRow - 0.5) * tileSize
    local pr = (r or 0.5) * tileSize
    local col = world:newCircleCollider(px, py, pr)
    col:setType("static")
    col:setCollisionClass(tag)
	col.layer = layer
    return col
end

function ObjectManager:withObjects(name)
	if name == "buttonPanel" or name == "weaponBox" then
		return true
	end

	return settings.WITHOUT_OBJECTS == 0
end

return ObjectManager