-- Extents count whole floor tiles from the original tile in world X/Z.
local FloorTiles = {Size = 2}

function FloorTiles.isFloor(name)
	return name == "Tatami Floor" or name == "Straight Planks"
end

-- Joints are inset from the tile edges, half a board apart in adjacent rows.
-- This keeps the stagger visible even on a single tile.
function FloorTiles.addPlanks(base)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "PlankPattern"
	surface.Face = Enum.NormalId.Top
	surface.CanvasSize = Vector2.new(128, 128)
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.LightInfluence = 1
	surface.Active = false
	local function stripe(name, x, y, width, height, opacity)
		local strip = Instance.new("Frame")
		strip.Name = name
		strip.BorderSizePixel = 0
		strip.BackgroundColor3 = Color3.fromRGB(74, 43, 24)
		strip.BackgroundTransparency = 1 - opacity
		strip.Position = UDim2.fromScale(x, y)
		strip.Size = UDim2.fromScale(width, height)
		strip.Parent = surface
	end
	local seam = 3 / surface.CanvasSize.X
	local rowHeight = 0.5
	stripe("BoardTone", 0, rowHeight, 1, rowHeight, 0.08)
	for row = 0, 1 do
		local y = row * rowHeight
		local joint = if row == 0 then 0.25 else 0.75
		stripe("LongSeam", 0, y, 1, seam, 0.36)
		stripe("EndJoint", joint, y + seam, seam, rowHeight - seam, 0.34)
	end
	surface.Parent = base
end

function FloorTiles.new()
	return {West = 0, East = 0, North = 0, South = 0}
end

function FloorTiles.corner(center, bounds, sign)
	local x = if sign.X < 0 then bounds.West else bounds.East
	local z = if sign.Z < 0 then bounds.North else bounds.South
	return center + Vector3.new(sign.X * (x + 0.5), 0, sign.Z * (z + 0.5)) * FloorTiles.Size
end

function FloorTiles.valid(bounds)
	if type(bounds) ~= "table" then return false end
	for _, key in ipairs({"West", "East", "North", "South"}) do
		local n = bounds[key]
		if type(n) ~= "number" or n % 1 ~= 0 or n < 0 then return false end
	end
	return true
end

-- Each tile is centered in one grid cell, including along plot seams.
function FloorTiles.fits(center, bounds, floors)
	if not FloorTiles.valid(bounds) then return false end
	local area = 0
	for _, floor in ipairs(floors) do
		area += floor.Size.X * floor.Size.Z
	end
	local size = FloorTiles.Size
	if (bounds.West + bounds.East + 1) * (bounds.North + bounds.South + 1) * size * size > area + 0.001 then
		return false
	end
	local margin = size / 2 - 0.001
	for x = -bounds.West * size, bounds.East * size, size do
		for z = -bounds.North * size, bounds.South * size, size do
			local point = center + Vector3.new(x, 0, z)
			local covered = false
			for _, floor in ipairs(floors) do
				local p = floor.CFrame:PointToObjectSpace(point)
				if math.abs(p.X) <= floor.Size.X / 2 - margin and math.abs(p.Z) <= floor.Size.Z / 2 - margin then
					covered = true
					break
				end
			end
			if not covered then return false end
		end
	end
	return true
end

-- Return only uncovered cells. The first offset drives the main model even
-- when the original cell is occupied and only the extension is free.
function FloorTiles.available(center, bounds, floors, folder, moving)
	if not FloorTiles.fits(center, bounds, floors) then
		return false, "Keep the entire floor on unlocked grid cells."
	end
	local size, occupied = FloorTiles.Size, {}
	for _, tile in ipairs(if folder then folder:GetChildren() else {}) do
		if tile == moving or not FloorTiles.isFloor(tile.Name) or not tile:IsA("Model") then continue end
		local base = tile:FindFirstChild("FloorBase")
		local delta = (if base and base:IsA("BasePart") then base.Position else tile:GetPivot().Position) - center
		if math.abs(delta.Y) >= 0.25 then continue end
		-- An off-grid tile can overlap more than one cell.
		for x = math.floor(delta.X / size), math.ceil(delta.X / size) do
			for z = math.floor(delta.Z / size), math.ceil(delta.Z / size) do
				if math.abs(delta.X - x * size) < size - 0.001 and math.abs(delta.Z - z * size) < size - 0.001 then
					occupied[Vector3.new(x, 0, z)] = true
				end
			end
		end
	end
	local offsets = {}
	if not occupied[Vector3.zero] then table.insert(offsets, Vector3.zero) end
	for x = -bounds.West, bounds.East do
		for z = -bounds.North, bounds.South do
			local cell = Vector3.new(x, 0, z)
			if cell ~= Vector3.zero and not occupied[cell] then
				table.insert(offsets, cell * size)
			end
		end
	end
	if #offsets == 0 then return false, "This area already has flooring." end
	return true, nil, offsets
end

return FloorTiles
