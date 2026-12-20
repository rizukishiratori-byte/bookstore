-- Both preview and placement derive every section from the same snapped anchor.
local WallPath = {}

-- The wall occupies a grid line. Its visible thickness may extend into
-- either neighboring cell. Test the line segment against the item itself.
function WallPath.beside(part, frame, size, itemName)
	local wall = part.CFrame
	local delta = wall:PointToObjectSpace(frame.Position)
	local right = wall:VectorToObjectSpace(frame.RightVector)
	local look = wall:VectorToObjectSpace(frame.LookVector)
	-- The counter's extra two rows reserve space for people, not wood.
	local depth = if itemName == "Checkout Counter" then 4 else size.Z
	local halfX = (math.abs(right.X) * size.X + math.abs(look.X) * depth) / 2
	local halfZ = (math.abs(right.Z) * size.X + math.abs(look.Z) * depth) / 2
	if part.Size.X >= part.Size.Z then
		halfX += part.Size.X / 2
	else
		halfZ += part.Size.Z / 2
	end
	return math.abs(delta.X) >= halfX - 0.01 or math.abs(delta.Z) >= halfZ - 0.01
end

function WallPath.windowSupports(model)
	local walls = {}
	if model then
		for _, name in ipairs({"BoundTallWall", "SecondTallWall"}) do
			local link = model:FindFirstChild(name)
			if link and link:IsA("ObjectValue") and link.Value then
				table.insert(walls, link.Value)
			end
		end
	end
	return walls
end

-- Doors span eight studs and windows span four. Never mix panel widths.
-- Search on both sides of the hit panel so any panel can be targeted.
function WallPath.openingWalls(folder, primary, previous, target, isWindow)
	if not folder or typeof(primary) ~= "Instance" or not primary:IsA("Model")
		or primary.Parent ~= folder or primary.Name ~= "Wooden Tall Wall" then
		return nil
	end
	local plank = primary:FindFirstChildWhichIsA("BasePart", true)
	if not plank then return nil end
	local width = primary:GetAttribute("WallLength") or 4
	if width ~= 2 and width ~= 4 then return nil end
	local count = (if isWindow then 4 else 8) / width
	local origin = primary:GetBoundingBox().Position
	local slots = {}
	for _, wall in ipairs(folder:GetChildren()) do
		if wall:IsA("Model") and wall.Name == "Wooden Tall Wall"
			and (wall:GetAttribute("WallLength") or 4) == width
			and (not wall:GetAttribute("HasWindow") or (isWindow and table.find(previous, wall)))
			and (not wall:GetAttribute("HasDoor") or (not isWindow and table.find(previous, wall))) then
			local part = wall:FindFirstChildWhichIsA("BasePart", true)
			if part and math.abs(part.CFrame.RightVector:Dot(plank.CFrame.RightVector)) > 0.99 then
				local delta = plank.CFrame:VectorToObjectSpace(wall:GetBoundingBox().Position - origin)
				local index = math.round(delta.X / width)
				if math.abs(index) < count and (index ~= 0 or wall == primary)
					and math.abs(delta.X - index * width) < 0.1
					and math.abs(delta.Y) < 0.1 and math.abs(delta.Z) < 0.1 then
					slots[index] = wall
				end
			end
		end
	end
	local best, bestCenter, bestDistance = nil, nil, math.huge
	for first = 1 - count, 0 do
		local walls = {}
		for index = first, first + count - 1 do
			if not slots[index] then break end
			table.insert(walls, slots[index])
		end
		if #walls == count then
			local center = (walls[1]:GetBoundingBox().Position + walls[count]:GetBoundingBox().Position) / 2
			local distance = (center - (target or origin)).Magnitude
			if distance < bestDistance then
				best, bestCenter, bestDistance = walls, center, distance
			end
		end
	end
	return best, bestCenter
end

function WallPath.overlap(a, b)
	local delta = b.Center - a.Center
	local along = math.abs(delta:Dot(a.Axis))
	if math.abs(a.Axis:Dot(b.Axis)) > 0.99 then
		return math.abs(delta:Dot(a.Axis:Cross(Vector3.yAxis))) < 0.1
			and along < (a.Length + b.Length) / 2 - 0.01
	end
	-- Grid axes are perpendicular here. An endpoint may meet another wall,
	-- but two interiors cannot occupy the same intersection.
	return along < a.Length / 2 - 0.01 and math.abs(delta:Dot(b.Axis)) < b.Length / 2 - 0.01
end

function WallPath.build(frame, width, before, after, turns, floorAt, folder, moving, baseY)
	before, after = before or 0, after or 0
	turns = turns or {}
	if type(turns) ~= "table" then return nil end
	local axis = frame.RightVector
	axis = Vector3.new(math.round(axis.X), 0, math.round(axis.Z))
	local main = {Center = frame.Position + axis * (after - before), Axis = axis,
		Length = width + 2 * (before + after)}
	local path = {Runs = {main}, Tips = {}, Sections = {}, Length = main.Length}
	for _, side in ipairs({-1, 1}) do
		local key = if side < 0 then "Before" else "After"
		local steps = turns[key] or ""
		if type(steps) ~= "string" or #steps > 64 or steps:find("[^LRS]") then return nil end
		path.Length += #steps * 2
		if path.Length > 128 then return nil end
		local direction = axis * side
		local point = frame.Position + direction * (width / 2)
		local yaw = if side < 0 then math.pi else 0
		local function extend(cells, corner)
			if corner then
				table.insert(path.Runs, {Center = point + direction * cells, Axis = direction,
					Length = cells * 2, Yaw = yaw})
			end
			-- Pair extension cells independently of the starter panel's width.
			for i = 1, cells, 2 do
				local length = if i == cells then 2 else 4
				table.insert(path.Sections, {Center = point + direction * (length / 2),
					Length = length, Yaw = if corner then yaw else 0})
				point += direction * length
			end
		end
		extend(if side < 0 then before else after, false)
		if steps:sub(1, 1) == "S" then return nil end
		for turn, straight in steps:gmatch("([LR])(S*)") do
			local sign = if turn == "L" then 1 else -1
			direction = Vector3.yAxis:Cross(direction) * sign
			yaw += sign * math.pi / 2
			extend(1 + #straight, true)
		end
		path.Tips[key] = {Point = point, Direction = direction}
	end
	for i, run in ipairs(path.Runs) do
		for distance = -run.Length / 2, run.Length / 2 do
			if not floorAt(run.Center + run.Axis * distance) then
				return path, "Keep the wall on unlocked grid lines."
			end
		end
		for j = 1, i - 1 do
			if WallPath.overlap(run, path.Runs[j]) then
				return path, "The wall would overlap itself."
			end
		end
	end
	local topY = baseY + 2 * (frame.Position.Y - baseY)
	for _, other in ipairs(if folder then folder:GetChildren() else {}) do
		if other == moving or not other:IsA("Model") then continue end
		if other.Name ~= "Wooden Tall Wall" and other.Name ~= "Wooden Short Wall" then continue end
		local bounds, size = other:GetBoundingBox()
		if bounds.Y + size.Y / 2 <= baseY + 0.01 or bounds.Y - size.Y / 2 >= topY - 0.01 then continue end
		-- Measure the built plank, including one-cell ends and hidden opening panels.
		local plank = other:FindFirstChildWhichIsA("BasePart", true)
		if not plank then continue end
		local existing = {Center = plank.Position, Axis = plank.CFrame.RightVector, Length = plank.Size.X}
		for _, run in ipairs(path.Runs) do
			if WallPath.overlap(run, existing) then
				return path, "There is already a wall on that line."
			end
		end
	end
	return path
end

return WallPath
