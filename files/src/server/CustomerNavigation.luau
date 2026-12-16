local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Navigation = {}
Navigation.__index = Navigation

local streetNames = {
	MainRoad = true, MainRoadSidewalk = true, StreetRoad = true,
	TunnelFloor = true, TunnelSidewalk = true,
}
local unlocks = { Square1 = 0, Square3 = 1, Square2 = 2, Square4 = 3 }
local directions = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
local bodyWidth = 3
local bodyHeight = 5.2
local targetBodyHeight = 5
local doorApproach = 2.55
local activeCrossings = setmetatable({}, { __mode = "k" })
local doorQueues = setmetatable({}, { __mode = "k" })
local customerOpenedDoors = setmetatable({}, { __mode = "k" })
local playerCharacters = setmetatable({}, { __mode = "k" })
local customerNavigations = setmetatable({}, { __mode = "k" })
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

local function getNavigationExclusions(character, plot, additionalInstance)
	local exclusions = {character}
	for _, playerCharacter in pairs(playerCharacters) do
		table.insert(exclusions, playerCharacter)
	end
	for customerCharacter, navigation in pairs(customerNavigations) do
		if customerCharacter ~= character and customerCharacter.Parent and navigation.plot == plot
			and navigation.active() then
			table.insert(exclusions, customerCharacter)
		end
	end
	if additionalInstance then
		table.insert(exclusions, additionalInstance)
	end
	return exclusions
end

local function trackPlayerCharacter(player)
	local function setCharacter(character)
		playerCharacters[player] = character
	end
	if player.Character then
		setCharacter(player.Character)
	end
	player.CharacterAdded:Connect(setCharacter)
	player.CharacterRemoving:Connect(function(character)
		if playerCharacters[player] == character then
			playerCharacters[player] = nil
		end
	end)
end

Players.PlayerAdded:Connect(trackPlayerCharacter)
Players.PlayerRemoving:Connect(function(player)
	playerCharacters[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	trackPlayerCharacter(player)
end

local function measureBody(character, root)
	local width, bottom, top = 0, math.huge, -math.huge
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			local center = root.CFrame:PointToObjectSpace(part.Position)
			width = math.max(width, math.abs(center.X) * 2 + part.Size.X, math.abs(center.Z) * 2 + part.Size.Z)
			bottom = math.min(bottom, center.Y - part.Size.Y / 2)
			top = math.max(top, center.Y + part.Size.Y / 2)
		end
	end
	return width, top - bottom
end

function Navigation.fitBody(character, root)
	local _, height = measureBody(character, root)
	if height <= 0 then return end
	local scale = math.clamp(targetBodyHeight / height, 0.5, 2)
	if math.abs(scale - 1) > 0.01 then
		character:ScaleTo(character:GetScale() * scale)
	end
end

local function releaseDoor(door, ticket, ownsLock)
	if ownsLock and door.Parent then
		door:SetAttribute("CustomerUsingDoor", nil)
	end
	local queue = doorQueues[door]
	if not queue then return end
	local index = table.find(queue, ticket)
	if index then table.remove(queue, index) end
	if #queue == 0 then doorQueues[door] = nil end
end

local function hasWaitingDoorCustomer(door, ticket)
	local queue = doorQueues[door]
	local index = queue and table.find(queue, ticket)
	return index ~= nil and index < #queue
end

local function acquireDoor(navigation, door)
	local queue = doorQueues[door]
	if not queue then
		queue = {}
		doorQueues[door] = queue
	end
	local ticket = {}
	table.insert(queue, ticket)
	while navigation.active() and door.Parent and queue[1] ~= ticket do
		task.wait(0.1)
	end
	if not navigation.active() or not door.Parent then
		releaseDoor(door, ticket, false)
		return nil
	end
	while door:GetAttribute("CustomerUsingDoor") and navigation.active() and door.Parent do
		task.wait(0.1)
	end
	if not navigation.active() or not door.Parent then
		releaseDoor(door, ticket, false)
		return nil
	end
	door:SetAttribute("CustomerUsingDoor", true)
	return ticket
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

function Navigation.new(plot, character, humanoid, root, active)
	local side = plot:FindFirstChild("InteractivePlotSideGate", true)

	local self = setmetatable({}, Navigation)
	self.plot = plot
	self.character = character
	self.humanoid = humanoid
	self.root = root
	local measuredWidth, measuredHeight = measureBody(character, root)
	self.bodyWidth = math.clamp(measuredWidth + 0.25, 1.5, bodyWidth)
	self.bodyHeight = math.clamp(measuredHeight + 0.25, 4.5, bodyHeight)
	self.active = active
	customerNavigations[character] = self
	self.origin = plot.Parent:GetAttribute("LandOrigin")
	self.y = self.origin.Y
	self.streets = {}
	for _, part in ipairs(plot.Parent:GetChildren()) do
		if part:IsA("BasePart") and streetNames[part.Name] then
			table.insert(self.streets, part)
		end
	end
	self.params = OverlapParams.new()
	self.params.FilterType = Enum.RaycastFilterType.Exclude
	self.params.RespectCanCollide = true
	self.params.MaxParts = 1

	local sign = plot:GetAttribute("PlotXSign")
	-- The plot's road-facing coordinates also position deliveries and mailboxes.
	local threshold = self.origin + Vector3.new(plot:GetAttribute("PlotGateFrontX"), 0, plot:GetAttribute("PlotGateCenterZ"))
	self.outside = threshold - Vector3.xAxis * sign * 6
	self.inside = threshold + Vector3.xAxis * sign * 3
	local sideThreshold = side and side:GetAttribute("Threshold")
	local sideExit = side and side:GetAttribute("ExitPosition")
	if typeof(sideThreshold) == "Vector3" and typeof(sideExit) == "Vector3" then
		self.side = side
		self.sideInside = sideThreshold + Vector3.zAxis * sign * 6.5
		self.exit = flat(sideExit, self.y)
		self.outward = (self.exit - flat(sideThreshold, self.y)).Unit
	else
		self.side = nil
		self.sideInside = self.inside
		self.exit = self.outside
		self.outward = -Vector3.xAxis * sign
	end
	return self
end

function Navigation:floors()
	local floors = {}
	local progress = self.plot:GetAttribute("Land1SpaceProgress") or 0
	for name, required in pairs(unlocks) do
		local square = self.plot:FindFirstChild(name)
		local floor = square and square:FindFirstChild("SquareFloor")
		if floor and progress >= required then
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
function Navigation:clear(a, b, crossingDoor, steppingAway, ignoredDoor)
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
		params.RespectCanCollide = true
		params.MaxParts = 1
	end
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = getNavigationExclusions(self.character, self.plot, ignoredDoor)
	return #Workspace:GetPartBoundsInBox(frame, size, params) == 0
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

-- Land1 is flat. Search the street or unlocked shop floor in X/Z so no
-- path can use the tops of chairs, cartons, counters, or other plots.
function Navigation:route(area, targets)
	local start = self:position()
	local goals = {}
	for _, target in ipairs(targets) do
		if contains(area, target) and self:clear(target, target) then
			table.insert(goals, target)
		end
	end
	if #goals == 0 then return nil end
	table.sort(goals, function(a, b) return (a - start).Magnitude < (b - start).Magnitude end)
	local links = self:doorLinks(area)
	local step = if area == self.streets then 3 else 1
	local frontier, costs, visited = {}, {}, {}
	local function offer(point, cost, parent, link)
		if visited[point] or (costs[point] and costs[point] <= cost) then return end
		costs[point] = cost
		frontier[point] = {
			point = point, parent = parent, link = link,
			score = cost + nearestDistance(point, goals),
		}
	end
	offer(start, 0)
	local expanded = 0
	while next(frontier) do
		expanded += 1
		if expanded % 80 == 0 then
			task.wait()
			if not self.active() then return nil end
		end
		local node
		for _, candidate in pairs(frontier) do
			if not node or candidate.score < node.score then node = candidate end
		end
		local point = node.point
		frontier[point] = nil
		visited[point] = true
		for _, goal in ipairs(goals) do
			if self:canWalk(area, point, goal) then
				local route = { { point = goal } }
				while node.parent do
					table.insert(route, 1, node)
					node = node.parent
				end
				return route
			end
		end

		for _, link in ipairs(links) do
			local distance = (point - link.from).Magnitude
			if distance <= 4 and not visited[link.to] and self:canWalk(area, point, link.from, link.door) then
				offer(link.to, costs[point] + distance + doorApproach * 2, node, link)
			end
		end
		local relative = (point - self.origin) / step
		local grid = self.origin + Vector3.new(math.round(relative.X), 0, math.round(relative.Z)) * step
		for _, direction in ipairs(directions) do
			local neighbor = grid + direction * step
			if not visited[neighbor] and self:canWalk(area, point, neighbor) then
				offer(neighbor, costs[point] + (point - neighbor).Magnitude, node)
			end
		end
	end
	return nil
end

function Navigation:move(goal, crossingDoor, stopShort, steppingAway, ignoredDoor)
	local humanoid = self.humanoid
	local distance = (goal - self:position()).Magnitude
	local deadline = os.clock() + distance / humanoid.WalkSpeed * 2 + 2
	local arrived = false
	local nextCheck = 0
	local blockedAt
	while self.active() and os.clock() < deadline do
		local point = self:position()
		local delta = goal - point
		if delta.Magnitude <= (stopShort or 0.2) then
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
		humanoid:Move(delta.Unit * math.min(1, delta.Magnitude * 1.5))
		task.wait()
	end
	if humanoid.Parent then humanoid:Move(Vector3.zero) end
	return arrived
end

function Navigation:cross(door, start, goal, side)
	local open = door:FindFirstChild("OpenForCustomer")
	local close = door:FindFirstChild("CloseForCustomer")
	if not open or not close then return false end
	local ticket = acquireDoor(self, door)
	if not ticket then return false end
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
		if not wasOpen then
			customerOpenedDoors[door] = true
		end
		task.wait(if side then 0.75 else 0.5)
		if side and door:GetAttribute("OpenSide") ~= side then return false end
		return self:move(goal, side ~= nil, nil, nil, door)
	end)
	local cleanupOk, cleanupError = pcall(function()
		if door.Parent then
			-- Back out before closing if another shopper blocked the far side.
			local safeToClose = not opened or crossed == true or not self.active() or (self:position() - start).Magnitude < 0.5
			if not safeToClose then
				safeToClose = self:move(start, side ~= nil)
			end
			if opened and customerOpenedDoors[door] and not hasWaitingDoorCustomer(door, ticket)
				and safeToClose and close.Parent then
				close:Invoke()
				customerOpenedDoors[door] = nil
				task.wait(if side then 0.75 else 0.5)
			end
		end
	end)
	releaseDoor(door, ticket, true)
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
			if not self:move(route[index].point, false, if index == #route then stopShort else nil) then return false end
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

function Navigation:walk(area, goals, stopShort)
	for attempt = 1, 3 do
		if not self.active() then return false end
		local route = self:route(area, goals)
		if route and self:follow(area, route, stopShort) then return true end
		if attempt < 3 then task.wait(0.6) end
	end
	return false
end

function Navigation:approachGoals(model)
	local frame, size = model:GetBoundingBox()
	local goals = {}
	local ray = RaycastParams.new()
	ray.RespectCanCollide = true
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = getNavigationExclusions(self.character, model)
	for _, direction in ipairs({ frame.RightVector, -frame.RightVector, frame.LookVector, -frame.LookVector }) do
		local extent = (math.abs(direction:Dot(frame.RightVector)) * size.X
			+ math.abs(direction:Dot(frame.LookVector)) * size.Z) / 2
		local goal = flat(frame.Position + direction * (extent + 2.25), self.y)
		local eye = goal + Vector3.yAxis * 2.5
		if not Workspace:Raycast(eye, -direction * 2.3, ray) then
			table.insert(goals, goal)
		end
	end
	return goals, frame
end

function Navigation:approach(model)
	if not model or not model:IsDescendantOf(self.plot) then return false end
	local goals, frame = self:approachGoals(model)
	return self:walk(self:floors(), goals) and model:IsDescendantOf(self.plot)
		and (model:GetBoundingBox().Position - frame.Position).Magnitude < 0.5
end

function Navigation:approachShelfFront(shelf)
	if not shelf or not shelf:IsDescendantOf(self.plot) then return false end
	local frame, size = shelf:GetBoundingBox()
	local front = flat(frame.RightVector, 0).Unit
	local target = flat(frame.Position + front * (size.X / 2 + 2.25), self.y)
	if not self:walk(self:floors(), {target}) or not shelf:IsDescendantOf(self.plot) then
		return false
	end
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
	while self.active() do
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

function Navigation:spawn(isTutorial)
	local sign = self.plot:GetAttribute("PlotXSign")
	local spawnZ = if self.side
		then 2 * self.plot:GetAttribute("PlotCenterZ") - self.exit.Z
		else self.exit.Z
	local candidates = {}
	for offset = 0, 20, 4 do
		local point = Vector3.new(self.exit.X - offset * sign, self.y, spawnZ)
		if contains(self.streets, point) and self:clear(point, point) then
			table.insert(candidates, point)
		end
	end
	if #candidates == 0 then return false end
	local spawnPoint = if isTutorial then candidates[1] else candidates[math.random(#candidates)]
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
	local towardRoad = Vector3.new(self.outside.X - spawnPoint.X, 0, 0)
	if not self:placeOnGround(spawnPoint, towardRoad) then return false end
	self.character.Parent = Workspace
	self.root:SetNetworkOwner(nil)
	task.spawn(function()
		while self.active() do
			self:checkHeight()
			task.wait(0.1)
		end
	end)
	return true
end

function Navigation:sideGateUnlocked()
	return self.side ~= nil and self.side.Parent ~= nil
		and (tonumber(self.plot:GetAttribute("OwnerUserId")) or 0) ~= 0
		and (tonumber(self.plot:GetAttribute("Land1SpaceProgress")) or 0) >= 2
end

function Navigation:useSideGate(entering)
	if not self:sideGateUnlocked() then return false end
	local from = if entering then self.exit else self.sideInside
	local to = if entering then self.sideInside else self.exit
	local area = if entering then self.streets else self:floors()
	if not self:walk(area, {from}, 0.5) or not self:cross(self.side, from, to) then
		return false
	end
	self.inShop = entering
	return true
end

function Navigation:useEntrance(entering)
	if not entering and self:sideGateUnlocked() and self:useSideGate(false) then
		return true
	end
	local floors = self:floors()
	local _, entrances = self:doorLinks(floors)
	local area = if entering then self.streets else floors
	local orderedEntrances = entrances
	if not entering and self.entryDoor then
		orderedEntrances = {}
		for _, entrance in ipairs(entrances) do
			if entrance.door ~= self.entryDoor or entrance.side ~= self.entrySide then
				table.insert(orderedEntrances, entrance)
			end
		end
		for _, entrance in ipairs(entrances) do
			if entrance.door == self.entryDoor and entrance.side == self.entrySide then
				table.insert(orderedEntrances, entrance)
			end
		end
	end
	-- Prefer a player-built storefront door over an open stretch of sidewalk.
	for _, entrance in ipairs(orderedEntrances) do
		local landing = entrance.landing or entrance.outside
		local from = if entering then landing else entrance.inside
		local to = if entering then entrance.inside else landing
		local approach = if entering then entrance.outside else entrance.inside
		-- Reserve the final approach as well as the opening. Two customers
		-- travelling in opposite directions must not stand in each other's way.
		local stopShort = 5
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
	local function available(z)
		for customer, otherZ in pairs(activeCrossings) do
			local separation = (self.bodyWidth + (customer.bodyWidth or bodyWidth)) / 2 + 1
			if customer.plot == self.plot and customer.active() and math.abs(z - otherZ) < separation then
				return false
			end
		end
		return true
	end
	local function addCrossing(z)
		if not available(z) then return end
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
		if available(from.Z) then
			activeCrossings[self] = from.Z
			local crossed = self:follow(area, route) and self:move(crossings[from])
			activeCrossings[self] = nil
			if crossed then
				self.inShop = entering
				self.pendingStreet = nil
				return true
			end
		end
		table.remove(goals, table.find(goals, from))
	end
	return false
end

function Navigation:atExit()
	local point = self:position()
	local offset = point - self.exit
	local depth = offset:Dot(self.outward)
	if depth < -0.75 or depth > 3.5 or (offset - self.outward * depth).Magnitude > 2.25 then
		return false
	end
	local ground = self:groundAt(point)
	return contains(self.streets, point) and ground ~= nil and not self.humanoid.SeatPart
		and math.abs(self.root.Position.Y - self.standingHeight - ground) < 0.75
end

function Navigation:leave()
	if self:atExit() then return true end
	local floors = self:floors()
	local point = self:position()
	if contains(self.streets, point) and not contains(floors, point) then
		self.inShop = false
		return self:walk(self.streets, { self.exit }, 0.5)
	end
	if contains(floors, point) then
		self.inShop = true
	elseif not self.inShop then
		return false
	end
	if self.inShop then self:stepAway(self:floors()) end
	if self.inShop and self:useEntrance(false) and contains(self.streets, self:position()) then
		self.inShop = false
		return self:walk(self.streets, { self.exit }, 0.5)
	end
	return false
end

return Navigation
