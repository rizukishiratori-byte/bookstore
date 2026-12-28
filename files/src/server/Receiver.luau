-- Shared only by the server's staff and delivery scripts.
local Receiver = {}
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local signatures = {}
local stockByPlayer = setmetatable({}, {__mode = "k"})
local services
local maxCartons = 4
local taskDurationMultiplier = 2

function Receiver.configure(api)
	services = api
end

function Receiver.awaitSignature(player, plot, root, sign, price)
	local job = {plot = plot, root = root, sign = sign, price = price}
	signatures[player] = job
	return function()
		if signatures[player] == job then signatures[player] = nil end
	end
end

local function spendLimit(nav)
	local limit = nav.character:GetAttribute("SpendLimit")
	return math.max(0, (limit or 0) - (nav.character:GetAttribute("ShiftSpent") or 0))
end

-- Count only completed purchases against the current shift.
function Receiver.recordSpend(model, cost)
	model:SetAttribute("ShiftSpent", (model:GetAttribute("ShiftSpent") or 0) + cost)
end

function Receiver.canSign(player, nav)
	local job = signatures[player]
	return job ~= nil and job.plot == nav.plot and job.root:IsDescendantOf(workspace)
		and job.price <= spendLimit(nav)
		and (player:GetAttribute("Yen") or 0) >= job.price
end

-- The delivery service drops off the cartons. Stocking is scheduled separately.
function Receiver.signDelivery(nav, player)
	local job = signatures[player]
	if not Receiver.canSign(player, nav) then return end
	if not nav:atExit() and not nav:leave() then return end
	local function active()
		return nav.active() and signatures[player] == job and Receiver.canSign(player, nav)
	end
	if not active() then return end
	local target = job.root.Position
	local goals = {}
	for _, radius in ipairs({4, 6, 8}) do
		for i = 0, 7 do
			local a = i * math.pi / 4
			table.insert(goals, Vector3.new(target.X + radius*math.cos(a), nav.y, target.Z + radius*math.sin(a)))
		end
	end
	if (nav.root.Position - target).Magnitude > 8 then nav:walk(nav.streets, goals) end
	if not active() or (nav.root.Position - target).Magnitude > 10 then return end
	nav:face(target)
	task.wait(0.5 * taskDurationMultiplier)
	if active() and (nav.root.Position - job.root.Position).Magnitude <= 10 then
		return job.sign(player, nav.character)
	end
end

function Receiver.workProgress(character, caption)
	local head = character:FindFirstChild("Head") or character.PrimaryPart
	local gui = Instance.new("BillboardGui")
	gui.Name = "ReceiverOrderProgress"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(164, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 2.65, 0)
	gui.MaxDistance = 55
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(49, 32, 45)
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 22)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextColor3 = Color3.fromRGB(255, 248, 231)
	label.Text = caption.."  0%"
	label.Parent = panel
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(8, 22)
	track.Size = UDim2.new(1, -16, 0, 7)
	track.BackgroundColor3 = Color3.fromRGB(101, 79, 90)
	track.Parent = panel
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 185, 62)
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	gui.Parent = head
	return gui, function(fraction)
		fill.Size = UDim2.fromScale(fraction, 1)
		label.Text = string.format("%s  %d%%", caption, math.floor(fraction * 100))
	end
end

local function gesture(nav, valid, orderMinutes, missingBooks)
	local joints, rest = {}, {}
	for _, joint in ipairs(nav.character:GetDescendants()) do
		if joint:IsA("Motor6D") then
			joints[joint.Name] = joint
			rest[joint] = joint.C0
		end
	end
	local touched = {}
	local function pose(name, pitch, yaw, roll, duration)
		local joint = joints[name]
		if not joint or not joint.Parent then return end
		touched[joint] = true
		local rotation = CFrame.Angles(math.rad(pitch), math.rad(yaw), math.rad(roll))
		TweenService:Create(joint, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{C0 = rest[joint] * rotation}):Play()
	end
	nav.character:SetAttribute("ReceiverAction", if orderMinutes then "Ordering" else "Checking stock")
	local progress, update = Receiver.workProgress(nav.character, if orderMinutes then "Ordering books" else "Checking stock")
	local elapsed = 0
	pose("Waist", -10, 0, 0, .25)
	if orderMinutes then
		local lastTick = os.clock()
		pose("Neck", -14, 0, 0, .25)
		for _, side in ipairs({"Left", "Right"}) do
			pose(side.."Shoulder", 52, 0, if side == "Left" then 13 else -13, .3)
			pose(side.."Elbow", 37, 0, 0, .3)
		end
		task.wait(.3)
		local i = 0
		while valid() do
			local now = os.clock()
			local rate = Lighting:GetAttribute("GameHoursPerSecond") or 1/60
			elapsed += (now - lastTick) * rate * 60
			lastTick = now
			local fraction = math.clamp(elapsed / orderMinutes, 0, 1)
			update(fraction)
			if fraction >= 1 then break end
			i += 1
			local beat = if i%2 == 0 then 1 else -1
			pose("LeftShoulder", 52+beat*4, 0, 13, .13)
			pose("RightShoulder", 52-beat*4, 0, -13, .13)
			pose("LeftElbow", 37+beat*6, 0, 0, .13)
			pose("RightElbow", 37-beat*6, 0, 0, .13)
			pose("LeftWrist", -15+beat*10, 0, 0, .13)
			pose("RightWrist", -15-beat*10, 0, 0, .13)
			if i % 16 == 7 then pose("Neck", 3, 0, 0, .3)
			elseif i % 16 == 0 then pose("Neck", -14, 0, 0, .3) end
			task.wait(.14)
		end
	else
		pose("RightElbow", 24, 0, 0, .3)
		local angles = {23, 0, -23, 0}
		local duration = (#angles * .42 + .84 * missingBooks / services.prices.PackQuantity) * taskDurationMultiplier
		local started = os.clock()
		local i = 0
		while elapsed < duration do
			if not valid() then break end
			i += 1
			local yaw = angles[(i - 1) % #angles + 1]
			local step = math.min(.42, duration - elapsed)
			pose("Neck", if yaw == 0 then -22 else -6, yaw, 0, step)
			pose("RightShoulder", if yaw == 0 then 33 else 55, yaw, -8, step)
			task.wait(step)
			elapsed = math.min(os.clock() - started, duration)
			update(elapsed / duration)
		end
	end
	for joint in pairs(touched) do
		if joint.Parent then
			TweenService:Create(joint, TweenInfo.new(.2), {C0 = rest[joint]}):Play()
		end
	end
	nav.character:SetAttribute("ReceiverAction", nil)
	task.wait(.2)
	progress:Destroy()
	return (not orderMinutes or elapsed >= orderMinutes) and valid()
end

local function inspectShelf(nav, furniture, state, active, missingBooks)
	local shelves = {}
	for _, shelf in ipairs(furniture:GetChildren()) do
		if shelf:IsA("Model") and (shelf.Name == "Single Wooden Shelf" or shelf.Name == "Double Wooden Shelf") then
			table.insert(shelves, shelf)
		end
	end
	for _ = 1, #shelves do
		if not active() then return false end
		state.index = (state.index or 0) % #shelves + 1
		local shelf = shelves[state.index]
		if shelf.Parent == furniture and nav:approachShelfFront(shelf, 2.5) then
			local function besideShelf()
				return active() and shelf.Parent == furniture
					and (nav.root.Position - shelf:GetPivot().Position).Magnitude <= 7
			end
			if besideShelf() then return gesture(nav, besideShelf, nil, missingBooks) end
		end
	end
	return false
end

local function workAtComputer(nav, furniture, active, orderMinutes)
	local desk = furniture:FindFirstChild("Computer Table")
	local top = desk and desk:FindFirstChild("TableTop")
	if not top or not top:IsA("BasePart") then return false end
	local frame = top.CFrame
	local function atDesk()
		if not active() or desk.Parent ~= furniture or top.Parent ~= desk then return false end
		local offset = top.CFrame:PointToObjectSpace(nav.root.Position)
		return math.abs(offset.X) <= 2.6 and offset.Z >= top.Size.Z/2
			and offset.Z <= top.Size.Z/2 + 2.5 and math.abs(offset.Y) < 4
	end
	if atDesk() then
		nav:face(top.Position)
		return gesture(nav, atDesk, orderMinutes)
	end
	-- The drawers face local +Z. Try the keyboard first, then either side of a chair.
	for _, x in ipairs({0, 1.8, -1.8}) do
		if not active() or top.Parent ~= desk then return false end
		local target = frame:PointToWorldSpace(Vector3.new(x, 0, top.Size.Z/2 + 1.3))
		if nav:walk(nav:floors(), {Vector3.new(target.X, nav.y, target.Z)}) and atDesk() then
			nav:face(top.Position)
			return gesture(nav, atDesk, orderMinutes)
		end
	end
	return false
end

local function idle(nav, reason)
	nav.character:SetAttribute("ReceiverStatus", reason)
	return false
end

local function planOrder(player, seen, counts, nav)
	local funds = player:GetAttribute("Yen") or 0
	local cap = spendLimit(nav)
	local balance = math.min(funds, cap)
	local candidates, starter = {}, {}
	local empty = next(counts) == nil
	local unlocked, cheapest = false, math.huge
	for name, product in pairs(services.prices.Products) do
		local category = services.types[product.Type]
		if category and player:GetAttribute(category.Attribute) == true then
			unlocked = true
			if seen[name] or empty then
				local cost = services.prices.ByName[name].BoxCost
				cheapest = math.min(cheapest, cost)
				if cost <= balance then
					table.insert(seen[name] and candidates or starter, name)
				end
			end
		end
	end
	-- An empty shop may have no saved sales or deliveries. Offer a first order
	-- from unlocked titles only when no previously stocked title fits the budget.
	if #candidates == 0 then candidates = starter end
	if #candidates == 0 then
		if not unlocked then return {}, "Unlock a book type" end
		if cheapest == math.huge then return {}, "Stock sufficient" end
		if cap < cheapest then return {}, "Set new limit of at least ¥" .. cheapest end
		return {}, "Need ¥" .. cheapest .. " for stock"
	end
	table.sort(candidates, function(a, b)
		local left, right = counts[a] or 0, counts[b] or 0
		if left ~= right then return left < right end
		local priceA, priceB = services.prices.ByName[a].BoxCost, services.prices.ByName[b].BoxCost
		if priceA ~= priceB then return priceA < priceB end
		return a < b
	end)
	local pack = services.prices.PackQuantity
	local limit = math.min(services.maxTitles, math.floor(maxCartons * services.cartonCapacity / pack))
	local items = {}
	for _, name in ipairs(candidates) do
		if #items >= limit then break end
		local cost = services.prices.ByName[name].BoxCost
		if cost <= balance then
			table.insert(items, {Name = name, Quantity = pack})
			balance -= cost
		end
	end
	return items
end

local function submitOrder(player, nav, state, active)
	local items, reason = planOrder(player, state.seen, services.stock(player, true), nav)
	if #items == 0 then return idle(nav, reason) end
	local total, cartons = services.quote(player, nav.plot, items)
	if not total then return idle(nav, "Clear delivery space") end
	if not active() or stockByPlayer[player] ~= state then return end
	if total > spendLimit(nav) then return idle(nav, "Over spending limit") end
	local accepted, message = services.order(player, items, function(cost)
		if not nav.active() or cost > spendLimit(nav) then return false end
		Receiver.recordSpend(nav.character, cost)
		return true
	end)
	if not accepted then return idle(nav, message or "Order failed") end
	nav.character:SetAttribute("ReceiverStatus", "Order placed")
	if not player.Parent then return end
	local titles = {}
	for _, item in ipairs(items) do
		table.insert(titles, string.format("%d \u{d7} %s", item.Quantity, item.Name))
	end
	services.notify(player, "ReceiverOrdered", {
		Total = total, Cartons = cartons, Titles = titles,
	})
end

function Receiver.reorder(nav, player)
	if not nav.active() then return false end
	if not services or not player:GetAttribute("Land1ProgressReady") then return idle(nav, "Loading shop") end
	local history, waiting = services.available(player, nav.plot)
	if not history then return idle(nav, waiting) end
	if spendLimit(nav) == 0 then return idle(nav, "No shift budget left") end
	local state = stockByPlayer[player]
	if not state or state.plot ~= nav.plot or state.history ~= history then
		state = {plot = nav.plot, history = history, seen = {}, nextCheck = 0}
		stockByPlayer[player] = state
	end
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then return idle(nav, "Waiting for furniture") end
	if state.checking and state.checking.Parent then return idle(nav, "Another receiver is ordering") end
	if os.clock() < state.nextCheck then return false end
	local function active()
		return nav.active() and furniture.Parent == nav.plot and player:GetAttribute("Land1ProgressReady")
			and services.available(player, nav.plot) == history
	end
	local counts = services.stock(player, true)
	for name in pairs(counts) do state.seen[name] = true end
	-- Remember sold-out titles across shifts and recover recent purchases on rejoin.
	for _, record in ipairs(history) do
		if record.Status == "Delivered" and type(record.Products) == "string" then
			for _, name in ipairs(string.split(record.Products, ", ")) do state.seen[name] = true end
		end
	end
	local items, reason = planOrder(player, state.seen, counts, nav)
	if #items == 0 then return idle(nav, reason) end
	local pack = services.prices.PackQuantity
	local missingBooks = 0
	for _, item in ipairs(items) do
		missingBooks += math.max(0, pack - (counts[item.Name] or 0))
	end
	state.checking = nav.character
	nav.character:SetAttribute("ReceiverStatus", "Checking stock")
	if not nav.inShop and not nav:useEntrance(true) then
		state.checking = nil
		return idle(nav, "Entrance blocked")
	end
	-- An inaccessible or not-yet-built shelf should not prevent a desk order.
	-- Recheck the server's inventory after the inspection attempt.
	inspectShelf(nav, furniture, state, active, missingBooks)
	if not active() then
		state.checking = nil
		return false
	end
	local planned, blocked = planOrder(player, state.seen, services.stock(player, true), nav)
	if #planned == 0 then
		state.checking = nil
		return idle(nav, blocked)
	end
	local books = 0
	for _, item in ipairs(planned) do books += item.Quantity end
	local maxBooks = math.min(services.maxTitles * pack, maxCartons * services.cartonCapacity)
	local orderSize = math.clamp((books - pack) / math.max(1, maxBooks - pack), 0, 1)
	local minutes = (10 + 5 * orderSize) * taskDurationMultiplier
	nav.character:SetAttribute("ReceiverStatus", "Going to computer")
	local typed = workAtComputer(nav, furniture, active, minutes)
	if typed and active() then submitOrder(player, nav, state, active) end
	state.checking = nil
	if not typed and active() then return idle(nav, "Computer blocked") end
	state.nextCheck = os.clock() + 12
	return typed
end

return Receiver
