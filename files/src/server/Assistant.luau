local Stocker = require(script.Parent:WaitForChild("Stocker"))
local Assistant = {}
local idle = {}

-- Only the staff task drives the escort route. The customer waits for it to
-- stop moving before choosing a meeting point.
local function serveCustomer(nav, job)
	job.ready = true
	while nav.active() and not job.route and not job.done do task.wait(0.1) end
	if job.done or not nav.active() then return end

	local floors = nav:floors()
	local reached = nav:follow(floors, job.route)
	if reached and not job.done and nav.active() then
		-- Step along the shelf so the customer can take the center spot.
		for _, side in ipairs({job.side, -job.side}) do
			local spot = nav:position() + side
			if nav:canWalk(floors, nav:position(), spot) and nav:move(spot) then break end
		end
		if nav.active() and job.book.Parent == job.shelf then nav:face(job.book.Position) end
	end
	job.reached = reached
	local deadline = os.clock() + 8
	while nav.active() and not job.done and os.clock() < deadline do task.wait(0.15) end
	job.reached = false
	return true
end

function Assistant.work(nav, home, player)
	local job = {}
	local function checkRequests()
		if not job.claimed then return false end
		nav.pauseForCustomer = nil
		serveCustomer(nav, job)
		job = {checkRequests = checkRequests}
		idle[nav] = job
		return true
	end
	local function waitForCustomer(seconds)
		job.untilTime = os.clock() + seconds
		while nav.active() and not job.claimed and os.clock() < job.untilTime do task.wait(0.1) end
		job.untilTime = nil
		return checkRequests()
	end
	job.checkRequests = checkRequests
	idle[nav] = job
	while nav.active() do
		if nav:walk(nav:floors(), {home}) and nav.active() then
			nav:face(nav:position() - Vector3.xAxis * nav.plot:GetAttribute("PlotXSign"))
		end
		if waitForCustomer(2) then continue end
		if nav.active() then
			Stocker.returnBooks(nav, player, Stocker.capacity, waitForCustomer)
			checkRequests()
		end
	end
	idle[nav] = nil
	nav.pauseForCustomer = nil
end

local function closeEnough(customer, guide)
	return customer.active() and guide.active()
		and (customer:position() - guide:position()).Magnitude <= 3
		and customer:canWalk(customer:floors(), customer:position(), guide:position())
end

local function approach(walker, waiting)
	local center = waiting:position()
	local floors = walker:floors()
	local goals = {}
	for _, direction in ipairs({Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis}) do
		local point = center + direction * 2.5
		if walker:canWalk(floors, center, point) then table.insert(goals, point) end
	end
	local route = walker:route(floors, goals)
	return route and waiting.active() and walker:follow(floors, route)
end

local function meet(customer, guide)
	if not customer.active() or not guide.active() then return false end
	if not closeEnough(customer, guide) then
		if not approach(customer, guide) and customer.active() and guide.active() then
			approach(guide, customer)
		end
	end
	if not closeEnough(customer, guide) then return false end
	customer:face(guide:position())
	guide:face(customer:position())
	return true
end

function Assistant.availabilityQuestion(customer, title)
	local action = if customer.character:GetAttribute("IsRenter") then "rent" else "buy"
	return "Is " .. title .. " available to " .. action .. "?"
end

local function escort(customer, guide, job, title, findBook, bubble)
	if not meet(customer, guide) then return false end
	bubble(customer.character, "BookRequest", {Assistant.availabilityQuestion(customer, title)})
	task.wait(1.6)
	if not customer.active() or not guide.active() then return false end
	local book = findBook()
	local function soldOut()
		bubble(guide.character, "BookDirections", {"Sorry, " .. title .. " is out of stock."})
		task.wait(3)
		return "soldOut"
	end
	if not book then return soldOut() end
	local shelf = book.Parent
	local function valid()
		return customer.active() and guide.active() and shelf:IsDescendantOf(customer.plot)
			and book.Parent == shelf
	end
	local target, frame = guide:shelfFront(shelf)
	local shelfPivot = shelf:GetPivot()
	local function stillHere()
		return shelf:IsDescendantOf(customer.plot) and shelf:GetPivot() == shelfPivot
	end
	local floors = guide:floors()
	local route = guide:route(floors, {target})
	if not customer.active() or not guide.active() then return false end
	if not valid() then return soldOut() end
	if not route or not stillHere() then return false end
	bubble(guide.character, "BookDirections", {"Yes, we have it! Follow me!"})
	local start = guide:position()
	local sign = if frame:PointToObjectSpace(book.Position).Z < 0 then 1 else -1
	job.side = frame.LookVector * (sign * 2)
	job.shelf, job.book = shelf, book
	job.route = route
	task.wait(0.55)
	if not customer.active() or not guide.active() then return false end
	if not valid() then return soldOut() end

	-- Follow the same turns and door crossings, a few steps behind the guide.
	customer.humanoid.WalkSpeed = guide.humanoid.WalkSpeed
	if not customer:move(start) or not customer:follow(floors, route) or not customer.active() then
		return false
	end
	customer:face(frame.Position)
	local deadline = os.clock() + 2
	while job.reached == nil and valid() and os.clock() < deadline do task.wait(0.1) end
	if customer.active() and guide.active() and not valid() then return soldOut() end
	if job.reached and valid() and stillHere() and closeEnough(customer, guide) then
		bubble(guide.character, "BookDirections", {"Here it is!"})
		task.wait(0.6)
	end
	return customer.active() and stillHere()
end

function Assistant.nearest(customer, excluded)
	local guide, distance = nil, math.huge
	for nav in pairs(idle) do
		if nav == excluded or nav.plot ~= customer.plot or not nav.active() then continue end
		local gap = (nav:position() - customer:position()).Magnitude
		if gap < distance then guide, distance = nav, gap end
	end
	return guide
end

function Assistant.welcome(customer, bubble)
	local guide = Assistant.nearest(customer)
	if not guide or not idle[guide].untilTime or not closeEnough(customer, guide) then return end
	idle[guide].untilTime = os.clock() + 2
	guide:face(customer:position())
	bubble(guide.character, "BookDirections", {"Welcome to the bookstore!", "Hello! Need help finding a book?"})
	return guide
end

function Assistant.recommend(customer, guide, title, bubble)
	if not idle[guide] or not idle[guide].untilTime or not closeEnough(customer, guide) then return false end
	idle[guide].untilTime = os.clock() + 2
	bubble(guide.character, "BookDirections", {"I recommend " .. title .. "."})
	return true
end

function Assistant.guide(customer, guide, title, findBook, bubble)
	local job = idle[guide]
	if not job or guide.plot ~= customer.plot or not guide.active() then return false end
	idle[guide] = nil
	job.claimed = true
	guide.pauseForCustomer = job.checkRequests
	while not job.ready and customer.active() and guide.active() do task.wait(0.05) end
	if not job.ready then
		job.done = true
		return false
	end
	local speed = customer.humanoid.WalkSpeed
	local ok, reached = pcall(escort, customer, guide, job, title, findBook, bubble)
	job.done = true
	if customer.humanoid.Parent then customer.humanoid.WalkSpeed = speed end
	if not ok then warn("Assistant could not guide customer", reached) end
	return ok and reached
end

return Assistant
