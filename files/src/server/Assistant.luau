local Stocker = require(script.Parent:WaitForChild("Stocker"))
local Assistant = {}
local idle = {}

-- A delivery runs on the worker's own movement loop, never on the customer's.
function Assistant.runDelivery(nav, job)
	if job.cancelled then return end
	nav.character:SetAttribute("FetchingReplacement", true)
	local ok, delivered = pcall(job.fetch, nav)
	nav.character:SetAttribute("FetchingReplacement", nil)
	if not ok then warn("Replacement delivery failed", delivered) end
	job.delivered = ok and delivered == true
	job.done = true
end

function Assistant.requestDelivery(customer, request)
	local best, distance = nil, math.huge
	for nav, job in pairs(idle) do
		if nav.plot ~= customer.plot or not job.untilTime or not nav.active()
			or nav.character:GetAttribute("StaffRole") ~= "Assistant"
			or nav.character:FindFirstChild("StockerReturns") then continue end
		local gap = (nav:position() - customer:position()).Magnitude
		if gap < distance then best, distance = nav, gap end
	end
	if not best then return false end
	local job = idle[best]
	idle[best] = nil
	job.delivery = request
	job.claimed = true
	return true
end

-- Only the staff task drives the escort route. The customer waits for it to
-- stop moving before choosing a meeting point.
local function escortCustomer(nav, job)
	job.ready = true
	while nav.active() and not job.route and not job.done do
		if not job.customerActive() then
			job.done = true
			return
		end
		task.wait(0.1)
	end
	if job.done or not nav.active() then return end

	local floors = nav:floors()
	local reached = nav:follow(floors, job.route)
	if reached and not job.handoff and not job.done and nav.active() then
		-- Step along the shelf so the customer can take the center spot.
		for _, side in ipairs({job.side, -job.side}) do
			local spot = nav:position() + side
			if nav:canWalk(floors, nav:position(), spot) and nav:move(spot) then break end
		end
		if nav.active() and job.book.Parent == job.shelf then nav:face(job.book.Position) end
	end
	job.reached = reached
	local deadline = os.clock() + 8
	while nav.active() and not job.done and (job.passing or os.clock() < deadline) do task.wait(0.15) end
	job.reached = false
	return true
end

-- Cashiers can accept the same book requests between sales. Claiming one
-- releases the register immediately, before either character starts moving.
local function serveCustomer(nav, job)
	nav.character:SetAttribute("HelpingCustomer", true)
	escortCustomer(nav, job)
	nav.character:SetAttribute("HelpingCustomer", nil)
end

function Assistant.offerHelp(nav, seconds, canHelp, onClaim)
	local job = {untilTime = os.clock() + seconds, canHelp = canHelp, onClaim = onClaim}
	idle[nav] = job
	while nav.active() and not job.claimed and os.clock() < job.untilTime do task.wait(0.1) end
	idle[nav] = nil
	if job.claimed then
		serveCustomer(nav, job)
		return true
	end
	return false
end

local function openPost(nav, floors, point)
	-- A four-stud aisle can have three exits near one wall. Require
	-- room for the rig plus three studs of travel on each axis.
	local exits = 0
	for _, axis in ipairs({Vector3.xAxis, Vector3.zAxis}) do
		local forward = nav:canWalk(floors, point, point + axis * 1.5)
		local back = nav:canWalk(floors, point, point - axis * 1.5)
		if forward and back then
			exits += 2
		elseif forward or back then
			if not nav:canWalk(floors, point, point + axis * (if forward then 3 else -3)) then return false end
			exits += 1
		else
			return false
		end
	end
	return exits >= 3
end

local function findOpenPost(nav, home)
	local floors = nav:floors()
	local point = nav:position()
	if not nav:clear(point, point) then
		nav:stepAway(floors)
		if nav.active() and not nav:clear(nav:position(), nav:position()) then
			nav:recoverFromBlock(floors, {home})
		end
	end
	if not nav.active() then return false end
	local reserved = {}
	for _, staff in ipairs(nav.character.Parent:GetChildren()) do
		local post = staff:GetAttribute("WorkSpot")
		if staff ~= nav.character and typeof(post) == "Vector3" then table.insert(reserved, post) end
	end
	local function available(spot)
		for _, post in ipairs(reserved) do
			if (post - spot).Magnitude < 2.6 then return false end
		end
		return openPost(nav, floors, spot)
	end
	-- Collect a small set of alternatives for one search, rather than
	-- exhausting the same unreachable floor once per ring.
	local goals = {}
	local checked = 0
	for radius = 1, 5 do
		for x = -radius, radius do
			for z = -radius, radius do
				if math.max(math.abs(x), math.abs(z)) ~= radius then continue end
				checked += 1
				if checked % 8 == 0 then
					task.wait()
					if not nav.active() then return false end
				end
				local spot = point + Vector3.new(x * 3, 0, z * 3)
				if available(spot) then table.insert(goals, spot) end
				if #goals >= 12 then break end
			end
			if #goals >= 12 then break end
		end
		if #goals >= 12 then break end
	end
	if not nav.active() then return false end
	if #goals > 0 then
		local route = nav:route(floors, goals)
		if route and nav:follow(floors, route, .1) then return true end
	end
	return false
end

-- A narrow aisle may have no suitable idle post. Move along the clear
-- corridor anyway, without reserving a permanent spot there.
local function leaveCorner(nav)
	local floors = nav:floors()
	local point = nav:position()
	for _, distance in ipairs({4, 2}) do
		for _, axis in ipairs({Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis}) do
			if not nav.active() or nav.pauseForCustomer then return end
			local target = point + axis * distance
			if nav:canWalk(floors, point, target) then
				if nav:move(target, false, .15, false, nil, true) then return end
				if (nav:position() - point).Magnitude > .5 then return end
			end
		end
	end
end

-- A carried stack extends more than two studs in front of the worker.
-- Reserve the destination while moving so two assistants don't choose it.
local waitingSpots = setmetatable({}, {__mode = "k"})
local function waitWithBooks(nav, blocked)
	if not nav.active() or nav.pauseForCustomer then return end
	local point, floors = nav:position(), nav:floors()
	local axes = {Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis}
	local others = {}
	for _, worker in ipairs(nav.character.Parent:GetChildren()) do
		local root = worker:FindFirstChild("HumanoidRootPart")
		if worker ~= nav.character and root then
			table.insert(others, waitingSpots[worker] or Vector3.new(root.Position.X, nav.y, root.Position.Z))
		end
	end
	local function facingAt(spot)
		for _, other in ipairs(others) do
			if (other - spot).Magnitude < 3.5 then return end
		end
		for _, axis in ipairs(axes) do
			local front = spot + axis * 2.4
			if not nav:canWalk(floors, spot, front) then continue end
			local free = true
			for _, other in ipairs(others) do
				if (other - front).Magnitude < 2 then free = false break end
			end
			if free then return front end
		end
	end
	local current = facingAt(point)
	if current and not blocked then
		nav:face(current)
		return
	end
	for _, distance in ipairs({4, 6}) do
		for _, axis in ipairs(axes) do
			local target = point + axis * distance
			if not nav:canWalk(floors, point, target) then continue end
			local front = facingAt(target)
			if not front then continue end
			waitingSpots[nav.character] = target
			local arrived = nav:move(target, false, .15, false, nil, true)
			waitingSpots[nav.character] = nil
			if arrived and nav.active() and not nav.pauseForCustomer then nav:face(front) end
			return
		end
	end
	-- Even a crowded aisle may have room to turn the stack away from a wall.
	for _, axis in ipairs(axes) do
		local front = point + axis * 2.4
		if nav:canWalk(floors, point, front) then nav:face(front) return end
	end
end

local function returnToPost(nav, home, job, relocate)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	local newReturn = false
	local connection = furniture and furniture.DescendantAdded:Connect(function(book)
		if book:GetAttribute("IsTableBook") and not book:GetAttribute("CustomerHoldingBook")
			and not book:GetAttribute("Damaged") then
			newReturn = true
		end
	end)
	local walk = table.clone(nav)
	walk.active = function()
		return nav.active() and not job.claimed and not newReturn
	end
	local ok, reached = pcall(if relocate then findOpenPost else walk.walkToWorkSpot, walk, home)
	if connection then connection:Disconnect() end
	if not ok then error(reached) end
	return reached, newReturn or job.claimed
end

function Assistant.work(nav, home, player)
	local job = {}
	local function checkRequests()
		if not job.claimed then return false end
		nav.pauseForCustomer = nil
		if job.delivery then
			Assistant.runDelivery(nav, job.delivery)
		else
			-- A failed escort must not unwind the live book return.
			local ok, err = pcall(serveCustomer, nav, job)
			if not ok then
				job.done = true
				nav.character:SetAttribute("HelpingCustomer", nil)
				warn("Assistant escort failed", err)
			end
		end
		job = {checkRequests = checkRequests}
		idle[nav] = job
		return true
	end
	job.checkRequests = checkRequests
	idle[nav] = job
	local nextHomeAttempt = 0
	local relocate = false
	local failedReturns, nextReposition = 0, 0
	while nav.active() do
		if checkRequests() then continue end
		-- Work priority affects which assistant a customer chooses, but even
		-- a returns-first employee can answer once the customer reaches them.
		nav.alignReturnRoute = failedReturns % 2 == 1
		local returned, pending = Stocker.returnBooks(nav, player, nil, waitWithBooks)
		local blocked = pending == "Cannot reach table"
		if blocked then
			failedReturns += 1
		elseif returned or not pending then
			failedReturns = 0
		end
		nav.character:SetAttribute("ReturnStatus", pending)
		if not nav.active() then break end
		if checkRequests() or returned then continue end
		if pending then
			-- Stay on the return task instead of walking back to the idle post.
			if blocked then
				local floors = nav:floors()
				nav:stepAway(floors)
				if nav.active() and not nav:clear(nav:position(), nav:position()) then
					nav:recoverFromBlock(floors, {home})
				end
				-- A clear footprint can still be boxed in at a shelf corner.
				-- Leave the aisle before replanning, without changing the assigned post.
				if failedReturns >= 2 and nav.active() and not job.claimed
					and os.clock() >= nextReposition then
					nav.character:SetAttribute("ReturnStatus", "Finding another route")
					local moved, interrupted = returnToPost(nav, home, job, true)
					nextReposition = os.clock() + 12
					if interrupted or moved then continue end
					if not job.claimed then leaveCorner(nav) end
					nav.character:SetAttribute("ReturnStatus", pending)
				end
			end
			-- Keep customer response quick even when the same route fails repeatedly.
			local retryAt = os.clock() + math.clamp(failedReturns * .75, 1, 5) + math.random() * .3
			repeat task.wait(.2) until job.claimed or not nav.active() or os.clock() >= retryAt
			continue
		end

		-- Avoid repeatedly pathfinding to a blocked or already occupied post.
		if os.clock() >= nextHomeAttempt then
			local away = (nav:position() - home).Magnitude > 2.5
			if not away and not relocate then
				relocate = not openPost(nav, nav:floors(), nav:position())
				nextHomeAttempt = os.clock() + 3
			end
			if away or relocate then
				local reached, interrupted = returnToPost(nav, home, job, relocate)
				nextHomeAttempt = os.clock() + (if reached then 2 else 6 + math.random())
				if interrupted then continue end
				if reached and nav.active() then
					if relocate then
						home = nav:position()
						nav.character:SetAttribute("WorkSpot", home)
					end
					nav:face(nav:position() - Vector3.xAxis * nav.plot:GetAttribute("PlotXSign"))
				end
				relocate = not reached
				if not nav.active() then break end
				if reached and (nav:position() - home).Magnitude <= 2.5 then continue end
			end
		end
		-- Greetings can extend the conversation timer, but only a claimed job
		-- should prevent the next table check.
		job.untilTime = os.clock() + .25
		task.wait(.25)
		job.untilTime = nil
	end
	idle[nav] = nil
	nav.character:SetAttribute("ReturnStatus", nil)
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

-- Reserve only the conversation while the assistant keeps working.
local function reachAssistant(customer, guide, job)
	local deadline = os.clock() + 20
	local walker = table.clone(customer)
	local function available()
		return customer.active() and guide.active() and idle[guide] == job and os.clock() < deadline
	end
	while available() do
		if closeEnough(customer, guide) then return true end
		local target = guide:position()
		walker.active = function()
			return available() and (guide:position() - target).Magnitude < 5
				and not closeEnough(customer, guide)
		end
		local reached = approach(walker, guide)
		if not available() then return false end
		if closeEnough(customer, guide) then return true end
		if not reached and (guide:position() - target).Magnitude < 1 then return false end
		task.wait(.35)
	end
	return false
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
	-- Answer the question before a crowded store can delay route planning.
	bubble(guide.character, "BookDirections", {"Yes, we have it!"})
	if job.handoff then
		-- Line the right shoulder up with the requested spine on wide shelves.
		local front = book.Position - book.CFrame.RightVector * (book.Size.X / 2 + 1.4)
		local spot = Vector3.new(front.X, guide.y, front.Z)
		local offset = spot + book.CFrame.LookVector * .55
		if guide:canWalk(floors, spot, offset) then target = offset end
	end
	local route = guide:route(floors, {target})
	if not route and valid() and stillHere() then
		route = guide:route(floors, guide:shelfAlternatives(shelf, floors, nil, true))
	end
	if not customer.active() or not guide.active() then return false end
	if not valid() then return soldOut() end
	if not route or not stillHere() then
		-- The customer can still reach a shelf from a different aisle.
		guide:face(book.Position)
		bubble(guide.character, "BookDirections", {"Yes, we have it! It's on the shelf over there."})
		task.wait(1.2)
		return "directions"
	end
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
	local spacing = if job.handoff then 2.45 else nil
	if not customer:move(start, false, spacing) or not customer:follow(floors, route, spacing) or not customer.active() then
		return "directions"
	end
	customer:face(frame.Position)
	local deadline = os.clock() + (if job.handoff then 5 else 2)
	while job.reached == nil and valid() and os.clock() < deadline do task.wait(0.1) end
	if customer.active() and guide.active() and not valid() then return soldOut() end
	if job.handoff and job.reached and valid() and not closeEnough(customer, guide) then
		approach(customer, guide)
	end
	if job.reached and valid() and stillHere() and closeEnough(customer, guide) then
		if job.handoff and (book.Position - guide.root.Position).Magnitude <= 4 then
			job.passing = true
			bubble(guide.character, "BookDirections", {"Here you go!"})
			if job.handoff(guide, book, shelf) then return "handed" end
			return "directions"
		end
		bubble(guide.character, "BookDirections", {"Here it is!"})
		task.wait(0.6)
	end
	if job.handoff then return "directions" end
	return customer.active() and stillHere()
end

function Assistant.nearest(customer, excluded)
	local guide, distance, preferred = nil, math.huge, false
	for nav, job in pairs(idle) do
		if nav == excluded or nav.plot ~= customer.plot or not nav.active() then continue end
		if job.approaching and job.approaching.active() then continue end
		if job.canHelp and not job.canHelp() then continue end
		local primary = nav.character:GetAttribute("WorkPriority") == "Assisting Customer"
		local gap = (nav:position() - customer:position()).Magnitude
		if (primary and not preferred) or (primary == preferred and gap < distance) then
			guide, distance, preferred = nav, gap, primary
		end
	end
	return guide
end

function Assistant.welcome(customer, bubble)
	local guide = Assistant.nearest(customer)
	if not guide or not (idle[guide].untilTime or guide.waitingForShelf) or not closeEnough(customer, guide) then return end
	if idle[guide].untilTime then idle[guide].untilTime = os.clock() + 2 end
	guide:face(customer:position())
	bubble(guide.character, "BookDirections", {"Welcome to the bookstore!", "Hello! Need help finding a book?"})
	return guide
end

function Assistant.recommend(customer, guide, title, bubble)
	local job = idle[guide]
	if not job or not (job.untilTime or guide.waitingForShelf) or (job.canHelp and not job.canHelp()) or not closeEnough(customer, guide) then return false end
	if job.untilTime then job.untilTime = os.clock() + 2 end
	bubble(guide.character, "BookDirections", {"I recommend " .. title .. "."})
	return true
end

function Assistant.guide(customer, guide, title, findBook, bubble, handoff)
	local job = idle[guide]
	if not job or guide.plot ~= customer.plot or not guide.active() then return false end
	if guide.character:GetAttribute("StaffRole") == "Assistant" then
		if job.approaching and job.approaching.active() then return false end
		job.approaching = customer
		local ok, reached = pcall(reachAssistant, customer, guide, job)
		if job.approaching == customer then job.approaching = nil end
		if not ok then warn("Customer could not approach assistant", reached) end
		if not ok or not reached or idle[guide] ~= job then return false end
		job.handoff = handoff
	end
	if job.canHelp and not job.canHelp() then return false end
	idle[guide] = nil
	if job.onClaim then job.onClaim() end
	job.customerActive = customer.active
	job.claimed = true
	guide.pauseForCustomer = job.checkRequests
	-- A guide can be finishing another movement or waiting for a door.
	-- Let the customer use the normal fallback if the guide cannot respond.
	local readyDeadline = os.clock() + (if job.checkRequests then 5 else 2)
	while not job.ready and customer.active() and guide.active() and os.clock() < readyDeadline do
		task.wait(0.05)
	end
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
