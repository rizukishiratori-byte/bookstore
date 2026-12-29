local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Navigation = {}
Navigation.__index = Navigation
Navigation.groundGroup = "BookstoreGround"
Navigation.routeGroup = "BookstoreRouteChecks"

-- Curb cartons are non-colliding until signed. Query their bases separately
-- so staff also see them below the normal floor-trim clearance.
local cartonParams = OverlapParams.new()
cartonParams.FilterType = Enum.RaycastFilterType.Include
local hasCartons = false
local function refreshCartons()
	local bases = CollectionService:GetTagged("StaffCartonObstacle")
	cartonParams.FilterDescendantsInstances = bases
	hasCartons = #bases > 0
end
CollectionService:GetInstanceAddedSignal("StaffCartonObstacle"):Connect(refreshCartons)
CollectionService:GetInstanceRemovedSignal("StaffCartonObstacle"):Connect(refreshCartons)
refreshCartons()

local streetNames = { MainRoad = true, MainRoadSidewalk = true }
local unlocks = { Square1 = 0, Square3 = 1, Square2 = 2, Square4 = 3 }
local directions = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
-- Leave steering room on both sides of a two-stud build cell.
Navigation.bodyWidth = 1.2
local bodyHeight = 5.2
local targetBodyHeight = 5
local doorApproach = 2.55
local doorUsers = setmetatable({}, { __mode = "k" })
local escapeDirections = {
	Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis,
	(Vector3.xAxis + Vector3.zAxis).Unit,
	(Vector3.xAxis - Vector3.zAxis).Unit,
	(-Vector3.xAxis + Vector3.zAxis).Unit,
	(-Vector3.xAxis - Vector3.zAxis).Unit,
}

local function flat(point, y)
	return Vector3.new(point.X, y, point.Z)
end

local function measureHeight(character, root)
	local bottom, top = math.huge, -math.huge
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			local center = root.CFrame:PointToObjectSpace(part.Position)
			bottom = math.min(bottom, center.Y - part.Size.Y / 2)
			top = math.max(top, center.Y + part.Size.Y / 2)
		end
	end
	return top - bottom
end

function Navigation.fitBody(character, root)
	local height = measureHeight(character, root)
	if height <= 0 then return end
	local scale = math.clamp(targetBodyHeight / height, 0.5, 2)
	if math.abs(scale - 1) > 0.01 then
		character:ScaleTo(character:GetScale() * scale)
	end
end

-- Customers and staff share the opening, including opposite directions.
local function enterDoor(nav, door)
	local group = doorUsers[door]
	-- A close callback can yield. Let it finish before starting a new group.
	while group and group.closing and nav.active() and door.Parent do
		task.wait()
		group = doorUsers[door]
	end
	if not nav.active() or not door.Parent then return nil end
	if not group then
		group = {count = 0, initiallyOpen = door:GetAttribute("Open") == true}
		doorUsers[door] = group
		door:SetAttribute("CustomerUsingDoor", true)
	end
	group.count += 1
	return group
end

local function contains(area, point)
	for _, part in ipairs(area) do
		local offset = part.CFrame:PointToObjectSpace(point)
		if math.abs(offset.X) <= part.Size.X / 2 and math.abs(offset.Z) <= part.Size.Z / 2 then
			return true
		end
	end
	return false
end

-- SquareFloor includes extra wall grid cells. Use the original claim boundaries
-- at shared edges, keeping the exterior trim blocked on locked squares too.
function Navigation.staffBounds(plot)
	local bounds = {}
	for name, required in pairs(unlocks) do
		local square = plot:FindFirstChild(name)
		local floor = square and square:FindFirstChild("SquareFloor")
		if floor and required > 0 then
			local center = floor:GetAttribute("BaseBuildFloorPosition") or floor.Position
			local half = (floor:GetAttribute("BaseBuildFloorSize") or floor.Size) / 2
			local low = (center - half):Min(floor.Position - floor.Size / 2)
			local high = (center + half):Max(floor.Position + floor.Size / 2)
			table.insert(bounds, {
				required = required, center = (low + high) / 2,
				half = (high - low) / 2 + Vector3.one * (Navigation.bodyWidth / 2),
			})
		end
	end
	return bounds
end

function Navigation.staffPathAllowed(bounds, progress, a, b)
	-- Test the whole segment against each padded rectangle, including diagonal shortcuts.
	local midpoint, delta = (a + b) / 2, (b - a) / 2
	local dx, dz = math.abs(delta.X), math.abs(delta.Z)
	for _, region in ipairs(bounds) do
		if progress >= region.required then continue end
		local offset, half = midpoint - region.center, region.half
		if math.abs(offset.X) <= half.X + dx and math.abs(offset.Z) <= half.Z + dz
			and math.abs(offset.X * delta.Z - offset.Z * delta.X) <= half.X * dz + half.Z * dx then
			return false
		end
	end
	return true
end

function Navigation.new(plot, character, humanoid, root, active)

	local self = setmetatable({}, Navigation)
	self.plot = plot
	if character:GetAttribute("StaffOwnerId") then self.staffRegions = Navigation.staffBounds(plot) end
	self.character = character
	self.humanoid = humanoid
	self.root = root
	local measuredHeight = measureHeight(character, root)
	self.bodyHeight = math.clamp(measuredHeight + 0.25, 4.5, bodyHeight)
	self.active = active
	self.origin = plot.Parent:GetAttribute("LandOrigin")
	self.y = self.origin.Y
	local sign = plot:GetAttribute("PlotXSign")
	self.frontCenterZ = plot:GetAttribute("PlotCenterZ")
	self.frontHalfDepth = plot:GetAttribute("PlotDepth") / 2
	self.streets = {}
	self.pathEnds = {}
	for _, part in ipairs(plot.Parent:GetChildren()) do
		if not part:IsA("BasePart") then continue end
		if part.Name == "StreetRoad" and part.Material == Enum.Material.Cobblestone then
			-- Only the two cross streets touching this plot on its side of the main road.
			local gap = math.abs(part.Position.Z - self.frontCenterZ) - part.Size.Z / 2
			if (part.Position.X - self.origin.X) * sign <= 0 or math.abs(gap - self.frontHalfDepth) > 0.5 then continue end
			local x = part.Position.X + sign * (part.Size.X / 2 - 2)
			table.insert(self.pathEnds, Vector3.new(x, self.y, part.Position.Z))
		elseif not streetNames[part.Name] then
			continue
		end
		part.CollisionGroup = Navigation.groundGroup
		table.insert(self.streets, part)
	end
	self.params = OverlapParams.new()
	-- Plan around walls and furniture even though they cannot push the rig.
	self.params.CollisionGroup = Navigation.routeGroup
	self.params.FilterDescendantsInstances = {character}
	self.params.FilterType = Enum.RaycastFilterType.Exclude
	self.params.RespectCanCollide = true
	self.params.MaxParts = 1

	-- The plot's road-facing coordinates also position deliveries and mailboxes.
	local threshold = self.origin + Vector3.new(plot:GetAttribute("PlotGateFrontX"), 0, plot:GetAttribute("PlotGateCenterZ"))
	self.outside = threshold - Vector3.xAxis * sign * 6
	self.inside = threshold + Vector3.xAxis * sign * 3
	return self
end

function Navigation:floors()
	local floors = {}
	local progress = self.plot:GetAttribute("Land1SpaceProgress") or 0
	for name, required in pairs(unlocks) do
		local square = self.plot:FindFirstChild(name)
		local floor = square and square:FindFirstChild("SquareFloor")
		if floor and progress >= required then
			floor.CollisionGroup = Navigation.groundGroup
			table.insert(floors, floor)
		end
	end
	return floors
end

function Navigation:position()
	return flat(self.root.Position, self.y)
end

function Navigation:face(point)
	local root = self.root
	local direction = Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z)
	if direction.Magnitude < 0.01 then return end
	self.humanoid:Move(Vector3.zero)
	local pivotOffset = root.CFrame:ToObjectSpace(self.character:GetPivot())
	self.character:PivotTo(CFrame.lookAt(root.Position, root.Position + direction) * pivotOffset)
	root.AssemblyAngularVelocity = Vector3.zero
end

-- The road sits slightly below the sidewalk and shop floors. Only use
-- Land1's actual supporting parts, never furniture or another avatar.
function Navigation:groundAt(point)
	local highest
	for _, part in ipairs(self.groundParts) do
		if part.Parent and part.CanCollide then
			local localPoint = part.CFrame:PointToObjectSpace(point)
			if math.abs(localPoint.X) <= part.Size.X / 2 and math.abs(localPoint.Z) <= part.Size.Z / 2 then
				local top = part.Position.Y + part.Size.Y / 2
				highest = math.max(highest or top, top)
			end
		end
	end
	return highest
end

function Navigation:placeOnGround(point, facing, allowSeatPart)
	local ground = self:groundAt(point)
	if not ground or (self.humanoid.SeatPart and not allowSeatPart)
		or self.root.Anchored or not self:clear(point, point) then
		return false
	end
	local root = self.root
	local position = flat(point, ground + self.standingHeight + 0.15)
	local direction = flat(facing, 0)
	if direction.Magnitude < 0.01 then direction = Vector3.zAxis end
	-- Position the root explicitly. Avatar pivots vary between bundles.
	local pivotOffset = root.CFrame:ToObjectSpace(self.character:GetPivot())
	self.character:PivotTo(CFrame.lookAt(position, position + direction) * pivotOffset)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	self.lastSafe = point
	return true
end

function Navigation:checkHeight()
	local humanoid, root = self.humanoid, self.root
	if self.dismounting or humanoid.Sit or humanoid.SeatPart or root.Anchored then return end
	local point = self:position()
	local ground = self:groundAt(point)
	local feetY = root.Position.Y - self.standingHeight
	if feetY < (ground or self.y) - 0.5 then
		humanoid:Move(Vector3.zero)
		if self:placeOnGround(point, root.CFrame.LookVector)
			or self:placeOnGround(self.lastSafe, root.CFrame.LookVector) then
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end
	elseif ground and math.abs(feetY - ground) < 0.3 and humanoid.FloorMaterial ~= Enum.Material.Air then
		self.lastSafe = point
	end
end

-- Sweep the full walking corridor, including both ends. Low furniture and
-- seats count as obstacles even when a Humanoid could step up onto them.
function Navigation.cartonsClear(a, b)
	if not hasCartons then return true end
	local delta = b - a
	local center = (a + b) / 2 + Vector3.yAxis * 1.5
	local frame = if delta.Magnitude < 0.001 then CFrame.new(center) else CFrame.lookAt(center, center + delta)
	-- Include the road below the sidewalk and the stopping tolerance on both sides.
	local width = Navigation.bodyWidth + 0.6
	local bounds = Vector3.new(width, 5, delta.Magnitude + width)
	for _, cartonBase in ipairs(Workspace:GetPartBoundsInBox(frame, bounds, cartonParams)) do
		if cartonBase.Anchored and not cartonBase.Parent:GetAttribute("CarryHome") then return false end
	end
	return true
end

function Navigation:clear(a, b, crossingDoor, steppingAway, ignoredDoor)
	if self.staffRegions and not Navigation.staffPathAllowed(self.staffRegions,
		self.plot:GetAttribute("Land1SpaceProgress") or 0, a, b) then return false end
	local delta = b - a
	local width = self.bodyWidth
	local height = self.bodyHeight
	local length = delta.Magnitude + width
	-- Allow the raised wooden sill only during an open-door crossing.
	-- Ordinary routes clear the 0.15-stud tatami trim.
	local base = if crossingDoor then 0.4 else 0.16
	local center = (a + b) / 2 + Vector3.yAxis * (base + height / 2)
	-- When crowded at the counter, the rear half of the starting footprint
	-- can already touch the cashier. Keep the full width and front clearance.
	if steppingAway and delta.Magnitude > 0.001 then
		center += delta.Unit * (width / 4)
		length -= width / 2
	end
	local frame = if delta.Magnitude < 0.001 then CFrame.new(center) else CFrame.lookAt(center, center + delta)
	local size = Vector3.new(width, height, length)
	local params = self.params
	if ignoredDoor then
		params = OverlapParams.new()
		params.CollisionGroup = Navigation.routeGroup
		params.FilterDescendantsInstances = {self.character, ignoredDoor}
		params.RespectCanCollide = true
		params.MaxParts = 1
	end
	if #Workspace:GetPartBoundsInBox(frame, size, params) > 0 then return false end
	return not self.staffRegions or Navigation.cartonsClear(a, b)
end

function Navigation:canWalk(area, a, b, ignoredDoor)
	if not contains(area, b) or not self:clear(a, b, false, false, ignoredDoor) then return false end
	local steps = math.ceil((b - a).Magnitude)
	for i = 1, steps - 1 do
		if not contains(area, a:Lerp(b, i / steps)) then return false end
	end
	return true
end

-- Each sliding door has two distinct openings separated by a fixed stile.
-- A crossing is a deliberate action, never a walk through a closed panel.
local function getDoorCrossingPoints(door, side, direction, y)
	local slideDistance = tonumber(door:GetAttribute("WindowSlideDistance"))
	if not slideDistance or slideDistance <= 0 then
		return nil
	end
	local frame = door:GetPivot()
	local center = flat(frame.Position - frame.RightVector * side * (slideDistance / 4), y)
	local normal = frame.LookVector * doorApproach
	if direction >= 0 then
		return center - normal, center + normal
	end
	return center + normal, center - normal
end

function Navigation:doorLinks(area)
	local links, entrances = {}, {}
	local furniture = self.plot:FindFirstChild("PlacedFurniture")
	if not furniture or area == self.streets then return links, entrances end
	for _, door in ipairs(furniture:GetChildren()) do
		if door.Name ~= "Wooden Door" or not door:FindFirstChild("OpenForCustomer") then continue end
		local slideDistance = tonumber(door:GetAttribute("WindowSlideDistance"))
		if not slideDistance or slideDistance <= 0 then continue end
		local frame = door:GetPivot()
		-- One panel slides across half the doorway, so the opening center is
		-- one quarter of the full slide distance away from the door center.
		local offset = slideDistance / 4
		local openSide = tonumber(door:GetAttribute("OpenSide"))
		local sides = if door:GetAttribute("Open") and (openSide == -1 or openSide == 1)
			then {openSide} else {-1, 1}
		for _, side in ipairs(sides) do
			local center = flat(frame.Position - frame.RightVector * side * offset, self.y)
			local normal = frame.LookVector * doorApproach
			local a, b = center - normal, center + normal
			if not self:clear(a, a, false, false, door) or not self:clear(b, b, false, false, door) then continue end
			if contains(area, a) and contains(area, b) then
				table.insert(links, { from = a, to = b, door = door, side = side })
				table.insert(links, { from = b, to = a, door = door, side = side })
				-- A storefront can be recessed behind the build boundary.
				-- Follow its outward normal to the sidewalk, checking the
				-- entire strip so a second wall cannot be skipped.
				local sign = self.plot:GetAttribute("PlotXSign")
				if math.abs(frame.LookVector.X) > 0.99 then
					local landing, inside = a, b
					if (a.X - b.X) * sign > 0 then landing, inside = b, a end
					local outside = Vector3.new(self.outside.X, self.y, landing.Z)
					if (landing - outside).Magnitude <= 12 and contains(self.streets, outside)
						and self:clear(landing, outside, false, false, door) then
						table.insert(entrances, {
							outside = outside, landing = landing, inside = inside, door = door, side = side,
						})
					end
				end
			elseif contains(area, a) and contains(self.streets, b) then
				table.insert(entrances, { outside = b, inside = a, door = door, side = side })
			elseif contains(area, b) and contains(self.streets, a) then
				table.insert(entrances, { outside = a, inside = b, door = door, side = side })
			end
		end
	end
	return links, entrances
end

local function nearestDistance(point, goals)
	local distance = math.huge
	for _, goal in ipairs(goals) do
		distance = math.min(distance, (goal - point).Magnitude)
	end
	return distance
end

local function buildRoute(node, goal)
	local route = {}
	if goal then table.insert(route, {point = goal}) end
	while node.parent do
		table.insert(route, 1, node)
		node = node.parent
	end
	if #route == 0 then table.insert(route, {point = node.point}) end
	return route
end

-- Share search time across all NPCs. Short slices let other routes progress
-- even while one character searches a disconnected area.
local searchTime = 0
game:GetService("RunService").Heartbeat:Connect(function()
	searchTime = 0
end)

-- Keep the cheapest A* node at the root. Improved paths push a new node;
-- the old one is discarded when popped.
local function pushNode(heap, node)
	local i = #heap + 1
	while i > 1 do
		local parent = math.floor(i / 2)
		if heap[parent].score <= node.score then break end
		heap[i] = heap[parent]
		i = parent
	end
	heap[i] = node
end

local function popNode(heap)
	local node = heap[1]
	local last = table.remove(heap)
	if #heap == 0 then return node end
	local i = 1
	while i * 2 <= #heap do
		local child = i * 2
		if child < #heap and heap[child + 1].score < heap[child].score then child += 1 end
		if last.score <= heap[child].score then break end
		heap[i] = heap[child]
		i = child
	end
	heap[i] = last
	return node
end

-- Land1 is flat. Search the street or unlocked shop floor in X/Z so no
-- path can use the tops of chairs, cartons, counters, or other plots.
function Navigation:route(area, targets, access)
	if self.pauseForCustomer then return nil end
	while searchTime >= .003 do
		task.wait()
		if not self.active() or self.pauseForCustomer then return nil end
	end
	local tickStart = os.clock()
	local sliceStart = tickStart
	local start = self:position()
	local goals = {}
	for _, target in ipairs(targets) do
		if contains(area, target) and self:clear(target, target) then
			table.insert(goals, target)
		end
	end
	if #goals == 0 and not access then return nil end
	local destinations = if #goals > 0 then goals else {access.center}
	table.sort(goals, function(a, b) return (a - start).Magnitude < (b - start).Magnitude end)
	local links = self:doorLinks(area)
	local step = if area == self.streets then 3 else 1
	-- A second pickup attempt can use a grid aligned to the worker's aisle.
	local origin = if access and access.alignToStart then start else self.origin
	local frontier, costs, visited = {}, {}, {}
	local function offer(point, cost, parent, link)
		if visited[point] or (costs[point] and costs[point] <= cost) then return end
		costs[point] = cost
		pushNode(frontier, {
			point = point, cost = cost, parent = parent, link = link,
			score = cost + nearestDistance(point, destinations),
		})
	end
	offer(start, 0)
	while #frontier > 0 do
		local now = os.clock()
		searchTime += now - tickStart
		tickStart = now
		if searchTime >= .003 or now - sliceStart >= .00075 then
			repeat
				task.wait()
				if not self.active() or self.pauseForCustomer then return nil end
			until searchTime < .003
			tickStart = os.clock()
			sliceStart = tickStart
		end
		local node = popNode(frontier)
		local point = node.point
		if visited[point] or costs[point] ~= node.cost then continue end
		visited[point] = true
		for _, goal in ipairs(goals) do
			-- For large sets of entrance or waiting spots, test distant
			-- shortcuts only at the start. Nearby goals remain reachable.
			if (#goals <= 3 or not node.parent or (point - goal).Magnitude <= step * 4)
				and self:canWalk(area, point, goal) then
				searchTime += os.clock() - tickStart
				return buildRoute(node, goal)
			end
		end
		if access and contains(area, point) and access.canReachFrom(point) then
			searchTime += os.clock() - tickStart
			return buildRoute(node)
		end

		for _, link in ipairs(links) do
			local distance = (point - link.from).Magnitude
			if distance <= 4 and not visited[link.to] and self:canWalk(area, point, link.from, link.door) then
				offer(link.to, node.cost + distance + doorApproach * 2, node, link)
			end
		end
		local relative = (point - origin) / step
		local grid = origin + Vector3.new(math.round(relative.X), 0, math.round(relative.Z)) * step
		-- Near a wall, the diagonal to a rounded neighbor can clip the wall.
		-- Let the rig step straight out first, then join the regular grid.
		if not node.parent and (grid - point).Magnitude > .1 then
			for _, direction in ipairs(directions) do
				local exit = point + direction * step
				if self:canWalk(area, point, exit) then offer(exit, step, node) end
			end
		end
		for _, direction in ipairs(directions) do
			local neighbor = grid + direction * step
			local cost = node.cost + (point - neighbor).Magnitude
			if not visited[neighbor] and (not costs[neighbor] or cost < costs[neighbor])
				and self:canWalk(area, point, neighbor) then
				offer(neighbor, cost, node)
			end
		end
	end
	return nil
end

function Navigation:move(goal, crossingDoor, stopShort, steppingAway, ignoredDoor, interruptible)
	local humanoid = self.humanoid
	local distance = (goal - self:position()).Magnitude
	local deadline = os.clock() + distance / humanoid.WalkSpeed * 2 + 2
	local arrived = false
	local nextCheck = 0
	local blockedAt
	local facingSet = false
	local bestDistance = distance
	local lastProgress = os.clock()
	while self.active() and os.clock() < deadline do
		if interruptible and self.pauseForCustomer then break end
		local point = self:position()
		local delta = goal - point
		local tolerance = stopShort or (if self.staffRegions and not crossingDoor then 0.3 else 0.1)
		if delta.Magnitude <= tolerance then
			arrived = true
			break
		end
		if os.clock() >= nextCheck then
			if not self:clear(point, goal, crossingDoor, steppingAway, ignoredDoor) then
				humanoid:Move(Vector3.zero)
				blockedAt = blockedAt or os.clock()
				if os.clock() - blockedAt >= 1.2 then break end
				task.wait(0.1)
				continue
			end
			blockedAt = nil
			nextCheck = os.clock() + 0.12
		end
		-- Keep a fixed heading for this segment, even if the rig overshoots.
		if not facingSet then
			self:face(goal)
			facingSet = true
			lastProgress = os.clock()
		end
		if delta.Magnitude < bestDistance - 0.05 then
			bestDistance = delta.Magnitude
			lastProgress = os.clock()
		elseif os.clock() - lastProgress > 0.8 then
			break
		end
		local speed = math.min(1, delta.Magnitude * (if self.staffRegions then 0.9 else 1.5))
		humanoid:Move(delta.Unit * speed)
		task.wait()
	end
	if humanoid.Parent then
		humanoid:Move(Vector3.zero)
		if self.staffRegions and self.root.Parent then
			local velocity = self.root.AssemblyLinearVelocity
			self.root.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
		end
	end
	return arrived
end

function Navigation:cross(door, start, goal, side)
	local open = door:FindFirstChild("OpenForCustomer")
	local close = door:FindFirstChild("CloseForCustomer")
	if not open or not close then return false end
	local group = enterDoor(self, door)
	if not group then return false end
	local wasOpen = door:GetAttribute("Open")
	if wasOpen and side then
		local openSide = tonumber(door:GetAttribute("OpenSide"))
		if openSide == -1 or openSide == 1 then
			local direction = (goal - start):Dot(door:GetPivot().LookVector)
			local adjustedStart, adjustedGoal = getDoorCrossingPoints(door, openSide, direction, self.y)
			if adjustedStart and adjustedGoal then
				start, goal = adjustedStart, adjustedGoal
				side = openSide
			end
		end
	end
	local opened = false
	local ok, crossed = pcall(function()
		-- The sliding panel leaves little clearance beside the fixed stile.
		-- Line up with the opening before triggering the slide.
		if not self:move(start, side ~= nil, if side then 0.1 else 0.2, nil, if side then door else nil) then
			return false
		end
		local openDeadline = os.clock() + 4
		repeat
			if not self.active() then return false end
			opened = open:Invoke(self.root, side) == true
			if opened and side and door:GetAttribute("OpenSide") ~= side then
				local openSide = tonumber(door:GetAttribute("OpenSide"))
				if openSide == -1 or openSide == 1 then
					local direction = (goal - start):Dot(door:GetPivot().LookVector)
					local adjustedStart, adjustedGoal = getDoorCrossingPoints(door, openSide, direction, self.y)
					if adjustedStart and adjustedGoal then
						start, goal, side = adjustedStart, adjustedGoal, openSide
						opened = self:move(start, true, 0.1, nil, door)
							and door:GetAttribute("Open") == true
							and tonumber(door:GetAttribute("OpenSide")) == side
					else
						opened = false
					end
				else
					opened = false
				end
			end
			if not opened and os.clock() < openDeadline then task.wait(0.1) end
		until opened or os.clock() >= openDeadline
		if not opened then return false end
		-- Everyone waits for the same sliding panel to clear.
		local remaining = (door:GetAttribute("DoorOpenReadyAt") or 0) - os.clock()
		if remaining > 0 then task.wait(remaining) end
		if not door.Parent or not door:GetAttribute("Open")
			or (side and door:GetAttribute("OpenSide") ~= side) then return false end
		return self:move(goal, side ~= nil, nil, nil, door)
	end)
	local cleanupOk, cleanupError = pcall(function()
		if not door.Parent or not opened or (ok and crossed) or not self.active() then return end
		if (self:position() - start).Magnitude >= 0.5 and not self:move(start, side ~= nil) then
			group.blocked = true
		end
	end)
	if not cleanupOk then group.blocked = true end
	group.count -= 1
	if group.count == 0 then
		group.closing = true
		if not group.initiallyOpen and not group.blocked and door.Parent and close.Parent and door:GetAttribute("Open") then
			local closed, err = pcall(function() close:Invoke() end)
			if not closed then warn("Door close failed:", err) end
		end
		doorUsers[door] = nil
		if door.Parent then door:SetAttribute("CustomerUsingDoor", nil) end
	end
	if not ok then warn("Customer door crossing failed:", crossed) end
	if not cleanupOk then warn("Customer door cleanup failed:", cleanupError) end
	return ok and crossed
end

function Navigation:follow(area, route, stopShort)
	local index = 1
	while index <= #route and self.active() do
		local link = route[index].link
		if link then
			if not self:cross(link.door, link.from, link.to, link.side) then return false end
		else
			-- Skip redundant grid points only along a fully clear corridor.
			local from = self:position()
			while route[index + 1] and not route[index + 1].link
				and self:canWalk(area, from, route[index + 1].point) do
				index += 1
			end
			if not self:move(route[index].point, false, if index == #route then stopShort else .1, nil, nil, true) then return false end
		end
		index += 1
	end
	return index > #route and self.active()
end

function Navigation:stepAway(area)
	local point = self:position()
	if self:clear(point, point) then return end
	for _, direction in ipairs(directions) do
		local target = point + direction * 2
		if contains(area, target) and contains(area, point + direction)
			and self:clear(target, target) and self:clear(point, target, false, true) then
			self:move(target, false, nil, true)
			return
		end
	end
end

function Navigation:recoverFromBlock(area, goals)
	if not self.active() then return false end
	local point = self:position()
	local progress = self.plot:GetAttribute("Land1SpaceProgress") or 0
	local outsideMargin = self.staffRegions and not Navigation.staffPathAllowed(self.staffRegions, progress, point, point)
	-- A blocked destination is not a reason to relocate a stationary employee.
	if self.staffRegions and self:clear(point, point) then return false end
	local facing = Vector3.zero
	local nearestGoalDistance = math.huge
	for _, goal in ipairs(goals) do
		local distance = (goal - point).Magnitude
		if distance < nearestGoalDistance then
			nearestGoalDistance = distance
			facing = goal - point
		end
	end
	for radius = 1, 3 do
		for _, direction in ipairs(escapeDirections) do
			local target = point + direction * radius
			-- If the rig drifted into the margin, every segment starting there
			-- fails. placeOnGround still checks the entire landing footprint.
			if contains(area, target) and (not self.staffRegions or outsideMargin
				or Navigation.staffPathAllowed(self.staffRegions, progress, point, target))
				and self:placeOnGround(target, facing) then
				return true
			end
		end
	end
	return false
end

function Navigation:walk(area, goals, stopShort, access)
	local attempt = 0
	while attempt < 3 do
		if not self.active() then return false end
		-- After an escort, route from the new position without using a retry.
		if self.pauseForCustomer then
			self.pauseForCustomer()
			if not self.active() then return false end
		end
		local route = self:route(area, goals, access)
		if route and self:follow(area, route, stopShort) and not access then return true end
		if not self.active() then return false end
		if self.pauseForCustomer then continue end
		-- An exhausted search from a clear spot won't improve by shifting
		-- the rig sideways. Let the caller choose another destination.
		if not route and (not access or self.staffRegions) and self:clear(self:position(), self:position()) then
			return false
		end
		attempt += 1
		if access then
			-- Check the actual stop position, including the movement tolerance.
			local point = self:position()
			if contains(area, point) and access.canReachFrom(point, true) then return true end
		end
		if attempt < 3 then
			if access then
				self:stepAway(area)
				local point = self:position()
				if not self:clear(point, point) then
					self:recoverFromBlock(area, {access.center})
				end
				task.wait(0.1)
			elseif self:recoverFromBlock(area, goals) then
				task.wait(0.1)
			else
				task.wait(0.6)
			end
		end
	end
	return false
end

-- Only the placement system can establish a seat pairing.
function Navigation.seatTable(model, furniture)
	if not furniture or model.Parent ~= furniture then return nil end
	local expected = if model.Name == "Sitting Cushion" then "Small Table"
		elseif model.Name == "Wooden Chair" then "Square Wooden Table" else nil
	local link = model:FindFirstChild("SnappedSquareWoodenTable")
	local partner = link and link:IsA("ObjectValue") and link.Value
	if expected and partner and partner.Parent == furniture and partner:IsA("Model") and partner.Name == expected then
		return partner
	end
	return nil
end

function Navigation:approachGoals(model)
	local frame, size = model:GetBoundingBox()
	local goals = {}
	local ray = RaycastParams.new()
	ray.RespectCanCollide = true
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.CollisionGroup = Navigation.routeGroup
	ray.FilterDescendantsInstances = {self.character, model}
	local isSeatModel = model.Name == "Wooden Chair" or model.Name == "Sitting Cushion"
	local floors = if isSeatModel then self:floors() else nil
	local function canReachSeat(point)
		local reach = flat(frame.Position, self.y) - point
		return reach.Magnitude <= 5 and contains(floors, point) and self:clear(point, point)
			and not Workspace:Raycast(point + Vector3.yAxis * 2.5, reach, ray)
	end
	local approachClearance = if isSeatModel then self.bodyWidth / 2 + 0.1 else 2.25
	for _, direction in ipairs({ frame.RightVector, -frame.RightVector, frame.LookVector, -frame.LookVector }) do
		local extent = (math.abs(direction:Dot(frame.RightVector)) * size.X
			+ math.abs(direction:Dot(frame.LookVector)) * size.Z) / 2
		local goal = flat(frame.Position + direction * (extent + approachClearance), self.y)
		if not isSeatModel then
			local near = flat(frame.Position + direction * (extent + 1), self.y)
			local eye = near + Vector3.yAxis * 2.5
			if not Workspace:Raycast(eye, -direction, ray) then table.insert(goals, near) end
		end
		local eye = goal + Vector3.yAxis * 2.5
		if (isSeatModel and canReachSeat(goal)) or (not isSeatModel and not Workspace:Raycast(eye, -direction * 2.3, ray)) then
			table.insert(goals, goal)
		end
	end
	if isSeatModel then
		for _, direction in ipairs(escapeDirections) do
			local extent = (math.abs(direction:Dot(frame.RightVector)) * size.X
				+ math.abs(direction:Dot(frame.LookVector)) * size.Z) / 2
			local bodySupport = self.bodyWidth / 2 * (math.abs(direction.X) + math.abs(direction.Z))
			local goal = flat(frame.Position + direction * (extent + bodySupport + 0.1), self.y)
			if canReachSeat(goal) then
				local duplicate = false
				for _, existingGoal in ipairs(goals) do
					if (existingGoal - goal).Magnitude < 0.1 then
						duplicate = true
						break
					end
				end
				if not duplicate then
					table.insert(goals, goal)
				end
			end
		end
	end
	if isSeatModel then
		local pairedTable = Navigation.seatTable(model, self.plot:FindFirstChild("PlacedFurniture"))
		if pairedTable then
			local tableFrame, tableSize = pairedTable:GetBoundingBox()
			local towardChair = flat(frame.Position - tableFrame.Position, 0)
			if towardChair.Magnitude > 0.01 then
				towardChair = towardChair.Unit
				local side = Vector3.new(-towardChair.Z, 0, towardChair.X)
				local function bodySupport(direction)
					return self.bodyWidth / 2 * (math.abs(direction.X) + math.abs(direction.Z)) + 0.1
				end
				local function tableSupport(direction)
					return math.abs(tableFrame.RightVector:Dot(direction)) * tableSize.X / 2
						+ math.abs(tableFrame.LookVector:Dot(direction)) * tableSize.Z / 2
				end
				for _, sideSign in ipairs({-1, 1}) do
					local goal = tableFrame.Position
						+ towardChair * (tableSupport(towardChair) + bodySupport(towardChair))
						+ side * sideSign * (tableSupport(side) + bodySupport(side))
					goal = flat(goal, self.y)
					if canReachSeat(goal) then table.insert(goals, goal) end
					-- A wall behind the seat can cut through the standing space
					-- at the corner. Try both a narrow aisle and a wider turn,
					-- stepping along the aisle past the end of the wall.
					local corner = flat(tableFrame.Position + towardChair * tableSupport(towardChair)
						+ side * sideSign * tableSupport(side), self.y)
					for _, clearance in ipairs({bodySupport(side), self.bodyWidth / math.sqrt(2) + 0.15}) do
						local aisle = corner + side * sideSign * clearance
						for _, offset in ipairs({0, 0.5, -0.5, -1}) do
							local point = aisle + towardChair * offset
							if canReachSeat(point) then
								table.insert(goals, point)
								break
							end
						end
					end
				end
			end
		end
	end
	return goals, frame
end

-- Search beside or behind the reserved seat, on its own edge of the table.
local function seatAccessFor(nav, model, matchedTable, seat, floors)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not matchedTable or Navigation.seatTable(model, furniture) ~= matchedTable then return nil end
	local top = matchedTable:FindFirstChild("TableTop")
	if not top or not seat or not seat:IsDescendantOf(model) then return nil end
	local frame, size = top.CFrame, top.Size
	local relative = frame:PointToObjectSpace(seat.Position)
	local alongX = math.abs(relative.X) > math.abs(relative.Z)
	local outward = if alongX then Vector3.xAxis * math.sign(relative.X) else Vector3.zAxis * math.sign(relative.Z)
	local edge = (if alongX then size.X else size.Z) / 2
	local center = flat(seat.Position, nav.y)
	local function canReachFrom(point)
		local offset = frame:PointToObjectSpace(point)
		local depth = offset:Dot(outward)
		local lateral = math.abs(if alongX then offset.Z else offset.X)
		-- Allow the movement stopping tolerance at aisle corners.
		if depth < edge or lateral > depth + 0.15 or (point - center).Magnitude > 3.1 then return false end
		return contains(floors, point) and nav:clear(point, point)
	end
	return {center = center, canReachFrom = canReachFrom}
end

function Navigation:approach(model, matchedTable, seat)
	if not model or not model:IsDescendantOf(self.plot) then return false end
	local floors = self:floors()
	local access = seatAccessFor(self, model, matchedTable, seat, floors)
	if not access then return false end
	if not self:walk(floors, {}, nil, access) or not self.active() then return false end
	local current = seatAccessFor(self, model, matchedTable, seat, self:floors())
	return current ~= nil and current.canReachFrom(self:position())
end

function Navigation:enterSeat(seat)
	local root, humanoid = self.root, self.humanoid
	if root.Anchored or humanoid.SeatPart or seat.Disabled or seat.Occupant then return false end
	humanoid:Move(Vector3.zero)
	-- Move the root first so a chair against a wall needs no walkable
	-- standing space of its own. Sit creates the final seated weld.
	local offset = root.CFrame:ToObjectSpace(self.character:GetPivot())
	local above = seat.CFrame * CFrame.new(0, (seat.Size.Y + root.Size.Y) / 2 + 0.5, 0)
	self.character:PivotTo(above * offset)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
	seat:Sit(humanoid)
	return true
end

function Navigation:shelfFront(shelf, clearance)
	if not shelf or not shelf:IsDescendantOf(self.plot) then return nil end
	local frame, size = shelf:GetBoundingBox()
	local front = flat(frame.RightVector, 0).Unit
	local target = flat(frame.Position + front * (size.X / 2 + (clearance or 2.25)), self.y)
	local floors = self:floors()
	local near = flat(frame.Position + front * (size.X / 2 + 1), self.y)
	-- A second shelf across a narrow aisle can put the usual target beyond it.
	if not self:canWalk(floors, near, target) then target = near end
	return target, frame
end

function Navigation:walkToWorkSpot(home)
	local floors = self:floors()
	if self:walk(floors, {home}) then return true end
	if not self.active() then return false end
	local alternatives = {}
	for _, direction in ipairs(escapeDirections) do
		table.insert(alternatives, home + direction * 2)
	end
	return self:walk(floors, alternatives)
end

function Navigation:shelfAlternatives(shelf, floors, spaceFree, staff)
	local board = shelf:FindFirstChild("Shelf1")
	if not board then return {} end
	local alternatives = {}
	local side = math.clamp(board.Size.Z / 2 - 0.75, 0, 2)
	local offsets = {0, side, -side}
	-- Staff sharing a narrow aisle can work from the far end of a wide shelf.
	if staff and board.Size.Z / 2 > side + .5 then
		table.insert(offsets, board.Size.Z / 2)
		table.insert(offsets, -board.Size.Z / 2)
	end
	for _, offset in ipairs(offsets) do
		local front = flat(board.Position + board.CFrame.LookVector * offset
			+ board.CFrame.RightVector * (board.Size.X / 2 + 1), self.y)
		for _, distance in ipairs(if staff then {0, .5, 1, 1.5, 2} else {0, 1, 2}) do
			local spot = front + board.CFrame.RightVector * distance
			if (not spaceFree or spaceFree(spot)) and self:canWalk(floors, front, spot) then table.insert(alternatives, spot) end
		end
	end
	return alternatives
end

function Navigation:approachShelfFront(shelf, clearance, spaceFree, reserve)
	local target, frame = self:shelfFront(shelf, clearance)
	if not target then return false end
	local floors = self:floors()
	local function approach(points)
		if not reserve then return self:walk(floors, points) end
		local route = self:route(floors, points)
		-- Route searches can yield, so claim the final spot before walking.
		if not route or not reserve(route[#route].point) then return false end
		return self:follow(floors, route)
	end
	if (spaceFree and not spaceFree(target)) or not approach({target}) then
		if not self.active() or not shelf:IsDescendantOf(self.plot) then return false end
		local alternatives = self:shelfAlternatives(shelf, floors, spaceFree, reserve ~= nil)
		if #alternatives == 0 or not approach(alternatives) then return false end
	end
	if not shelf:IsDescendantOf(self.plot) then return false end
	self:face(frame.Position)
	return true
end

function Navigation:dismount(seat, chair, approach, facing)
	local humanoid = self.humanoid
	local wasDisabled = seat.Disabled
	self.dismounting = true
	seat.Disabled = true
	humanoid.Sit = false
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	local deadline = os.clock() + 0.5
	-- A SeatWeld can outlast the Seated state. Never move the rig while
	-- it is still attached to a chair, or remove a new occupant's weld.
	while self.active() do
		local weld = seat:FindFirstChild("SeatWeld")
		local attached = weld and weld:IsA("Weld") and weld.Part1 and weld.Part1:IsDescendantOf(self.character)
		local assembly = self.root.AssemblyRootPart
		if not attached and not humanoid.SeatPart and assembly and not assembly.Anchored then break end
		if os.clock() >= deadline then
			if attached then weld:Destroy() end
			humanoid.Sit = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			break
		end
		humanoid.Sit = false
		task.wait()
	end
	if not self.active() then
		if seat.Parent then seat.Disabled = wasDisabled end
		self.dismounting = false
		return
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	self.dismounting = false
	humanoid:ChangeState(Enum.HumanoidStateType.Running)
	-- If every landing stays blocked, restore the seat and let the visit
	-- continue from the current position so normal cleanup can run.
	local landingDeadline = os.clock() + 10
	while self.active() and os.clock() < landingDeadline do
		local current = self:position()
		local options = { approach }
		if chair.Parent then
			for _, point in ipairs(self:approachGoals(chair)) do
				table.insert(options, point)
			end
		end
		-- A crowd may have pushed the shopper clear of the original aisle.
		table.insert(options, current)
		-- Search beyond the chair's immediate footprint when other shoppers block
		-- the original approach points.
		for radius = 2, 12, 2 do
			for _, direction in ipairs(escapeDirections) do
				table.insert(options, current + direction * radius)
			end
		end
		local chairFrame, chairSize
		if chair.Parent then chairFrame, chairSize = chair:GetBoundingBox() end
		local floors = self:floors()
		for _, point in ipairs(options) do
			local distance = (point - current).Magnitude
			local outsideChair = true
			if chairFrame then
				local localPoint = chairFrame:PointToObjectSpace(point)
				outsideChair = math.abs(localPoint.X) > chairSize.X / 2 + self.bodyWidth / 2
					or math.abs(localPoint.Z) > chairSize.Z / 2 + self.bodyWidth / 2
			end
			if contains(floors, point) and distance <= 12 and outsideChair
				and self:placeOnGround(point, facing, true) then
				self.root:SetNetworkOwner(nil)
				humanoid:ChangeState(Enum.HumanoidStateType.Running)
				if seat.Parent then seat.Disabled = wasDisabled end
				return
			end
		end
		task.wait(0.25)
	end
	if seat.Parent then seat.Disabled = wasDisabled end
end

-- Both customers and staff use the same R15 movement track and fade times.
function Navigation.bindWalk(humanoid, staffNav)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local walkAnimation = Instance.new("Animation")
	walkAnimation.AnimationId = "rbxassetid://507777826"
	local walkTrack = animator:LoadAnimation(walkAnimation)
	walkAnimation:Destroy()
	walkTrack.Priority = Enum.AnimationPriority.Movement
	walkTrack.Looped = true
	local function update(speed)
		if speed > 0.1 and not humanoid.SeatPart then
			if not walkTrack.IsPlaying then walkTrack:Play(0.15) end
		elseif walkTrack.IsPlaying then
			walkTrack:Stop(0.15)
		end
	end
	if staffNav then
		-- A movement request can remain active while the rig is stationary.
		task.spawn(function()
			local previous = staffNav:position()
			while staffNav.active() do
				local elapsed = task.wait(0.1)
				if not staffNav.active() then break end
				local point = staffNav:position()
				local speed = (point - previous).Magnitude / elapsed
				update(if humanoid.MoveDirection.Magnitude > 0 and speed > 0.4 then speed else 0)
				previous = point
			end
			if walkTrack.IsPlaying then walkTrack:Stop(0.15) end
		end)
	else
		humanoid.Running:Connect(update)
	end
	return animator, walkTrack
end

function Navigation:orderedPathEnds(from)
	local ends = table.clone(self.pathEnds)
	table.sort(ends, function(a, b) return (a - from).Magnitude < (b - from).Magnitude end)
	return ends
end

function Navigation:spawn(isTutorial, staffFolder)
	local spawnPoint
	for _, endpoint in ipairs(self:orderedPathEnds(self.outside)) do
		local candidates = {}
		for _, offset in ipairs({0, 2.5, -2.5, 5, -5}) do
			local point = endpoint + Vector3.zAxis * offset
			if contains(self.streets, point) and self:clear(point, point) then
				table.insert(candidates, point)
			end
		end
		if #candidates > 0 then
			spawnPoint = if isTutorial then candidates[1] else candidates[math.random(#candidates)]
			break
		end
	end
	if not spawnPoint then return false end
	self.groundParts = table.clone(self.streets)
	for _, floor in ipairs(self:floors()) do table.insert(self.groundParts, floor) end
	-- Recalculate the minimum R15 hip height after scaling the friend rig.
	local halfRoot = self.root.Size.Y / 2
	local height = halfRoot + self.humanoid.HipHeight
	for _, name in ipairs({ "LeftFoot", "RightFoot" }) do
		local foot = self.character:FindFirstChild(name)
		if foot then
			height = math.max(height, self.root.Position.Y - foot.Position.Y + foot.Size.Y / 2)
		end
	end
	self.humanoid.HipHeight = height - halfRoot
	self.standingHeight = height
	if not self:placeOnGround(spawnPoint, Vector3.xAxis * -self.plot:GetAttribute("PlotXSign")) then return false end
	self.character.Parent = staffFolder or Workspace
	self.root:SetNetworkOwner(nil)
	task.spawn(function()
		while self.active() do
			self:checkHeight()
			task.wait(0.1)
		end
	end)
	return true
end

function Navigation:useEntrance(entering)
	local floors = self:floors()
	local _, entrances = self:doorLinks(floors)
	local area = if entering then self.streets else floors
	if self.staffRegions then
		local point = self:position()
		if not self:clear(point, point) then
			self:recoverFromBlock(area, {if entering then self.inside else self.outside})
		end
	end
	-- Prefer less crowded entrances without queuing at a shared door.
	local position = self:position()
	for _, entrance in ipairs(entrances) do
		local group = doorUsers[entrance.door]
		entrance.waiting = if group then group.count else 0
		entrance.used = not entering and entrance.door == self.entryDoor and entrance.side == self.entrySide
		local approach = if entering then entrance.outside else entrance.inside
		entrance.distance = (position - approach).Magnitude
	end
	table.sort(entrances, function(a, b)
		if a.waiting ~= b.waiting then return a.waiting < b.waiting end
		if a.used ~= b.used then return not a.used end
		return a.distance < b.distance
	end)
	-- Prefer a player-built storefront door over an open stretch of sidewalk.
	for _, entrance in ipairs(entrances) do
		local landing = entrance.landing or entrance.outside
		local from = if entering then landing else entrance.inside
		local to = if entering then entrance.inside else landing
		local approach = if entering then entrance.outside else entrance.inside
		-- Join the shared crossing only when near the doorway.
		local stopShort = self.bodyWidth
		if self:walk(area, { approach }, stopShort) and self:cross(entrance.door, from, to, entrance.side) then
			if not entering and entrance.landing and not self:move(entrance.outside) then
				self.pendingStreet = entrance.outside
				if contains(self.streets, self:position()) then
					self.pendingStreet = nil
					self.inShop = false
					return true
				end
				continue
			end
			self.inShop = entering
			self.pendingStreet = nil
			if entering then
				self.entryDoor = entrance.door
				self.entrySide = entrance.side
			end
			return true
		end
	end
	-- Find clear crossings along the unlocked frontage, even if the usual
	-- entry point is occupied by a delivery or player-built wall.
	local goals, crossings = {}, {}
	local function addCrossing(z)
		local outside = Vector3.new(self.outside.X, self.y, z)
		local inside = Vector3.new(self.inside.X, self.y, z)
		if not contains(floors, inside) or not contains(self.streets, outside)
			or not self:clear(outside, inside) then return end
		local from = if entering then outside else inside
		crossings[from] = if entering then inside else outside
		table.insert(goals, from)
	end
	addCrossing(self.inside.Z)
	for _, floor in ipairs(floors) do
		local half = floor.Size.Z / 2
		for offset = -half + 2, half - 2, 3 do
			addCrossing(floor.Position.Z + offset)
		end
	end
	for _ = 1, 3 do
		if #goals == 0 or not self.active() then break end
		local route = self:route(area, goals)
		if not route then break end
		local from = route[#route].point
		if self:follow(area, route) and self:move(crossings[from]) then
			self.inShop = entering
			self.pendingStreet = nil
			return true
		end
		table.remove(goals, table.find(goals, from))
	end
	return false
end

function Navigation:onStreet()
	return contains(self.streets, self:position())
end

function Navigation:atExit()
	local point = self:position()
	-- Delivery trips need the curb beside the staff member's own plot.
	return contains(self.streets, point) and not contains(self:floors(), point)
		and (not self.staffRegions or math.abs(point.Z - self.frontCenterZ) <= self.frontHalfDepth + 0.5)
end

function Navigation:leave()
	if self:atExit() then return true end
	local floors = self:floors()
	if not self.inShop and not contains(floors, self:position()) then return false end
	self:stepAway(floors)
	self:useEntrance(false)
	return self:atExit()
end

-- Work trips still use leave() to reach the curb. Only final departures walk to the boundary.
function Navigation:depart()
	if not self:onStreet() then
		self:leave()
		if not self:onStreet() then return false end
	end
	local point = self:position()
	if not self:clear(point, point) then
		self:stepAway(self.streets)
		if not self.active() then return false end
	end
	-- Search both street ends together. A blocked center point should not
	-- strand customers when the same road still has clear spawn lanes.
	local goals = {}
	for _, endpoint in ipairs(self:orderedPathEnds(self:position())) do
		for _, offset in ipairs({0, 2.5, -2.5, 5, -5}) do
			local point = endpoint + Vector3.zAxis * offset
			if contains(self.streets, point) and self:clear(point, point) then
				table.insert(goals, point)
				break
			end
		end
	end
	if #goals == 0 or not self.active() then return false end
	return self:walk(self.streets, goals, .5)
end

return Navigation
