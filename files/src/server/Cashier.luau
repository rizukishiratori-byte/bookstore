local Assistant = require(script.Parent:WaitForChild("Assistant"))
local Cashier = {}
local stations = {}

local function assigned(top, station)
	local nav = station.nav
	local counter = top.Parent
	return nav.active() and nav.character:GetAttribute("ClockedIn")
		and counter and counter.Parent == nav.plot:FindFirstChild("PlacedFurniture")
		and counter:IsDescendantOf(nav.plot) and top.CFrame == station.frame
end

function Cashier.atCounter(top)
	local station = stations[top]
	if station and station.spot and assigned(top, station)
		and (station.nav:position() - station.spot).Magnitude < 0.75 then
		return station.nav.character
	end
end

function Cashier.requestDelivery(top, job)
	local station = stations[top]
	if not Cashier.atCounter(top) or station.delivery then return false end
	station.delivery = job
	return true
end

function Cashier.register(character)
	for top, station in pairs(stations) do
		if station.nav.character == character then return top end
	end
end

local function claim(nav, tried)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then return end
	local best, distance = nil, math.huge
	for _, counter in ipairs(furniture:GetChildren()) do
		if counter.Name ~= "Checkout Counter" then continue end
		local top = counter:FindFirstChild("CounterTop")
		if not top or not top:IsA("BasePart") or tried[top] then continue end
		if stations[top] and assigned(top, stations[top]) then continue end
		local gap = (nav.root.Position - top.Position).Magnitude
		if gap < distance then best, distance = top, gap end
	end
	if best then
		stations[best] = {nav = nav, frame = best.CFrame}
		return best
	end
end

local function attend(nav, top, station, canAssist)
	-- CheckoutLine places customers on the opposite side of the counter.
	local goals = {}
	for _, x in ipairs({0, 1.5, -1.5}) do
		local point = station.frame * Vector3.new(x, 0, -top.Size.Z / 2 - 1)
		table.insert(goals, Vector3.new(point.X, nav.y, point.Z))
	end
	local function canHelp()
		return Cashier.atCounter(top) == nav.character
			and canAssist(top, nav.character:GetAttribute("WorkPriority") == "Assisting Customer")
	end
	local function leaveRegister()
		station.spot = nil
	end
	while assigned(top, station) do
		if not nav:walk(nav:floors(), goals) or not assigned(top, station) then return end
		nav:face(top.Position)
		station.spot = nav:position()
		while Cashier.atCounter(top) == nav.character do
			if station.delivery then
				local job = station.delivery
				station.delivery = nil
				station.spot = nil
				Assistant.runDelivery(nav, job)
				break
			elseif canHelp() then
				if Assistant.offerHelp(nav, 0.5, canHelp, leaveRegister) then break end
			else
				task.wait(0.25)
			end
		end
		if station.spot then return end
	end
end

function Cashier.work(nav, waitingSpot, canAssist)
	local tried = {}
	local waiting = false
	while nav.active() do
		local top = claim(nav, tried)
		if top then
			waiting = false
			local station = stations[top]
			local ok, err = pcall(attend, nav, top, station, canAssist)
			if stations[top] == station then stations[top] = nil end
			if not ok then warn("Cashier could not attend counter", err) end
			tried[top] = true
		else
			if not waiting then waiting = nav:walkToWorkSpot(waitingSpot) end
			if Assistant.offerHelp(nav, 2) then waiting = false end
			table.clear(tried)
		end
	end
end

return Cashier
