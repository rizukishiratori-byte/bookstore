local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BookPrint = require(ReplicatedStorage:WaitForChild("BookPrint"))
local Workspace = game:GetService("Workspace")
local CartonCarry = require(script.Parent:WaitForChild("CartonCarry"))
local Unload = require(script.Parent:WaitForChild("DeliveryUnload"))
local Receiver = require(script.Parent:WaitForChild("Receiver"))
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local land1SoundEffect = ReplicatedStorage:WaitForChild("Land1SoundEffect")

local deliveryHistoryStore = DataStoreService:GetDataStore("Land1BookDeliveryHistory_v1")
local deliveryHistoryEvent = ReplicatedStorage:FindFirstChild("BookDeliveryHistory")
if not deliveryHistoryEvent then
	deliveryHistoryEvent = Instance.new("RemoteEvent")
	deliveryHistoryEvent.Name = "BookDeliveryHistory"
	deliveryHistoryEvent.Parent = ReplicatedStorage
end
local deliveryHistoryByPlayer = {}
local deliveryHistoryLocks = {}
local deliveryStates = {}
local historyLoading = {}
local ACTIVE_DELIVERY_MESSAGE = "Please receive your current delivery before placing another order."
local bookCartStore = DataStoreService:GetDataStore("Land1BookProductCart_v1")
local bookCartByPlayer = {}
local bookCartLoaded = {}
local bookCartSaveStates = {}

local bookCartLoadFunction = ReplicatedStorage:FindFirstChild("LoadBookProductCart")
if not bookCartLoadFunction then
	bookCartLoadFunction = Instance.new("RemoteFunction")
	bookCartLoadFunction.Name = "LoadBookProductCart"
	bookCartLoadFunction.Parent = ReplicatedStorage
end
local bookCartUpdateEvent = ReplicatedStorage:FindFirstChild("UpdateBookProductCart")
if not bookCartUpdateEvent then
	bookCartUpdateEvent = Instance.new("RemoteEvent")
	bookCartUpdateEvent.Name = "UpdateBookProductCart"
	bookCartUpdateEvent.Parent = ReplicatedStorage
end

local bookPrices = require(script.Parent:WaitForChild("CustomerCheckout")).BookPrices
bookCartLoadFunction:SetAttribute("AgeSpecificTitles", game:GetService("HttpService"):JSONEncode(
	require(script.Parent.BookCarry).AgeSpecificBooks or {}
))
bookCartLoadFunction:SetAttribute("CatalogPrices", game:GetService("HttpService"):JSONEncode(bookPrices.ByName))
local products = bookPrices.Products
local bookTypes = require(ReplicatedStorage:WaitForChild("BookTypeCatalog")).Types
local packQuantity = bookPrices.PackQuantity
local maxOrderQuantity = 1200
local maxBookTypesPerOrder = 4
local maxReceiverTitles = 8
local orderLocks = {}
local friendLists = {}
local friendDescriptions = {}

local function normalizeSavedCart(rawCart, titleLimit)
	if type(rawCart) ~= "table" then
		return {}
	end
	local normalized = {}
	local seen = {}
	for index = 1, math.min(#rawCart, titleLimit or maxBookTypesPerOrder) do
		local entry = rawCart[index]
		if type(entry) == "table" and type(entry.Name) == "string" then
			local quantity = tonumber(entry.Quantity)
			if products[entry.Name] and not seen[entry.Name]
				and quantity and quantity % 1 == 0
				and quantity >= packQuantity and quantity <= maxOrderQuantity
				and quantity % packQuantity == 0 then
				seen[entry.Name] = true
				table.insert(normalized, {Name = entry.Name, Quantity = quantity})
			end
		end
	end
	return normalized
end

local function loadBookCart(player)
	if bookCartLoaded[player] then
		return true, bookCartByPlayer[player]
	end
	local ok, savedCart = pcall(function()
		return bookCartStore:GetAsync("Player_" .. tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load book cart for " .. player.Name .. ":", savedCart)
		return false, "Your saved cart could not be loaded."
	end
	if bookCartLoaded[player] then return true, bookCartByPlayer[player] end
	local cart = normalizeSavedCart(savedCart)
	bookCartByPlayer[player] = cart
	bookCartLoaded[player] = true
	return true, cart
end

local function persistBookCart(player, cart)
	local state = bookCartSaveStates[player]
	if state then
		state.Pending = cart
		return
	end
	state = {Pending = cart}
	bookCartSaveStates[player] = state
	task.spawn(function()
		while state.Pending do
			local snapshot = state.Pending
			state.Pending = nil
			local ok, errorMessage = pcall(function()
				bookCartStore:SetAsync("Player_" .. tostring(player.UserId), snapshot)
			end)
			if not ok then
				warn("Could not save book cart for " .. player.Name .. ":", errorMessage)
			end
		end
		bookCartSaveStates[player] = nil
	end)
end

bookCartLoadFunction.OnServerInvoke = function(player)
	return loadBookCart(player)
end

bookCartUpdateEvent.OnServerEvent:Connect(function(player, rawCart)
	local loaded = loadBookCart(player)
	if not loaded then
		return
	end
	if type(rawCart) ~= "table" or #rawCart > maxBookTypesPerOrder then
		warn("Rejected invalid book cart update from " .. player.Name .. ".")
		return
	end
	local normalized = normalizeSavedCart(rawCart)
	if #normalized ~= #rawCart then
		warn("Rejected invalid book cart update from " .. player.Name .. ".")
		return
	end
	bookCartByPlayer[player] = normalized
	persistBookCart(player, normalized)
end)

local cartonCellWidth = 0.15
local cartonWidth = 2
local cartonDepth = 2
local cartonGridColumns = 12
local cartonGridRows = 2
local cartonCellCount = cartonGridColumns * cartonGridRows
local services = require(ReplicatedStorage:WaitForChild("DeliveryServices"))
local maxCartons = services[#services].cartons
local function serviceFor(cartons, method)
	for _, service in ipairs(services) do
		if cartons <= service.cartons and (method == nil or method == service.name) then return service end
	end
	if method ~= nil then return serviceFor(cartons) end
	-- Older paid orders could exceed the new single-trip maximum.
	return services[#services]
end

local function deliveryStageSeconds(service)
	local rate = Lighting:GetAttribute("GameHoursPerSecond")
	if not rate or rate <= 0 then rate = 1 / 60 end
	return service.hours / (2 * rate)
end

local function gameTime(secondsAhead)
	local clock = Lighting:GetAttribute("DayNightClockTime") or Lighting.ClockTime
	local rate = Lighting:GetAttribute("GameHoursPerSecond") or 1 / 60
	local minutes = math.floor((clock + secondsAhead * rate) * 60)
	local days = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}
	local day = ((Lighting:GetAttribute("DayNightDayIndex") or 1) - 1 + math.floor(minutes / 1440)) % 7 + 1
	local hour = math.floor(minutes / 60) % 24
	return string.format("%s %d:%02d %s", days[day], (hour + 11) % 12 + 1, minutes % 60, if hour < 12 then "AM" else "PM")
end

-- Only a claimed plot has running deadlines. Keep the departure offset negative
-- mid-ride so the bike resumes at the same fraction of the route.
local function pauseDeliveryTimer(record, now)
	if record.Status ~= "Preparing" and record.Status ~= "In Transit" then return end
	if not record.ArrivalAt or not record.DepartureAt then return end
	record.RemainingSeconds = math.max(0, record.ArrivalAt - now)
	record.DepartureOffset = record.DepartureAt - now
	record.ArrivalAt = nil
	record.DepartureAt = nil
	record.EstimatedTime = nil
end

local function legacyItems(record)
	local names = string.split(record.Products or "", ", ")
	local count = record.Quantity
	if not count or count % packQuantity ~= 0 then return nil end
	local items = {}
	for _, name in ipairs(names) do
		if not products[name] then return nil end
		table.insert(items, {Name = name, Quantity = packQuantity})
	end
	if #names == 1 then
		items[1].Quantity = count
	elseif count ~= #names * packQuantity then
		-- For two distinct prices the total cost uniquely determines the split.
		if #names ~= 2 then return nil end
		-- Older records without item counts were charged the original pack prices.
		local legacy = {MagazineCover = 2400, Newspaper = 2400, TokyoTimesNewspaper = 3000, MainichiNewspaper = 4200}
		local a, b = legacy[products[names[1]].Source], legacy[products[names[2]].Source]
		if a == b or not record.Price then return nil end
		items[1].Quantity = (record.Price * packQuantity - count * b) / (a - b)
		items[2].Quantity = count - items[1].Quantity
	end
	return items
end

local function getDeliveryHistory(player)
	while historyLoading[player] do task.wait() end
	local history = deliveryHistoryByPlayer[player]
	if history then
		return history
	end
	historyLoading[player] = true
	local ok, saved = pcall(function()
		return deliveryHistoryStore:GetAsync("Player_" .. tostring(player.UserId))
	end)
	historyLoading[player] = nil
	if not ok or player.Parent ~= Players then
		if not ok then warn("Delivery data unavailable for", player.UserId, saved) end
		return nil
	end
	history = {}
	local state = {Cartons = {}}
	if type(saved) == "table" then
		-- Older saves are just the ten rows shown in the computer.
		if saved.History then
			state.Cartons = saved.Cartons or {}
			saved = saved.History
		end
		local now = Workspace:GetServerTimeNow()
		for index = 1, #saved do
			local record = saved[index]
			if type(record) == "table" then
				if not record.Items and (record.Status == "In Transit" or record.Status == "Unloading" or record.Status == "Needs to Sign") then
					record.Items = legacyItems(record)
					if not record.Items then
						-- Do not invent quantities for ambiguous, unpaid legacy orders.
						record.Status = "Cancelled"
					end
				end
				-- Freeze older timestamp-based orders until the player claims a plot.
				pauseDeliveryTimer(record, now)
				table.insert(history, record)
			end
		end
		table.sort(history, function(left, right)
			return (tonumber(left.CreatedAt) or 0) < (tonumber(right.CreatedAt) or 0)
		end)
		while #history > 10 do
			table.remove(history, 1)
		end
	end
	deliveryStates[player] = state
	deliveryHistoryByPlayer[player] = history
	deliveryHistoryEvent:FireClient(player, "History", history)
	return history
end

deliveryHistoryEvent.OnServerEvent:Connect(function(player)
	local history = deliveryHistoryByPlayer[player]
	if history then deliveryHistoryEvent:FireClient(player, "History", history) end
end)

local function saveDeliveryHistory(player)
	if deliveryHistoryLocks[player] then
		deliveryHistoryLocks[player].Dirty = true
		return
	end
	deliveryHistoryLocks[player] = {Dirty = false}
	task.spawn(function()
		local state = deliveryHistoryLocks[player]
		repeat
			state.Dirty = false
			local history = deliveryHistoryByPlayer[player]
			local delivery = deliveryStates[player]
			if history and delivery then
				-- Checkpoint active timers without interrupting the live delivery.
				local snapshot = {}
				local now = Workspace:GetServerTimeNow()
				for index, record in ipairs(history) do
					snapshot[index] = table.clone(record)
					pauseDeliveryTimer(snapshot[index], now)
				end
				for attempt = 1, 3 do
					local ok, err = pcall(function()
						deliveryHistoryStore:SetAsync("Player_" .. tostring(player.UserId), {
							History = snapshot, Cartons = delivery.Cartons,
						})
					end)
					if ok then break end
					warn("Could not save delivery progress", player.UserId, err)
					task.wait(attempt)
				end
			end
			task.wait(0.1)
		until not state.Dirty
		deliveryHistoryLocks[player] = nil
	end)
end

local function updateDeliveryStatus(player, recordId, status)
	local history = getDeliveryHistory(player)
	for _, record in ipairs(history) do
		if record.Id == recordId then
			record.Status = status
			deliveryHistoryEvent:FireClient(player, "History", history)
			saveDeliveryHistory(player)
			return
		end
	end
end

local function outstandingDelivery(player)
	for _, record in ipairs(getDeliveryHistory(player)) do
		if record.Status == "Preparing" or record.Status == "In Transit" or record.Status == "Unloading" or record.Status == "Needs to Sign" then
			return record
		end
	end
	return false
end

local deliverySequence = 0

local orderFunction = ReplicatedStorage:FindFirstChild("OrderBookProduct")
if not orderFunction then
	orderFunction = Instance.new("RemoteFunction")
	orderFunction.Name = "OrderBookProduct"
	orderFunction.Parent = ReplicatedStorage
end

local function normalizeOrderRequest(itemNameOrItems, quantity, titleLimit)
	local requestedItems = {}
	if type(itemNameOrItems) == "string" then
		table.insert(requestedItems, {Name = itemNameOrItems, Quantity = quantity})
	elseif type(itemNameOrItems) == "table" then
		for _, item in ipairs(itemNameOrItems) do
			if type(item) ~= "table" then
				return nil, "Invalid order item."
			end
			table.insert(requestedItems, {Name = item.Name, Quantity = item.Quantity})
		end
	else
		return nil, "Invalid order request."
	end
	if #requestedItems == 0 or #requestedItems > (titleLimit or maxBookTypesPerOrder) then
		return nil, "Your order is empty or contains too many book types."
	end

	local seen = {}
	local normalized = {}
	local totalCost = 0
	local totalQuantity = 0
	for _, item in ipairs(requestedItems) do
		local product = products[item.Name]
		local itemQuantity = tonumber(item.Quantity)
		if not product or not itemQuantity or itemQuantity % 1 ~= 0
			or itemQuantity < packQuantity or itemQuantity > maxOrderQuantity
			or itemQuantity % packQuantity ~= 0 then
			return nil, "Order quantity must be 12, 24, 36, and so on."
		end
		if seen[item.Name] then
			return nil, "Each book can only appear once in an order."
		end
		seen[item.Name] = true
		table.insert(normalized, {
			Name = item.Name,
			Quantity = itemQuantity,
			Product = product,
		})
		totalQuantity += itemQuantity
		totalCost += bookPrices.ByName[item.Name].BoxCost * (itemQuantity / packQuantity)
	end
	return normalized, totalCost, totalQuantity
end

local function getPlayerPlot(player)
	local land = Workspace:FindFirstChild("LandLayout")
	local plotNumber = tonumber(player:GetAttribute("ClaimedPlot"))
	local plot = land and plotNumber and land:FindFirstChild("Land1Plot" .. tostring(plotNumber))
	if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
		return nil
	end
	return land, plot
end

local getBookStock
do
	local stockRemote = Instance.new("RemoteFunction")
	stockRemote.Name = "GetBookStock"
	local cache = setmetatable({}, {__mode = "k"})
	getBookStock = function(player, fresh)
		local _, plot = getPlayerPlot(player)
		local last = cache[player]
		if not fresh and last and last.plot == plot and os.clock() - last.time < 1 then
			return last.counts
		end
		local counts = {}
		local function add(source)
			local title = bookPrices.TitleBySource[source]
			if title then counts[title] = (counts[title] or 0) + 1 end
		end
		local function countBooks(container)
			for _, book in ipairs(container:GetChildren()) do
				if book:IsA("BasePart") and not book:GetAttribute("CustomerHoldingBook") and not book:GetAttribute("Damaged")
					and (book:GetAttribute("IsPlacedShelfBook") or book:GetAttribute("IsTableBook")
						or book:GetAttribute("IsCartonBook")) then
					add(book:GetAttribute("ShelfBookSource"))
				end
			end
		end
		local furniture = plot and plot:FindFirstChild("PlacedFurniture")
		if furniture then
			for _, model in ipairs(furniture:GetChildren()) do countBooks(model) end
		end
		local state = deliveryStates[player]
		local live = state and state.Live
		if plot and live and live.Plot == plot then
			for _, carton in ipairs(live.Cartons) do
				if carton.Parent and (carton.Parent == plot or carton:GetAttribute("InInventory")) then
					countBooks(carton)
				end
			end
		end
		for _, container in pairs({player.Character, player:FindFirstChildOfClass("Backpack")}) do
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") and tool:GetAttribute("IsBook") and not tool:GetAttribute("Damaged") then
					add(tool:GetAttribute("BookSourcePart"))
				end
			end
		end
		cache[player] = {plot = plot, time = os.clock(), counts = counts}
		return counts
	end
	stockRemote.OnServerInvoke = function(player)
		return getBookStock(player, false)
	end
	stockRemote.Parent = ReplicatedStorage
end

local function getCellCoordinates(cell)
	local row = math.floor((cell - 1) / cartonGridColumns)
	local column = (cell - 1) % cartonGridColumns
	local x = -cartonWidth / 2 + (row + 0.5) * (cartonWidth / cartonGridRows)
	local gridDepth = cartonGridColumns * cartonCellWidth
	local z = -gridDepth / 2 + (column + 0.5) * cartonCellWidth
	return x, z
end

local function getCartonTemplate()
	local productArea = Workspace:FindFirstChild("Book Products Area")
	local carton = productArea and productArea:FindFirstChild("JapaneseBookCarton")
	local assets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
	if not carton or not carton:IsA("Model") or not assets then
		return nil
	end
	return carton, assets
end

local function getRandomFriendDescription(player)
	local friends = friendLists[player]
	if friends == nil then
		friends = {}
		local ok, pages = pcall(function()
			return Players:GetFriendsAsync(player.UserId)
		end)
		if ok and pages then
			local currentPageOk, currentPage = pcall(function()
				return pages:GetCurrentPage()
			end)
			if currentPageOk and type(currentPage) == "table" then
				friends = currentPage
			end
		elseif not ok then
			warn("Could not load delivery avatar friends for " .. player.Name .. ":", pages)
		end
		friendLists[player] = friends
	end
	if #friends == 0 then
		return nil
	end

	local friend = friends[math.random(1, #friends)]
	if type(friend) ~= "table" or type(friend.Id) ~= "number" then
		return nil
	end
	local descriptions = friendDescriptions[player]
	if not descriptions then
		descriptions = {}
		friendDescriptions[player] = descriptions
	end
	local cachedDescription = descriptions[friend.Id]
	if cachedDescription then
		return cachedDescription:Clone()
	end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(friend.Id)
	end)
	if not ok then
		warn("Could not load a delivery friend avatar for " .. player.Name .. ":", description)
		return nil
	end
	if description then
		descriptions[friend.Id] = description
		return description:Clone()
	end
	return nil
end

-- Park parallel to the storefront. The rear is nearest the entrance and the
-- left side faces the curb on both sides of the street.
local laneOffset = 3.05
local function deliveryStop(land, plot, isTruck, y)
	local origin = land:GetAttribute("LandOrigin")
	local sign = plot:GetAttribute("PlotXSign")
	local gate = plot:GetAttribute("PlotGateCenterZ")
	if not origin or not sign or not gate then return nil end
	return Vector3.new(origin.X + sign * laneOffset, y, origin.Z + gate + sign * (if isTruck then 16 else 10))
end

local function getDeliverySlots(plot, land, needed, stop, ignoredInstances, landedSlots)
	local road = land:FindFirstChild("MainRoad")
	local sign = tonumber(plot:GetAttribute("PlotXSign"))
	local centerZ = tonumber(plot:GetAttribute("PlotCenterZ"))
	local depth = tonumber(plot:GetAttribute("PlotDepth"))
	if not road or not road:IsA("BasePart") or not sign or not centerZ or not depth then
		return nil, "Your delivery area is still loading. Try again."
	end

	-- Start opposite the center of the storefront, on the owner's half of
	-- the asphalt. Fill along the curb first, then toward the center line.
	local slots = {}
	local spacing = 2.5
	local surfaceY = road.Position.Y + road.Size.Y / 2
	local approachZ = land:GetAttribute("LandOrigin").Z + plot:GetAttribute("PlotGateCenterZ")
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoredInstances or {}
	params.RespectCanCollide = true
	local replaced = {}
	local clearance = Vector3.new(spacing, 2, spacing)
	local halfRow = math.floor((depth - spacing) / (2 * spacing))
	-- A lifted carton returns here after the pose test.
	local reserved = {}
	for _, box in ipairs(plot:GetChildren()) do
		local home = box:GetAttribute("CarryHome")
		if home then table.insert(reserved, home.Position) end
	end
	local function checkSlot(frame)
		for _, point in ipairs(reserved) do
			if math.abs(frame.X - point.X) < spacing and math.abs(frame.Z - point.Z) < spacing then
				return false
			end
		end
		local check = frame + Vector3.yAxis * (clearance.Y / 2 + 0.01)
		local blocked, empty = false, nil
		for _, part in ipairs(Workspace:GetPartBoundsInBox(check, clearance, params)) do
			local carton = part.Parent
			if carton.Parent == plot and carton:GetAttribute("IsDeliveryCarton")
				and not carton:GetAttribute("InInventory") and carton:GetAttribute("DeliveryBookCount") == 0 then
				empty = carton
			else
				blocked = true
				break
			end
		end
		if not blocked then
			if empty then replaced[empty] = true end
			table.insert(slots, frame)
			return true
		end
		return false
	end
	if landedSlots then
		for _, frame in ipairs(landedSlots) do
			if not checkSlot(frame) then return nil, "Clear the carton landing area." end
		end
		return slots, replaced
	end
	if stop and needed <= maxCartons then
		-- Keep the whole load along the curb, clear of the passenger door, the
		-- approach to the gate and the travel lane. The edge stripe is solid.
		local x = road.Position.X + sign * (road.Size.X/2 - spacing/2 - .55)
		local first = approachZ + sign * 11.5
		for row = 0, halfRow * 2 do
			local z = first + sign * row * spacing
			if math.abs(z - centerZ) > depth/2 - spacing/2 then break end
			if checkSlot(CFrame.new(x, surfaceY, z)) and #slots == needed then
				return slots, replaced
			end
		end
		return nil, "Clear space beside the delivery vehicle."
	end
	for offset = road.Size.X / 2 - 1.75, spacing / 2, -spacing do
		local x = road.Position.X + sign * offset
		for index = 0, halfRow * 2 do
			local column = math.ceil(index / 2) * (if index % 2 == 1 then 1 else -1)
			-- Leave the usual customer approach clear even on large orders.
			local z = centerZ + sign * column * spacing
			if math.abs(z - approachZ) < 3 then continue end
			local frame = CFrame.new(x, surfaceY, z)
			checkSlot(frame)
			if #slots == needed then return slots, replaced end
		end
	end
	return nil, "Not enough road space. Collect earlier deliveries or order fewer books."
end

-- Both directions use the delivery tunnel. A semicircle in the gap between
-- plots connects the two lanes without turning across a shop entrance.
local turnLength = math.pi * laneOffset
local turnSeconds = turnLength / 5
local function roadTrip(start, finish, turnZ)
	local straight = if turnZ then (turnZ - start.Z) + (turnZ - finish.Z) else math.abs(finish.Z - start.Z)
	return {start = start, finish = finish, turnZ = turnZ, straight = straight}
end

local function tripSeconds(route, speed)
	return route.straight / speed + (if route.turnZ then math.max(turnSeconds, turnLength / speed) else 0)
end

local function roadPose(route, progress, duration)
	local start, finish, z = route.start, route.finish, route.turnZ
	if not z then
		return start:Lerp(finish, progress), (finish - start).Unit
	end
	-- Use the tangent throughout the bend so the long truck stays within the
	-- asphalt. Reserve time to steer even on a fast mini-truck service.
	local bend = math.min(duration/2, math.max(turnSeconds, duration * turnLength / (route.straight + turnLength)))
	local speed = route.straight / (duration - bend)
	local elapsed = progress * duration
	local inTurn = elapsed - (z - start.Z) / speed
	if inTurn <= 0 then
		return start + Vector3.zAxis * (speed * elapsed), Vector3.zAxis
	elseif inTurn >= bend then
		return finish + Vector3.zAxis * (speed * (duration - elapsed)), -Vector3.zAxis
	end
	local angle = math.pi * inTurn / bend
	local c, s = math.cos(angle), math.sin(angle)
	return Vector3.new((start.X + finish.X)/2 + laneOffset*c, start.Y, z + laneOffset*s), Vector3.new(-s, 0, c)
end

local function getDeliveryRoute(land, plot, vehicleHeight, isTruck)
	local road = land:FindFirstChild("MainRoad")
	local origin = land:GetAttribute("LandOrigin")
	local plotSign = tonumber(plot:GetAttribute("PlotXSign"))
	local centerZ = plot:GetAttribute("PlotCenterZ")
	local depth = plot:GetAttribute("PlotDepth")
	if not road or not road:IsA("BasePart") or typeof(origin) ~= "Vector3"
		or not plotSign or not centerZ or not depth or not plot:GetAttribute("PlotGateCenterZ") then
		return nil, "The delivery route is still loading. Try again."
	end

	local oppositeTunnel
	for _, child in ipairs(land:GetChildren()) do
		if child:IsA("BasePart") and child.Name == "TunnelFloor"
			and child.Position.Z < road.Position.Z
			and (not oppositeTunnel or child.Position.Z < oppositeTunnel.Position.Z) then
			oppositeTunnel = child
		end
	end
	if not oppositeTunnel then
		return nil, "The delivery tunnel is unavailable. Try again."
	end

	local floorY = oppositeTunnel.Position.Y + oppositeTunnel.Size.Y / 2
	local rootY = floorY + vehicleHeight / 2
	local target = deliveryStop(land, plot, isTruck, rootY)
	local tunnelZ = oppositeTunnel.Position.Z - oppositeTunnel.Size.Z/2 + 8
	local start = Vector3.new(origin.X + laneOffset, rootY, tunnelZ)
	local finish = Vector3.new(origin.X - laneOffset, rootY, tunnelZ)
	local turnZ = centerZ + depth/2 + 5
	local inbound = roadTrip(start, target, if plotSign < 0 then turnZ else nil)
	local outbound = roadTrip(target, finish, if plotSign > 0 then turnZ else nil)
	return inbound, outbound
end

local function driveSeconds(land, plot, service)
	local speed = service.driveSpeed
	local stage = deliveryStageSeconds(service)
	if not speed then return stage end
	-- All waypoints share the same height. Measure the route before spawning.
	local route = getDeliveryRoute(land, plot, 0, true)
	if not route then return stage end
	return math.min(stage, tripSeconds(route, speed))
end

local function resumeDeliveryTimer(record, now, land, plot)
	if record.RemainingSeconds then
		-- Preserve progress when resuming a saved order with a different stage duration.
		if type(record.Quantity) == "number" then
			local stage = record.RemainingSeconds - record.DepartureOffset
			local cartons = math.ceil(record.Quantity / cartonCellCount)
			local service = serviceFor(cartons, record.Method)
			local target = driveSeconds(land, plot, service)
			if record.Status == "Preparing" and service.driveSpeed then
				-- Rejoining on another plot can change the drive length. Keep the ETA.
				record.DepartureOffset = record.RemainingSeconds - target
			elseif stage > 0 and math.abs(stage - target) > 0.001 then
				record.RemainingSeconds *= target / stage
				record.DepartureOffset *= target / stage
			end
		end
		record.DepartureAt = now + record.DepartureOffset
		record.ArrivalAt = now + record.RemainingSeconds
		record.EstimatedTime = gameTime(record.RemainingSeconds)
		record.DepartureOffset = nil
		record.RemainingSeconds = nil
	elseif record.Status == "Unloading" or record.Status == "Needs to Sign" then
		record.EstimatedTime = gameTime(0)
	end
end

local function createCarryCarton(character, hand, template, assets, items)
	local carton = template:Clone()
	carton.Name = "CarriedBookDeliveryCarton"
	for _, descendant in ipairs(carton:GetDescendants()) do
		if descendant:GetAttribute("IsCartonBook") == true
			or descendant:IsA("Script") or descendant:IsA("LocalScript")
			or descendant:IsA("ClickDetector") or descendant:IsA("ProximityPrompt") then
			descendant:Destroy()
		end
	end
	local base = carton:FindFirstChild("CartonBase")
	if not base or not base:IsA("BasePart") then
		carton:Destroy()
		return nil, "The delivery carton is unavailable. Try again."
	end
	carton.PrimaryPart = base

	local cellCount = 0
	for _, item in ipairs(items) do
		local source = assets:FindFirstChild(item.Product.Source)
		if not source or not source:IsA("BasePart") then
			carton:Destroy()
			return nil, "A book design is unavailable. Try again."
		end
		local booksToAdd = math.min(item.Quantity, cartonCellCount - cellCount)
		for _ = 1, booksToAdd do
			cellCount += 1
			local x, z = getCellCoordinates(cellCount)
			local book = BookPrint.newStored(source)
			book.Name = "CarriedDeliveryBook_" .. tostring(cellCount)
			book.Anchored = false
			book.CanCollide = false
			book.CanTouch = false
			book.CanQuery = false
			book.Massless = true
			book.CFrame = base.CFrame
				* CFrame.new(x, base.Size.Y / 2 + book.Size.Y / 2, z)
				* CFrame.Angles(0, math.rad(180), 0)
			book:SetAttribute("IsCartonBook", true)
			book:SetAttribute("IsDeliveryCartonBook", true)
			book:SetAttribute("CartonCell", cellCount)
			book:SetAttribute("ShelfBookSource", item.Product.Source)
			book.Parent = carton
		end
		if cellCount >= cartonCellCount then break end
	end

	for _, descendant in ipairs(carton:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.Massless = true
			if descendant ~= base then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = base
				weld.Part1 = descendant
				weld.Parent = descendant
			end
		end
	end

	carton.Parent = character
	carton:PivotTo(hand.CFrame * CFrame.new(0, -0.8, -0.7))
	local handWeld = Instance.new("WeldConstraint")
	handWeld.Part0 = hand
	handWeld.Part1 = base
	handWeld.Parent = base
	return carton
end

local function createDeliveryPerson(player, template, assets, items)
	local description = getRandomFriendDescription(player) or Instance.new("HumanoidDescription")
	local ok, character = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	if description.Parent == nil then
		description:Destroy()
	end
	if not ok or not character then
		warn("Could not create book delivery person for " .. player.Name .. ":", character)
		return nil, "The delivery person is unavailable. Try again."
	end

	character.Name = "BookDeliveryPerson"
	character:SetAttribute("DeliveryOwnerUserId", player.UserId)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local hand = character:FindFirstChild("RightHand")
	if not humanoid or not root or not root:IsA("BasePart") or not hand or not hand:IsA("BasePart") then
		character:Destroy()
		return nil, "The delivery person's rig is incomplete. Try again."
	end
	humanoid.DisplayName = "Book Delivery"
	humanoid.WalkSpeed = 18
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local carton, cartonError = createCarryCarton(character, hand, template, assets, items)
	if not carton then
		character:Destroy()
		return nil, cartonError
	end
	return character, humanoid, root, carton
end

local function createDeliveryBike()
	local furnitureLand = Workspace:WaitForChild("Furnitures", 15)
	local sourceBike = furnitureLand and furnitureLand:WaitForChild("Japanese Bike", 20)
	if not sourceBike or not sourceBike:IsA("Model") then
		return nil, nil, nil, "The delivery bike is unavailable. Try again."
	end
	local basket = sourceBike:WaitForChild("RearBasket", 20)
	if not basket or not basket:IsA("Model") then
		return nil, nil, nil, "The delivery bike's rear basket is unavailable. Try again."
	end

	local bike = sourceBike:Clone()
	bike.Name = "BookDeliveryBike"
	local cartonRelativeToBike = bike:GetPivot():ToObjectSpace(bike.RearBasket:GetPivot())
	for _, child in ipairs(bike:GetChildren()) do
		if child.Name == "BikeDisplayCollider" then
			child:Destroy()
		end
	end
	for _, descendant in ipairs(bike:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	local riderSeat = bike:FindFirstChild("Arifureta31BikeSeat", true)
	if not riderSeat or not riderSeat:IsA("Seat") then
		local boundsCFrame, boundsSize = bike:GetBoundingBox()
		local bikeForward = if boundsSize.X >= boundsSize.Z
			then boundsCFrame.RightVector
			else -boundsCFrame.LookVector
		local saddlePart
		for _, descendant in ipairs(bike:GetDescendants()) do
			if descendant:IsA("BasePart") then
				local name = string.lower(descendant.Name)
				if name == "seat" or name == "saddle" or name == "bikeseat" then
					saddlePart = descendant
					break
				end
			end
		end
		local seatSize = Vector3.new(1.6, 0.27, 1.07)
		local seatPosition = if saddlePart
			then saddlePart.Position + Vector3.new(0, saddlePart.Size.Y / 2 - seatSize.Y / 2 + 0.02, 0)
			else boundsCFrame.Position + Vector3.new(0, -boundsSize.Y * 0.14, 0)
		local fallbackSeat = Instance.new("Seat")
		fallbackSeat.Name = "DeliveryBikeSeat"
		fallbackSeat.Size = seatSize
		fallbackSeat.CFrame = CFrame.lookAt(seatPosition, seatPosition + bikeForward)
		fallbackSeat.Transparency = 1
		fallbackSeat.Anchored = true
		fallbackSeat.CanCollide = false
		fallbackSeat.CanTouch = false
		fallbackSeat.CanQuery = false
		fallbackSeat.Parent = bike
		riderSeat = fallbackSeat
	end
	-- The same anchored rider travels, unloads and signs. A SeatWeld would
	-- tether them to the saddle during the walk to the basket.
	riderSeat.Disabled = true
	riderSeat.CanTouch = false
	return bike, riderSeat, cartonRelativeToBike
end

local function positionDeliveryCartonOnBike(carton, bike, cartonRelativeToBike)
	for _, descendant in ipairs(carton:GetDescendants()) do
		if descendant:IsA("WeldConstraint")
			and ((descendant.Part0 and not descendant.Part0:IsDescendantOf(carton))
				or (descendant.Part1 and not descendant.Part1:IsDescendantOf(carton))) then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end
	carton.Parent = bike
	carton:PivotTo(bike:GetPivot() * cartonRelativeToBike)
end

local function deliveryRiderPose(character, humanoid, riderSeat)
	local waist = character:FindFirstChild("Waist", true)
	local upright = waist and waist:IsA("Motor6D") and waist.C0
	local controls = {}
	local function attachIK(name, chainRootName, endEffectorName, targetName)
		local chainRoot = character:FindFirstChild(chainRootName)
		local endEffector = character:FindFirstChild(endEffectorName)
		local target = riderSeat:FindFirstChild(targetName, true)
		if not chainRoot or not endEffector or not target or not target:IsA("Attachment") then
			warn("Could not align the book delivery rider's " .. name .. " to the bike")
			return
		end
		local control = Instance.new("IKControl")
		control.Name = "DeliveryBike" .. name .. "IK"
		control.Type = Enum.IKControlType.Position
		control.ChainRoot = chainRoot
		control.EndEffector = endEffector
		control.Target = target
		control.Weight = 1
		control.SmoothTime = 0.12
		control.Priority = 10
		control.Parent = humanoid
		table.insert(controls, control)
	end

	attachIK("RightHand", "RightUpperArm", "RightHand", "BikeRightHandTarget")
	attachIK("LeftHand", "LeftUpperArm", "LeftHand", "BikeLeftHandTarget")
	attachIK("LeftFoot", "LeftUpperLeg", "LeftFoot", "BikeLeftFootTarget")
	attachIK("RightFoot", "RightUpperLeg", "RightFoot", "BikeRightFootTarget")
	return function(riding)
		if upright then waist.C0 = if riding then upright * CFrame.Angles(math.rad(-25), 0, 0) else upright end
		for _, control in ipairs(controls) do control.Enabled = riding end
	end
end

local function getVehicleBoundsData(vehicle, isTruck)
	local pivot = vehicle:GetPivot()
	local boundsCFrame, boundsSize = vehicle:GetBoundingBox()
	local forward = if isTruck then boundsCFrame.LookVector elseif boundsSize.X >= boundsSize.Z
		then boundsCFrame.RightVector
		else -boundsCFrame.LookVector
	return {
		BoundsCFrame = boundsCFrame,
		BoundsSize = boundsSize,
		BoundsRelativeToPivot = pivot:ToObjectSpace(boundsCFrame),
		Forward = forward,
	}
end

local function pivotVehicleAtBoundsCenter(vehicle, boundsData, center, heading)
	local sourceHeading = Vector3.new(boundsData.Forward.X, 0, boundsData.Forward.Z).Unit
	local targetHeading = Vector3.new(heading.X, 0, heading.Z).Unit
	local angle = math.atan2(sourceHeading:Cross(targetHeading).Y, sourceHeading:Dot(targetHeading))
	local yaw = CFrame.fromAxisAngle(Vector3.yAxis, angle)
	local boundsRotation = boundsData.BoundsCFrame.Rotation
	local targetBounds = CFrame.new(center) * yaw * boundsRotation
	vehicle:PivotTo(targetBounds * boundsData.BoundsRelativeToPivot:Inverse())
end

local function deliveryMotor(service, emitter)
	local bike = service.name == "Japanese Bike"
	if not bike and service.name ~= "Mini Truck" then return nil end
	local sound = Instance.new("Sound")
	sound.Name = bike and "BicyclePedalling" or "MiniTruckEngine"
	sound.SoundId = bike and "rbxassetid://7453582428" or "rbxassetid://6667206505"
	sound.Volume = bike and 0.38 or 0.28
	sound.PlaybackSpeed = bike and 1 or 0.87
	sound.Looped = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 9
	sound.RollOffMaxDistance = bike and 55 or 85
	sound.Parent = emitter
	return sound
end

local function rideDeliveryRoute(vehicle, humanoid, boundsData, route, motor, departure, arrival)
	local start = departure or Workspace:GetServerTimeNow()
	local finish = arrival or (start + tripSeconds(route, vehicle:GetAttribute("DriveSpeed") or 18))
	local duration = math.max(.001, finish - start)
	local moving = false
	while vehicle.Parent and (not humanoid or (humanoid.Parent and humanoid.Health > 0)) do
		local progress = math.clamp((Workspace:GetServerTimeNow() - start) / duration, 0, 1)
		local center, heading = roadPose(route, progress, duration)
		pivotVehicleAtBoundsCenter(vehicle, boundsData, center, heading)
		if progress >= 1 then
			if motor then motor:Stop() end
			return true
		end
		if motor and not moving and progress > 0 then
			moving = true
			motor:Play()
		end
		task.wait(1 / 30)
	end
	if motor and motor.Parent then motor:Stop() end
	return false
end

local function createDeliveryCarton(player, plot, spawnFrame, template, assets, cartonNumber, books, savedPivot)
	local carton = template:Clone()
	carton.Name = "BookDeliveryCarton_" .. tostring(cartonNumber)
	carton:SetAttribute("IsDeliveryCarton", true)
	carton:SetAttribute("DeliveryOwnerUserId", player.UserId)
	carton:SetAttribute("DeliveryCartonNumber", cartonNumber)
	carton:SetAttribute("DeliveryBookCount", #books)
	carton:SetAttribute("DeliveryReceived", true)
	for _, child in ipairs(carton:GetChildren()) do
		if child:GetAttribute("IsCartonBook") == true then
			child:Destroy()
		end
	end
	local base = carton:FindFirstChild("CartonBase")
	if not base or not base:IsA("BasePart") then
		carton:Destroy()
		return nil, "The delivery carton is unavailable. Try again."
	end
	base.CanQuery = true
	carton:PivotTo(savedPivot or spawnFrame * CFrame.new(0, base.Size.Y / 2, 0))
	-- A nil plot creates an unparented visual for the unloading animation.
	if plot then carton.Parent = plot end

	for index, product in ipairs(books) do
		local cell = product.Cell or index
		local source = assets:FindFirstChild(product.Source)
		if not source or not source:IsA("BasePart") then
			carton:Destroy()
			return nil, "A book design is unavailable. Try again."
		end
		local x, z = getCellCoordinates(cell)
		local book = BookPrint.newStored(source)
		book.Name = "CartonBook_" .. tostring(cell)
		book.Anchored = true
		book.CanCollide = true
		book.CanTouch = false
		book.CanQuery = true
		book.Massless = true
		book.CFrame = base.CFrame
			* CFrame.new(x, base.Size.Y / 2 + book.Size.Y / 2, z)
			* CFrame.Angles(0, math.rad(180), 0)
		book:SetAttribute("IsCartonBook", true)
		book:SetAttribute("IsDeliveryCartonBook", true)
		book:SetAttribute("CartonCell", cell)
		book:SetAttribute("ShelfBookSource", product.Source)
		book:SetAttribute("RentalCount", product.RentalCount)
		book:SetAttribute("DeliveryOwnerUserId", player.UserId)
		book.Parent = carton
	end
	return carton
end

-- Face the gate so the same local poses work on either side of the road.
local function deliveryOrigin(land, plot)
	local origin = land:GetAttribute("LandOrigin")
	local sign = plot:GetAttribute("PlotXSign")
	local x = plot:GetAttribute("PlotGateFrontX")
	local z = plot:GetAttribute("PlotGateCenterZ")
	if not (origin and sign and x and z) then return nil end
	local gate = origin + Vector3.new(x, 0, z)
	return CFrame.lookAt(gate, gate + Vector3.xAxis * sign)
end

local function savedPose(live, model)
	return {live.Origin:ToObjectSpace(model:GetAttribute("CarryHome") or model:GetPivot()):GetComponents()}
end

local function restorePose(origin, pose)
	if type(pose) == "table" and #pose == 12 then
		return origin * CFrame.new(table.unpack(pose))
	end
	return nil
end

-- Save the actual contents, independently of the ten-order history limit.
local function captureCartons(state)
	local live = state.Live
	if not live then return end
	local cartons = {}
	for _, carton in ipairs(live.Cartons) do
		local inInventory = carton:GetAttribute("InInventory") == true
		if not carton.Parent or (carton.Parent ~= live.Plot and not inInventory) then continue end
		local books = {}
		for _, book in ipairs(carton:GetChildren()) do
			if book:GetAttribute("IsDeliveryCartonBook") then
				table.insert(books, {
					Source = book:GetAttribute("ShelfBookSource"),
					Cell = book:GetAttribute("CartonCell"),
					RentalCount = book:GetAttribute("RentalCount"),
				})
			end
		end
		if #books > 0 or inInventory then
			table.insert(cartons, {Books = books, Pose = savedPose(live, carton), InInventory = inInventory})
		end
	end
	state.Cartons = cartons
end

local function trackCarton(player, state, carton)
	local live = state.Live
	table.insert(live.Cartons, carton)
	local function changed(book)
		if book and not book:GetAttribute("IsDeliveryCartonBook") then return end
		if state.Live ~= live or live.Pending then return end
		live.Pending = true
		task.delay(0.75, function()
			if state.Live ~= live then return end
			live.Pending = nil
			captureCartons(state)
			saveDeliveryHistory(player)
		end)
	end
	carton.ChildAdded:Connect(changed)
	carton.ChildRemoved:Connect(changed)
	carton:GetAttributeChangedSignal("InInventory"):Connect(changed)
end

local function detachDelivery(player, state)
	local live = state.Live
	if not live then return end
	local record = outstandingDelivery(player)
	if record then
		pauseDeliveryTimer(record, Workspace:GetServerTimeNow())
		if not state.Closed and player.Parent == Players then
			deliveryHistoryEvent:FireClient(player, "History", deliveryHistoryByPlayer[player])
		end
	end
	captureCartons(state)
	state.Live = nil
	if live.Vehicle then live.Vehicle:Destroy() end
	for _, carton in ipairs(live.Cartons) do carton:Destroy() end
	saveDeliveryHistory(player)
end

local function restoreCartons(player, state, land, plot)
	local origin = deliveryOrigin(land, plot)
	if not origin then return false end
	local cartons = {}
	if #state.Cartons > 0 then
		local template, assets = getCartonTemplate()
		if not template then return false end
		for index, entry in ipairs(state.Cartons) do
			local pivot = restorePose(origin, entry.Pose)
			local slot
			if not pivot then
				-- Legacy saves only stored an array of books.
				local slots = getDeliverySlots(plot, land, 1, nil, {player.Character})
				if not slots then
					for _, spawned in ipairs(cartons) do spawned:Destroy() end
					return false
				end
				slot = slots[1]
			end
			local carton = createDeliveryCarton(player, plot, slot, template, assets, index, entry.Books or entry, pivot)
			if not carton then
				for _, spawned in ipairs(cartons) do spawned:Destroy() end
				return false
			end
			table.insert(cartons, carton)
		end
	end
	state.Live = {Plot = plot, Origin = origin, Cartons = {}}
	for index, carton in ipairs(cartons) do
		trackCarton(player, state, carton)
		if state.Cartons[index].InInventory then CartonCarry.store(player, carton, false) end
	end
	local record = outstandingDelivery(player)
	if record then
		resumeDeliveryTimer(record, Workspace:GetServerTimeNow(), land, plot)
		deliveryHistoryEvent:FireClient(player, "History", deliveryHistoryByPlayer[player])
	end
	return true
end

local function waitForDeliverySignature(player, plot, worker, price, active)
	local interactionPart = worker.HumanoidRootPart
	local humanoid = worker.Humanoid
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SignBookDeliveryPrompt"
	prompt:SetAttribute("RequestOwner", player.UserId)
	prompt.ActionText = "Sign"
	prompt.ObjectText = "Book Delivery"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	local signed, signedBy = false, nil
	local clearSignature
	local function waiting()
		return not signed and active() and interactionPart:IsDescendantOf(Workspace) and humanoid.Health > 0
	end
	local function sign(receivingPlayer, receiver)
		if receivingPlayer ~= player or not waiting() then return end
		local _, currentPlot = getPlayerPlot(player)
		if currentPlot ~= plot then return end
		if receiver and (receiver:GetAttribute("StaffRole") ~= "Receiver"
			or receiver:GetAttribute("StaffOwnerId") ~= player.UserId or not receiver:GetAttribute("ClockedIn")
			or receiver:GetAttribute("Leaving") or not receiver:IsDescendantOf(plot)) then return end
		local character = receiver or player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - interactionPart.Position).Magnitude > prompt.MaxActivationDistance then return end
		if price > 0 and (tonumber(player:GetAttribute("Yen")) or 0) < price then
			local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
			if notice then notice:FireClient(player, "Not enough Yen to receive this delivery.", 3) end
			return
		end
		signedBy = receiver
		signed = true
		prompt.Enabled = false
		clearSignature()
		return true
	end
	clearSignature = Receiver.awaitSignature(player, plot, interactionPart, sign, price)
	prompt.Triggered:Connect(sign)
	prompt.Parent = interactionPart
	while waiting() do task.wait(.1) end
	clearSignature()
	prompt:Destroy()
	return signed, signedBy
end

-- Use the same packing list for the vehicle and the cartons released after signing.
local function packDelivery(items)
	local manifest = {}
	for _, item in ipairs(items) do
		for _ = 1, item.Quantity do
			if #manifest == 0 or #manifest[#manifest] == cartonCellCount then
				table.insert(manifest, {})
			end
			table.insert(manifest[#manifest], {Source = item.Product.Source})
		end
	end
	return manifest
end

local function createDelivery(player, items, totalQuantity, deliveryRecord, state, live)
	local land, plot = getPlayerPlot(player)
	if not plot or plot ~= live.Plot or state.Live ~= live then
		return false, "Claim your plot before ordering books."
	end
	local template, assets = getCartonTemplate()
	if not template then
		return false, "The delivery carton is still loading. Try again."
	end

	local manifest = packDelivery(items)
	local cartonCount = #manifest
	local service = serviceFor(cartonCount, deliveryRecord.Method)
	local method = service.name
	local isTruck = service ~= services[1]
	if deliveryRecord.Method ~= method then
		deliveryRecord.Method = method
		deliveryRecord.RiderPose = nil
	end
	local vehicle, riderSeat, cartonRelativeToBike, character, humanoid, root, carriedCarton
	if isTruck then
		vehicle = require(ReplicatedStorage:WaitForChild("MiniTruck"))(template, manifest, service)
		vehicle:SetAttribute("DeliveryOwnerUserId", player.UserId)
		vehicle:SetAttribute("DriveSpeed", service.driveSpeed)
		root = vehicle.Cab
		carriedCarton = vehicle.DisplayCargo
	else
		local bikeError
		vehicle, riderSeat, cartonRelativeToBike, bikeError = createDeliveryBike()
		if not vehicle then return false, bikeError end
		character, humanoid, root, carriedCarton = createDeliveryPerson(player, template, assets, items)
		if not character then
			vehicle:Destroy()
			return false, humanoid
		end
	end
	if state.Live ~= live or player.Parent ~= Players then
		if character then character:Destroy() end
		vehicle:Destroy()
		return false, "Delivery paused."
	end
	local boundsData = getVehicleBoundsData(vehicle, isTruck)
	local route, returnRoute = getDeliveryRoute(land, plot, boundsData.BoundsSize.Y, isTruck)
	if not route then
		if character then character:Destroy() end
		vehicle:Destroy()
		return false, returnRoute
	end
	local unloaded = deliveryRecord.Status == "Needs to Sign"
	local arrived = unloaded or deliveryRecord.Status == "Unloading"
	local waiting = arrived or (deliveryRecord.ArrivalAt and Workspace:GetServerTimeNow() >= deliveryRecord.ArrivalAt)
	local start, startDirection = roadPose(route, if waiting then 1 else 0, 1)
	live.Vehicle = vehicle
	vehicle.Parent = Workspace
	-- Recalculate parking on every claim. Older saves faced the shop, and a
	-- player can resume on the opposite side of the street.
	pivotVehicleAtBoundsCenter(vehicle, boundsData, start, startDirection)
	local crew
	if isTruck then
		crew = Unload.boardPassenger(vehicle)
	else
		positionDeliveryCartonOnBike(carriedCarton, vehicle, cartonRelativeToBike)
		local lower = carriedCarton
		lower.Name = "Carton1"
		local cargo = Instance.new("Folder")
		cargo.Name = "DisplayCargo"
		cargo.Parent = vehicle
		lower.Parent = cargo
		if manifest[2] then
			local upper, reason = createDeliveryCarton(player, nil, CFrame.identity, template, assets, 2, manifest[2])
			if not upper then
				character:Destroy()
				vehicle:Destroy()
				return false, reason
			end
			Unload.prepareVisual(upper)
			upper.Name = "Carton2"
			upper:PivotTo(lower:GetPivot() * CFrame.new(0, lower:GetExtentsSize().Y + .01, 0))
			upper.Parent = cargo
		end
		carriedCarton = cargo
		crew = Unload.boardPassenger(vehicle, character, riderSeat, deliveryRiderPose(character, humanoid, riderSeat))
	end
	local motor = deliveryMotor(service, riderSeat or root)
	if not waiting and not rideDeliveryRoute(vehicle, humanoid, boundsData, route, motor, deliveryRecord.DepartureAt, deliveryRecord.ArrivalAt) then
		if character then character:Destroy() end
		vehicle:Destroy()
		return false, "The delivery person could not reach your plot. Try again."
	end
	if state.Live ~= live or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId or plot.Parent ~= land then
		vehicle:Destroy()
		return false, "Your plot changed before the delivery arrived. Try again."
	end
	local function active()
		return state.Live == live and vehicle.Parent ~= nil and player.Parent == Players
			and plot.Parent == land and plot:GetAttribute("OwnerUserId") == player.UserId
	end
	if not arrived then
		land1SoundEffect:FireClient(player, "DeliveryArrived", service.name)
		updateDeliveryStatus(player, deliveryRecord.Id, "Unloading")
	end

	-- Never publish inventory while unloading or waiting for a signature.
	-- Recheck the same spots at commit in case someone moved another carton.
	local function waitForSpace(landedSlots)
		while active() do
			local slots, result = getDeliverySlots(plot, land, cartonCount, route.finish, {player.Character, vehicle}, landedSlots)
			if slots then
				live.DeliveryIssue = nil
				return slots, result
			end
			if not live.DeliveryIssue then
				local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
				if notice then notice:FireClient(player, result, 5) end
			end
			live.DeliveryIssue = result
			task.wait(1)
		end
	end
	local slots = waitForSpace()
	if not slots then
		vehicle:Destroy()
		return false, "Delivery paused."
	end
	local function makeVisual(index)
		return createDeliveryCarton(player, nil, slots[index], template, assets, index, manifest[index])
	end
	local function landed(position)
		land1SoundEffect:FireClient(player, "DeliveryBookDrop", position)
	end
	local board = Unload.play(vehicle, carriedCarton, crew, slots, active, makeVisual, landed, player, plot, unloaded)
	if not board or not active() then
		vehicle:Destroy()
		return false, "Delivery paused."
	end
	if not unloaded then updateDeliveryStatus(player, deliveryRecord.Id, "Needs to Sign") end
	-- Only orders created before upfront payment still owe Yen at delivery.
	local legacyDue = if deliveryRecord.PaidAtOrder then 0 else deliveryRecord.Price
	local signed, receiver = waitForDeliverySignature(player, plot, crew.worker, legacyDue, active)
	if not signed or not active() then
		vehicle:Destroy()
		return false, "Delivery paused."
	end
	local clear, replaced = waitForSpace(slots)
	if not clear or not active() or (legacyDue > 0 and (player:GetAttribute("Yen") or 0) < legacyDue) then
		vehicle:Destroy()
		return false, "Delivery paused."
	end
	local spawnedCartons = {}
	for cartonNumber, books in ipairs(manifest) do
		local carton, message = createDeliveryCarton(player, plot, slots[cartonNumber], template, assets, cartonNumber, books)
		if not carton then
			for _, spawnedCarton in ipairs(spawnedCartons) do spawnedCarton:Destroy() end
			vehicle:Destroy()
			return false, message
		end
		table.insert(spawnedCartons, carton)
	end
	vehicle.UnloadingCartons:Destroy()
	for carton in pairs(replaced) do
		carton:Destroy()
	end
	for _, carton in ipairs(spawnedCartons) do trackCarton(player, state, carton) end
	captureCartons(state)
	if legacyDue > 0 then
		if receiver then Receiver.recordSpend(receiver, legacyDue) end
		player:SetAttribute("Yen", player:GetAttribute("Yen") - legacyDue)
	end
	deliveryRecord.Items = nil
	deliveryRecord.RiderPose = nil
	deliveryRecord.DeliveredTime = gameTime(0)
	updateDeliveryStatus(player, deliveryRecord.Id, "Delivered")
	live.Vehicle = nil
	land1SoundEffect:FireClient(player, "DeliveryComplete")

	-- Returning to the seat is cosmetic. A cancelled departure must never
	-- retry a delivery whose signed inventory was already committed.
	task.spawn(function()
		local ok, err = pcall(function()
			board()
			if active() then rideDeliveryRoute(vehicle, humanoid, boundsData, returnRoute, motor) end
		end)
		if not ok and active() then warn("Delivery departure interrupted", err) end
		vehicle:Destroy()
	end)
	return true, "Delivered " .. tostring(totalQuantity) .. " books in " .. tostring(cartonCount) .. " cartons."
end

local function runDelivery(player, state, live, record, items)
	local ok, delivered, message = pcall(createDelivery, player, items, record.Quantity, record, state, live)
	if not ok then
		warn("Delivery failed for", player.UserId, delivered)
		if live.Vehicle then live.Vehicle:Destroy() end
		return false, "Delivery could not start. Try again."
	end
	return delivered, message
end

-- A failed validation, purchase or delivery must never block the next order.
local function withOrderLock(player, operation, ...)
	if orderLocks[player] then return false, ACTIVE_DELIVERY_MESSAGE end
	orderLocks[player] = true
	local ok, success, message = xpcall(operation, debug.traceback, ...)
	orderLocks[player] = nil
	if not ok then
		warn("Book order failed for", player.UserId, success)
		return false, "Order interrupted. Please try again."
	end
	return success, message
end

local function commitOrder(player, itemNameOrItems, quantity, titleLimit, chargeShift, method)
	local state = deliveryStates[player]
	local live = state and state.Live
	local land, plot = getPlayerPlot(player)
	if not plot then return false, "Claim your plot before ordering books." end
	if not live or live.Plot ~= plot then return false, "Your deliveries are still loading." end
	if outstandingDelivery(player) then
		return false, ACTIVE_DELIVERY_MESSAGE
	end

	local items, totalCost, totalQuantity = normalizeOrderRequest(itemNameOrItems, quantity, titleLimit)
	if not items then
		return false, totalCost
	end
	for _, item in ipairs(items) do
		local entry = bookTypes[products[item.Name].Type]
		if not entry or player:GetAttribute(entry.Attribute) ~= true then
			return false, "Unlock the book type before ordering " .. item.Name .. "."
		end
	end
	local cartons = math.ceil(totalQuantity / cartonCellCount)
	if cartons > maxCartons then
		return false, "Maximum 15 cartons (360 books) per delivery. Split this order into smaller trips."
	end
	local service = serviceFor(cartons, method)
	if method ~= nil and service.name ~= method then
		return false, "Choose an available vehicle that fits your order."
	end
	local stop = deliveryStop(land, plot, service ~= services[1], 0)
	if not stop then return false, "Your delivery area is still loading." end
	local slots, reason = getDeliverySlots(plot, land, cartons, stop, {player.Character})
	if not slots then return false, reason end
	local history = deliveryHistoryByPlayer[player]
	if not history or state.Live ~= live or player.Parent ~= Players then
		return false, "Your deliveries are still loading."
	end
	local yen = tonumber(player:GetAttribute("Yen"))
	if not yen then
		return false, "Your Yen balance is unavailable."
	end
	if yen < totalCost then
		return false, "Not enough Yen."
	end
	local productNames = {}
	for _, item in ipairs(items) do
		table.insert(productNames, item.Name)
	end
	deliverySequence += 1
	local now = Workspace:GetServerTimeNow()
	local duration = deliveryStageSeconds(service) * 2
	local deliveryRecord = {
		Id = tostring(player.UserId) .. "-" .. tostring(os.time()) .. "-" .. tostring(deliverySequence),
		Method = service.name,
		Products = table.concat(productNames, ", "),
		Items = normalizeSavedCart(items, titleLimit),
		Quantity = totalQuantity,
		Price = totalCost,
		PaidAtOrder = true,
		Status = "Preparing",
		CreatedAt = now,
		DepartureAt = now + duration - driveSeconds(land, plot, service),
		ArrivalAt = now + duration,
		EstimatedTime = gameTime(duration),
	}
	-- Commit the shift expense alongside the purchase before the history save yields.
	if chargeShift and not chargeShift(totalCost) then
		return false, "Shift ended or budget changed."
	end
	table.insert(history, deliveryRecord)
	player:SetAttribute("Yen", yen - totalCost)
	while #history > 10 do
		table.remove(history, 1)
	end
	deliveryHistoryEvent:FireClient(player, "History", history)
	saveDeliveryHistory(player)

	return true, "Your order is being prepared."
end

local function placeOrder(player, items, quantity, titleLimit, chargeShift, method)
	return withOrderLock(player, commitOrder, player, items, quantity, titleLimit, chargeShift, method)
end

orderFunction:SetAttribute("BooksPerCarton", cartonCellCount)
orderFunction.OnServerInvoke = function(player, items, quantity, method)
	return placeOrder(player, items, quantity, maxBookTypesPerOrder, nil, method)
end
Receiver.configure({
	notify = function(player, action, data)
		deliveryHistoryEvent:FireClient(player, action, data)
	end,
	quote = function(player, plot, items)
		local land, current = getPlayerPlot(player)
		if current ~= plot then return end
		while #items > 0 do
			local normalized, cost, count = normalizeOrderRequest(items, nil, maxReceiverTitles)
			if not normalized then return end
			local cartons = math.ceil(count / cartonCellCount)
			local stop = deliveryStop(land, plot, serviceFor(cartons) ~= services[1], 0)
			if stop and getDeliverySlots(plot, land, cartons, stop, {player.Character}) then
				return cost, cartons
			end
			if cartons <= 1 then return end
			while #items * packQuantity > (cartons - 1) * cartonCellCount do table.remove(items) end
		end
	end,
	stock = getBookStock,
	order = function(player, items, chargeShift)
		return placeOrder(player, items, nil, maxReceiverTitles, chargeShift)
	end,
	cartonCapacity = cartonCellCount,
	maxTitles = maxReceiverTitles,
	prices = bookPrices,
	types = bookTypes,
	available = function(player, plot)
		local state = deliveryStates[player]
		if not state or state.Closed or not state.Live or state.Live.Plot ~= plot
			or not deliveryHistoryByPlayer[player] then
			return nil, "Loading deliveries"
		end
		local delivery = outstandingDelivery(player)
		if delivery then return nil, state.Live.DeliveryIssue or delivery.Status end
		return deliveryHistoryByPlayer[player]
	end,
})

local function watchDeliveries(player)
	while player.Parent == Players and not getDeliveryHistory(player) do task.wait(5) end
	local state = deliveryStates[player]
	if not state or player.Parent ~= Players then return end
	local function checkPlot()
		local _, plot = getPlayerPlot(player)
		if state.Live and state.Live.Plot ~= plot then detachDelivery(player, state) end
	end
	player:GetAttributeChangedSignal("ClaimedPlot"):Connect(checkPlot)
	while player.Parent == Players and not state.Closed do
		checkPlot()
		local land, plot = getPlayerPlot(player)
		if plot and player:GetAttribute("Land1ProgressReady") and land:GetAttribute("Land1Ready") then
			if not state.Live then restoreCartons(player, state, land, plot) end
			local live = state.Live
			local record = live and not orderLocks[player] and outstandingDelivery(player)
			if record and record.Status == "Preparing" then
				if Workspace:GetServerTimeNow() < record.DepartureAt then
					task.wait(math.clamp(record.DepartureAt - Workspace:GetServerTimeNow(), 0.05, 1))
					continue
				end
				updateDeliveryStatus(player, record.Id, "In Transit")
			end
			if record and os.clock() >= (live.RetryAt or 0) then
				local items, _, count = normalizeOrderRequest(record.Items, nil, maxReceiverTitles)
				if not items or count ~= record.Quantity or type(record.Price) ~= "number" then
					updateDeliveryStatus(player, record.Id, "Cancelled")
				else
					task.spawn(function()
						live.DeliveryIssue = nil
						local delivered, reason = withOrderLock(player, runDelivery, player, state, live, record, items)
						if not delivered then
							live.DeliveryIssue = reason or "Retrying delivery"
							live.RetryAt = os.clock() + 5
						elseif player.Parent == Players then
							deliveryHistoryEvent:FireClient(player, "DeliverySigned", items)
						end
					end)
				end
			end
		end
		task.wait(1)
	end
end

Players.PlayerAdded:Connect(watchDeliveries)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(watchDeliveries, player)
end

local resetOrders = Instance.new("BindableFunction")
resetOrders.Name = "ResetSavedBookOrders"
resetOrders.OnInvoke = function(player)
	local history = getDeliveryHistory(player)
	if not history then return false, "Delivery history unavailable" end
	local state = deliveryStates[player]
	detachDelivery(player, state)
	state.Cartons = {}
	table.clear(history)
	bookCartByPlayer[player] = {}
	bookCartLoaded[player] = true
	deliveryHistoryEvent:FireClient(player, "Reset", {})
	while bookCartSaveStates[player] or deliveryHistoryLocks[player] do task.wait() end
	local key = "Player_" .. tostring(player.UserId)
	local cartOk, cartError = pcall(function() bookCartStore:RemoveAsync(key) end)
	deliveryHistoryStore:RemoveAsync(key)
	return cartOk, cartError
end
resetOrders.Parent = ReplicatedStorage

local function closeDeliveries(player)
	local state = deliveryStates[player]
	if not state or state.Closed then return end
	state.Closed = true
	detachDelivery(player, state)
end

Players.PlayerRemoving:Connect(function(player)
	closeDeliveries(player)
	orderLocks[player] = nil
	friendLists[player] = nil
	if bookCartLoaded[player] then
		persistBookCart(player, bookCartByPlayer[player])
	end
	bookCartByPlayer[player] = nil
	bookCartLoaded[player] = nil
	local descriptions = friendDescriptions[player]
	if descriptions then
		for _, description in pairs(descriptions) do
			description:Destroy()
		end
		friendDescriptions[player] = nil
	end
	while deliveryHistoryLocks[player] do task.wait(0.1) end
	deliveryHistoryByPlayer[player] = nil
	deliveryStates[player] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		closeDeliveries(player)
		if bookCartLoaded[player] then
			persistBookCart(player, bookCartByPlayer[player])
		end
	end
	local deadline = os.clock() + 25
	while (next(bookCartSaveStates) or next(deliveryHistoryLocks)) and os.clock() < deadline do
		task.wait(0.1)
	end
end)
