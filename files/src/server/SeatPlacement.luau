local tables = {["Wooden Chair"] = "Square Wooden Table", ["Sitting Cushion"] = "Small Table"}
local seats = {["Square Wooden Table"] = "Wooden Chair", ["Small Table"] = "Sitting Cushion"}
local tableTypes = {["Square Wooden Table"] = true, ["Small Table"] = true,
	["Computer Table"] = true, ["Checkout Counter"] = true}

local MAX_SNAP_DISTANCE = 2

local function bounds(model)
	local frame, size = model:GetBoundingBox()
	if model.Name == "Sitting Cushion" then size = Vector3.new(2, size.Y, 2) end
	return frame, size
end

local function extent(frame, size, axis)
	return (math.abs(frame.RightVector:Dot(axis)) * size.X + math.abs(frame.LookVector:Dot(axis)) * size.Z) / 2
end

local function gap(frame, size, other, otherSize, axis)
	return math.abs((other.Position - frame.Position):Dot(axis))
		- extent(frame, size, axis) - extent(other, otherSize, axis)
end

-- Use the same side order for saved chairs and new placement candidates.
local function edgeAxes(frame)
	return {frame.RightVector, -frame.RightVector, frame.LookVector, -frame.LookVector}
end

local function chairEdge(partner, chair)
	local top = partner:FindFirstChild("TableTop")
	local board = chair:FindFirstChild("Wooden Seat")
	local frame = if top and top:IsA("BasePart") then top.CFrame else partner:GetBoundingBox()
	local position = if board and board:IsA("BasePart") then board.Position else chair:GetBoundingBox().Position
	local best, distance = 1, -math.huge
	for index, axis in ipairs(edgeAxes(frame)) do
		local d = (position - frame.Position):Dot(axis)
		if d > distance then best, distance = index, d end
	end
	return best
end

local function occupied(children, ignore, frame, size, types)
	for _, model in ipairs(children) do
		if model == ignore or not types[model.Name] or not model:IsA("Model") then continue end
		local other, otherSize = bounds(model)
		-- Vertical contact counts for tables so one cannot sit on another's top.
		local verticalGap = math.abs(frame.Y - other.Y) - (size.Y + otherSize.Y) / 2
		if verticalGap >= (if types == tableTypes then 0.02 else -0.02) then continue end
		-- Test both rectangles' axes so touching edges and corners remain legal.
		if gap(frame, size, other, otherSize, frame.RightVector) < -0.02
			and gap(frame, size, other, otherSize, frame.LookVector) < -0.02
			and gap(frame, size, other, otherSize, other.RightVector) < -0.02
			and gap(frame, size, other, otherSize, other.LookVector) < -0.02 then
			return true
		end
	end
	return false
end

-- Check the requested and snapped footprints before changing either model.
return function(folder, name, moving, requested, target, size, reference, floorY, originX, originZ, source, savedPartner)
	local counterpart = tables[name] or seats[name]
	if not folder then return nil, false end
	local children = folder:GetChildren()
	if tableTypes[name] and occupied(children, moving, target, size, tableTypes) then
		return nil, true, "A table already occupies that spot."
	end
	if not counterpart then return nil, false end
	local isSeat = tables[name] ~= nil
	-- Each seat reserves only its own edge of the matching table.
	local paired = {}
	local reservedEdges = {}
	for _, seat in ipairs(children) do
		if seat == moving or not tables[seat.Name] then continue end
		local link = seat:FindFirstChild("SnappedSquareWoodenTable")
		local partner = link and link:IsA("ObjectValue") and link.Value
		if partner and partner ~= moving and partner.Parent == folder and partner.Name == tables[seat.Name] then
			paired[seat] = true
			if isSeat and seat.Name == name then
				local edges = reservedEdges[partner] or {}
				edges[chairEdge(partner, seat)] = true
				reservedEdges[partner] = edges
			else
				paired[partner] = true
			end
		end
	end
	local closest, distance = nil, math.huge
	local edgeCenter, edgeNormal
	local board = name == "Wooden Chair" and source and source:FindFirstChild("Wooden Seat")
	local depth = if board then board.Size.Z else size.Z
	for _, model in ipairs(children) do
		if savedPartner and model ~= savedPartner then continue end
		if model.Name ~= counterpart or paired[model] or not model:IsA("Model") then continue end
		local frame, otherSize = bounds(model)
		if isSeat then
			-- A 4-stud edge spans two seat cells. Measure the approach
			-- perpendicular to the edge so either cell can snap to its middle.
			local top = model:FindFirstChild("TableTop")
			if top and top:IsA("BasePart") then frame, otherSize = top.CFrame, top.Size end
			local offset = requested - frame.Position
			local reserved = reservedEdges[model]
			for index, axis in ipairs(edgeAxes(frame)) do
				if reserved and reserved[index] then continue end
				local tangent = Vector3.new(-axis.Z, 0, axis.X)
				-- A taken side must not pull the preview around a corner.
				if offset:Dot(axis) + 0.001 < math.abs(offset:Dot(tangent)) then continue end
				local radius = extent(frame, otherSize, axis) + depth / 2
				-- Include a chair whose side touches the tabletop corner.
				local lateralLimit = extent(frame, otherSize, tangent) + size.X / 2
				if math.abs(offset:Dot(tangent)) > lateralLimit + 0.001 then continue end
				if math.abs(offset:Dot(axis) - radius) > MAX_SNAP_DISTANCE + 0.001 then continue end
				local center = frame.Position + axis * radius
				local d = Vector2.new(center.X - requested.X, center.Z - requested.Z).Magnitude
				if d < distance then
					closest, distance, edgeCenter, edgeNormal = model, d, center, axis
				end
			end
			continue
		end
		local gapX = math.max(0, gap(frame, otherSize, target, size, frame.RightVector))
		local gapZ = math.max(0, gap(frame, otherSize, target, size, frame.LookVector))
		if Vector2.new(gapX, gapZ).Magnitude > MAX_SNAP_DISTANCE then continue end
		local delta = requested - frame.Position
		local d = Vector2.new(delta.X, delta.Z).Magnitude
		if d < distance then closest, distance = model, d end
	end
	local function unsnapped()
		return nil, isSeat and occupied(children, moving, target, size, tables)
	end
	if not closest then return unsnapped() end
	local frame, otherSize = bounds(closest)
	if edgeCenter then
		-- Position the visible seat directly in the tabletop's local axes.
		-- The model pivot and bounding box need not coincide with the seat.
		local relative = if board then source:GetBoundingBox():ToObjectSpace(board.CFrame) else CFrame.identity
		local center = Vector3.new(edgeCenter.X, floorY + size.Y / 2 + relative.Y, edgeCenter.Z)
		local placed = CFrame.lookAt(center, center - edgeNormal) * relative:Inverse()
		if occupied(children, moving, placed, size, tables) then return unsnapped() end
		local rotation = placed.Rotation * reference:Inverse()
		return {Other = closest, Original = frame, Target = placed, Seat = placed,
			Yaw = math.atan2(-rotation.LookVector.X, -rotation.LookVector.Z), Facing = -edgeNormal}, false
	end

	local offset = requested - frame.Position
	local direction, nearest = nil, math.huge
	for _, side in ipairs({frame.RightVector, -frame.RightVector, frame.LookVector, -frame.LookVector}) do
		local axis = Vector3.new(side.X, 0, side.Z).Unit
		local d = (Vector3.new(offset.X, 0, offset.Z) - axis * extent(frame, otherSize, axis)).Magnitude
		if d < nearest then direction, nearest = axis, d end
	end
	-- Placing the table second uses the existing seat as the anchor.
	local facing = direction
	local base = CFrame.Angles(0, -(tonumber(closest:GetAttribute("PlacedRotationY")) or 0), 0) * frame.Rotation
	local forward = base.LookVector
	local chair = closest
	local seat = chair and chair:FindFirstChild("ChairSeat")
	if seat and seat:IsA("Seat") then
		forward = base:VectorToWorldSpace(chair:GetBoundingBox():VectorToObjectSpace(seat.CFrame.LookVector))
	end
	local yaw = math.atan2(-facing.X, -facing.Z) - math.atan2(-forward.X, -forward.Z)
	local seatRotation = CFrame.Angles(0, yaw, 0) * base
	local rotation = target.Rotation
	local spacing = extent(rotation, size, direction) + extent(seatRotation, otherSize, direction)
	local anchor = frame.Position
	local center = anchor + direction * spacing
	for _, origin in ipairs({target.Position, requested}) do
		if Vector2.new(center.X - origin.X, center.Z - origin.Z).Magnitude > MAX_SNAP_DISTANCE then
			return unsnapped()
		end
	end
	local placed = CFrame.new(center.X, floorY + size.Y / 2, center.Z) * rotation
	local seatFrame = CFrame.new(anchor.X, floorY + otherSize.Y / 2, anchor.Z) * seatRotation
	if occupied(children, moving, placed, size, tableTypes) then
		-- The requested footprint was clear. Don't let a nearby seat pull
		-- the table into its neighbor and invalidate an edge-to-edge placement.
		return unsnapped()
	end
	local blocked = occupied(children, closest, seatFrame, otherSize, tables)
	return {Other = closest, Original = frame, Target = placed, Seat = seatFrame, Yaw = yaw, Facing = facing}, blocked
end
