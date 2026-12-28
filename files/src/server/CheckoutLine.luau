local Cashier = require(script.Parent:WaitForChild("Cashier"))
local CheckoutLine = {}
local capacity = 6 -- Includes the customer at the register.
local queueSpacing = 3
local lines = {}
local helpSpots = {}

local function counters(furniture, includeFull)
	local available = {}
	for _, counter in ipairs(furniture:GetChildren()) do
		if counter.Name ~= "Checkout Counter" or not counter:IsA("Model") then continue end
		local top = counter:FindFirstChild("CounterTop")
		if not top or not top:IsA("BasePart") then continue end
		local line = lines[top]
		local count = if line then #line.entries else 0
		if includeFull or count < capacity then
			table.insert(available, {top = top, count = count, staffed = Cashier.atCounter(top) ~= nil})
		end
	end
	return available
end

function CheckoutLine.available(furniture)
	return #counters(furniture) > 0
end

function CheckoutLine.cashierActivity(character)
	local top = Cashier.register(character)
	if not top then return "Waiting for register" end
	if Cashier.atCounter(top) ~= character then return "Going to register" end
	local line = lines[top]
	return if line and line.serving then "Processing payment" else "At register"
end

function CheckoutLine.canAssist(top, assistFirst)
	local line = lines[top]
	-- Never leave a customer already being served. Payment-first cashiers
	-- also stay for customers who are walking up to the register.
	return not line or (assistFirst and not line.serving)
end

function CheckoutLine.leave(visit)
	helpSpots[visit] = nil
	local line = visit.checkoutLine
	if not line then return end
	visit.checkoutLine = nil
	if line.serving == visit then line.serving = nil end
	local index = table.find(line.entries, visit)
	if index then
		table.remove(line.entries, index)
		table.remove(line.slots)
	end
	if #line.entries == 0 then lines[line.top] = nil end
end

local function clearOfLines(furniture, point)
	for _, spot in pairs(helpSpots) do
		if spot.furniture == furniture and (spot.point - point).Magnitude < 2.9 then return false end
	end
	for top, line in pairs(lines) do
		if top.Parent and top.Parent.Parent == furniture then
			for _, slot in ipairs(line.slots) do
				if (slot - point).Magnitude < 2.9 then return false end
			end
		end
	end
	return true
end

-- Keep the whole front aisle free even before the first paying customer arrives.
-- Use counter-local coordinates so a neighboring rotated queue is protected too.
local function helpSpotFree(furniture, point, choices)
	if not clearOfLines(furniture, point) then return false end
	for _, choice in ipairs(choices) do
		local top = choice.top
		if not top.Parent or top.Parent.Parent ~= furniture then continue end
		local offset = top.CFrame:PointToObjectSpace(point)
		local monitor = top.Parent:FindFirstChild("MonitorScreen") or top
		local paymentX = top.CFrame:PointToObjectSpace(monitor.Position).X
		local tailX = paymentX + (capacity - 1) * queueSpacing
		local frontEdge = offset.Z - top.Size.Z / 2
		if offset.X >= -top.Size.X / 2 - 2 * queueSpacing and offset.X <= tailX + queueSpacing
			and frontEdge >= 1.5 - queueSpacing and frontEdge <= 2 + queueSpacing then
			return false
		end
	end
	return true
end

function CheckoutLine.approachForHelp(visit, nav, furniture)
	local choices = counters(furniture, true)
	local origin = nav:position()
	table.sort(choices, function(a, b)
		if a.staffed ~= b.staffed then return a.staffed end
		return (a.top.Position - origin).Magnitude < (b.top.Position - origin).Magnitude
	end)
	local floors = nav:floors()
	for _, choice in ipairs(choices) do
		local top = choice.top
		local frame = top.CFrame
		local center = Vector3.new(top.Position.X, nav.y, top.Position.Z)
		local function valid()
			return nav.active() and not visit.released and top.Parent and top.Parent.Parent == furniture
				and furniture.Parent == nav.plot and top.CFrame == frame
		end
		local candidates = {}
		for _, side in ipairs({1, -1}) do
			local edge = center + frame.RightVector * side * (top.Size.X / 2 + 1.6)
			for _, depth in ipairs({0, 1.5, 3}) do
				local point = edge + frame.LookVector * depth
				if helpSpotFree(furniture, point, choices) then table.insert(candidates, point) end
			end
		end
		while #candidates > 0 do
			local route = nav:route(floors, candidates)
			if not valid() then return end
			if not route then break end
			local point = route[#route].point
			table.remove(candidates, table.find(candidates, point))
			if not helpSpotFree(furniture, point, choices) then continue end
			helpSpots[visit] = {point = point, furniture = furniture}
			if nav:follow(floors, route) and valid() then
				nav:face(center)
				return valid
			end
			helpSpots[visit] = nil
			if not valid() then return end
		end
	end
end

-- Project the device onto the customer side, including rotated counters.
local function counterPoint(top, device, y, distance)
	local frame = top.CFrame
	local x = frame:PointToObjectSpace(device.Position).X
	local point = frame:PointToWorldSpace(Vector3.new(x, 0, top.Size.Z / 2 + distance))
	return Vector3.new(point.X, y, point.Z)
end

-- Keep the register reserved until the paying customer clears the monitor.
function CheckoutLine.pickup(visit, nav)
	local line = visit.checkoutLine
	if not line or line.serving ~= visit or not nav.active() then return end
	local top = line.top
	local belt = top.Parent and top.Parent:FindFirstChild("CheckoutBelt")
	if not belt or top.CFrame ~= line.frame then return end
	local floors = nav:floors()
	local distance = top.CFrame:PointToObjectSpace(line.slots[1]).Z - top.Size.Z / 2
	local target = counterPoint(top, belt, nav.y, distance)
	if nav:walk(floors, {target}, 0.25) and nav.active() and belt.Parent and top.CFrame == line.frame then
		if (nav:position() - target).Magnitude > 0.6 then return false end
		nav:face(belt.Position)
		return true
	end
end

local function nextSlots(nav, top, line)
	local right = top.CFrame.RightVector
	local tail = line and line.slots[#line.slots]
	local options = {}
	if not tail then
		local monitor = top.Parent:FindFirstChild("MonitorScreen") or top
		for _, distance in ipairs({2, 1.5}) do
			table.insert(options, counterPoint(top, monitor, nav.y, distance))
		end
	else
		-- Queue parallel to the counter, extending right from the monitor away from pickup.
		local previous = line.slots[#line.slots - 1]
		local direction = if previous then (tail - previous).Unit else right
		local side = direction:Cross(Vector3.yAxis)
		for _, step in ipairs({direction, side, -side}) do
			table.insert(options, tail + step * queueSpacing)
		end
	end
	return options, tail
end

local function reserve(visit, nav, furniture, tried)
	local choices = counters(furniture)
	local position = nav:position()
	table.sort(choices, function(a, b)
		if not visit.tutorial and a.staffed ~= b.staffed then return a.staffed end
		if a.count ~= b.count then return a.count < b.count end
		return (a.top.Position - position).Magnitude < (b.top.Position - position).Magnitude
	end)
	local floors = nav:floors()
	for _, choice in ipairs(choices) do
		local top = choice.top
		if tried[top] or not top.Parent or top.Parent.Parent ~= furniture then continue end
		local line = lines[top]
		if line and (#line.entries >= capacity or line.frame ~= top.CFrame) then continue end
		local frame = top.CFrame
		local options, tail = nextSlots(nav, top, line)
		local candidates = {}
		for _, point in ipairs(options) do
			if clearOfLines(furniture, point) and nav:canWalk(floors, tail or point, point) then
				table.insert(candidates, point)
				if tail and point == options[1] then break end
			end
		end
		if #candidates > 0 then
			-- Search once for any reachable slot instead of exhausting the
			-- whole floor for each blocked option.
			local route = nav:route(floors, candidates)
			if not nav.active() or visit.released then return nil end
			-- A route search can yield. Reserve only if the same slot is still free.
			if not top.Parent or top.Parent.Parent ~= furniture or top.CFrame ~= frame
				or lines[top] ~= line or (line and line.slots[#line.slots] ~= tail) then
				return nil, "retry"
			end
			if not route then continue end
			local point = route[#route].point
			if not clearOfLines(furniture, point) then return nil, "retry" end
			if not line then
				line = {top = top, frame = frame, entries = {}, slots = {}}
				lines[top] = line
			end
			if #line.entries >= capacity then break end
			table.insert(line.entries, visit)
			table.insert(line.slots, point)
			visit.checkoutLine = line
			return line, route
		end
	end
	return nil
end

local function advance(visit, nav, furniture, line, route)
	local top = line.top
	local reached
	while nav.active() and visit.checkoutLine == line and top.Parent
		and top.Parent.Parent == furniture and top.CFrame == line.frame do
		local index = table.find(line.entries, visit)
		if not index then return nil end
		local target = line.slots[index]
		if reached ~= target or (nav:position() - target).Magnitude > 0.8 then
			local arrived = route and route[#route].point == target and nav:follow(nav:floors(), route, 0.35)
			route = nil
			if not arrived and line.entries[index] == visit then
				arrived = nav:walk(nav:floors(), {target}, 0.35)
			end
			if line.entries[index] ~= visit then continue end
			if not arrived or not top.Parent then return nil end
			reached = target
			local monitor = top.Parent:FindFirstChild("MonitorScreen") or top
			nav:face(line.slots[index - 1] or monitor.Position)
		end
		if index == 1 then
			line.serving = visit
			return top
		end
		task.wait(0.15)
	end
	return nil
end

function CheckoutLine.join(visit, nav, furniture)
	local tried = {}
	while nav.active() and not visit.released do
		nav:stepAway(nav:floors())
		local line, route = reserve(visit, nav, furniture, tried)
		if route == "retry" then continue end
		if not line then return nil end
		local top = advance(visit, nav, furniture, line, route)
		if top then return top end
		-- A counter can move or an aisle can close after a route was found.
		CheckoutLine.leave(visit)
		tried[line.top] = true
	end
	return nil
end

return CheckoutLine
