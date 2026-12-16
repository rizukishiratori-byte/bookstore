local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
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

local weeklyMagazineName = "Japan Life " .. utf8.char(0x2014) .. " Weekly Magazine"
local products = {
	[weeklyMagazineName] = {Price = 2400, Source = "MagazineCover"},
	["Morning Sun Newspaper"] = {Price = 2400, Source = "Newspaper"},
	["Tokyo Times"] = {Price = 3000, Source = "TokyoTimesNewspaper"},
	["Mainichi News"] = {Price = 4200, Source = "MainichiNewspaper"},
}
local packQuantity = 12
local maxOrderQuantity = 1200
local maxBookTypesPerOrder = 4
local orderLocks = {}
local friendLists = {}
local friendDescriptions = {}

local function normalizeSavedCart(rawCart)
	if type(rawCart) ~= "table" then
		return {}
	end
	local normalized = {}
	local seen = {}
	for index = 1, math.min(#rawCart, maxBookTypesPerOrder) do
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

local function getDeliveryHistory(player)
	local history = deliveryHistoryByPlayer[player]
	if history then
		return history
	end
	history = {}
	deliveryHistoryByPlayer[player] = history
	local ok, saved = pcall(function()
		return deliveryHistoryStore:GetAsync("Player_" .. tostring(player.UserId))
	end)
	if ok and type(saved) == "table" then
		for index = 1, #saved do
			if type(saved[index]) == "table" then
				table.insert(history, saved[index])
			end
		end
		table.sort(history, function(left, right)
			return (tonumber(left.CreatedAt) or 0) < (tonumber(right.CreatedAt) or 0)
		end)
		while #history > 10 do
			table.remove(history, 1)
		end
	end
	deliveryHistoryEvent:FireClient(player, "History", history)
	return history
end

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
			if history then
				pcall(function()
					deliveryHistoryStore:SetAsync("Player_" .. tostring(player.UserId), history)
				end)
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

local function hasOutstandingDelivery(player)
	for _, record in ipairs(getDeliveryHistory(player)) do
		if record.Status == "In Transit" or record.Status == "Needs to Sign" then
			return true
		end
	end
	return false
end

local function removeDeliveryRecord(player, recordId)
	local history = getDeliveryHistory(player)
	for index, record in ipairs(history) do
		if record.Id == recordId then
			table.remove(history, index)
			deliveryHistoryEvent:FireClient(player, "History", history)
			saveDeliveryHistory(player)
			return
		end
	end
end

local deliverySequence = 0

local orderFunction = ReplicatedStorage:FindFirstChild("OrderBookProduct")
if not orderFunction then
	orderFunction = Instance.new("RemoteFunction")
	orderFunction.Name = "OrderBookProduct"
	orderFunction.Parent = ReplicatedStorage
end

local function normalizeOrderRequest(itemNameOrItems, quantity)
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
	if #requestedItems == 0 or #requestedItems > maxBookTypesPerOrder then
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
		totalCost += product.Price * (itemQuantity / packQuantity)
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

local function getDeliverySlots(plot, land, needed, preferredFrame, ignoredInstances, preferredDirection)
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
	local preferredAdded = false
	local preferredPosition = preferredFrame and preferredFrame.Position
	local function checkSlot(frame)
		local check = frame + Vector3.yAxis * (clearance.Y / 2 + 0.01)
		local blocked, empty = false, nil
		for _, part in ipairs(Workspace:GetPartBoundsInBox(check, clearance, params)) do
			local carton = part.Parent
			if carton.Parent == plot and carton:GetAttribute("IsDeliveryCarton")
				and carton:GetAttribute("DeliveryBookCount") == 0 then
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
	if preferredFrame then
		local offsets = {0}
		for step = 1, 4 do
			table.insert(offsets, step * spacing / 2)
			table.insert(offsets, -step * spacing / 2)
		end
		for _, zOffset in ipairs(offsets) do
			local candidatePosition = preferredFrame.Position + Vector3.new(0, 0, zOffset)
			if checkSlot(CFrame.new(candidatePosition)) then
				preferredAdded = true
				preferredPosition = candidatePosition
				break
			end
		end
		if not preferredAdded then
			return nil, "There is no clear space in front of the delivery rider. Clear the area and try again."
		end
		if #slots == needed then return slots, replaced end
		-- Keep multi-carton orders grouped by the rider's release point.
		local forward = preferredDirection or Vector3.xAxis
		forward = Vector3.new(forward.X, 0, forward.Z)
		if forward.Magnitude < 0.001 then
			forward = Vector3.xAxis
		else
			forward = forward.Unit
		end
		local side = Vector3.new(-forward.Z, 0, forward.X)
		local maxSteps = math.ceil(math.sqrt(needed))
		local sideSteps = {0}
		for step = 1, maxSteps do
			table.insert(sideSteps, step)
			table.insert(sideSteps, -step)
		end
		for forwardStep = 0, maxSteps do
			for _, sideStep in ipairs(sideSteps) do
				if forwardStep == 0 and sideStep == 0 then
					continue
				end
				local candidatePosition = preferredPosition
					+ forward * (forwardStep * spacing)
					+ side * (sideStep * spacing)
				if math.abs(candidatePosition.X - road.Position.X) > road.Size.X / 2 - spacing / 2
					or math.abs(candidatePosition.Z - centerZ) > halfRow * spacing then
					continue
				end
				if checkSlot(CFrame.new(candidatePosition)) and #slots == needed then
					return slots, replaced
				end
			end
		end
		return nil, "Not enough clear space near the delivery rider. Clear the release area and try again."
	end
	for offset = road.Size.X / 2 - 1.75, spacing / 2, -spacing do
		local x = road.Position.X + sign * offset
		for index = 0, halfRow * 2 do
			local column = math.ceil(index / 2) * (if index % 2 == 1 then 1 else -1)
			-- Leave the usual customer approach clear even on large orders.
			local z = centerZ + sign * column * spacing
			if math.abs(z - approachZ) < 3 then continue end
			local frame = CFrame.new(x, surfaceY, z)
			if preferredAdded
				and math.abs(frame.Position.X - preferredPosition.X) < spacing
				and math.abs(frame.Position.Z - preferredPosition.Z) < spacing then
				continue
			end
			checkSlot(frame)
			if #slots == needed then return slots, replaced end
		end
	end
	return nil, "Not enough road space. Collect earlier deliveries or order fewer books."
end

local function appendWaypoints(points, startPoint, endPoint)
	local distance = (endPoint - startPoint).Magnitude
	local steps = math.ceil(distance / 18)
	for step = 1, steps do
		table.insert(points, startPoint:Lerp(endPoint, step / steps))
	end
end

local function getDeliveryRoute(land, plot, humanoid, root, vehicleBoundsSize)
	local road = land:FindFirstChild("MainRoad")
	local origin = land:GetAttribute("LandOrigin")
	local plotSign = tonumber(plot:GetAttribute("PlotXSign"))
	local gateFrontX = tonumber(plot:GetAttribute("PlotGateFrontX"))
	local gateCenterZ = tonumber(plot:GetAttribute("PlotGateCenterZ"))
	if not road or not road:IsA("BasePart") or typeof(origin) ~= "Vector3"
		or not plotSign or not gateFrontX or not gateCenterZ then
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
	local rootY = if vehicleBoundsSize
		then floorY + vehicleBoundsSize.Y / 2
		else floorY + humanoid.HipHeight + root.Size.Y / 2
	local start = Vector3.new(
		road.Position.X,
		rootY,
		oppositeTunnel.Position.Z - oppositeTunnel.Size.Z / 2 + 4
	)
	local roadEntry = Vector3.new(
		road.Position.X,
		rootY,
		road.Position.Z - road.Size.Z / 2 + 4
	)
	local target = Vector3.new(
		origin.X + gateFrontX - plotSign * 6,
		rootY,
		origin.Z + gateCenterZ
	)

	local points = {start}
	appendWaypoints(points, start, roadEntry)
	local alongRoad = Vector3.new(roadEntry.X, rootY, target.Z)
	appendWaypoints(points, roadEntry, alongRoad)
	appendWaypoints(points, alongRoad, target)
	return points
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
			local book = source:Clone()
			book.Name = "CarriedDeliveryBook_" .. tostring(cellCount)
			for _, descendant in ipairs(book:GetDescendants()) do
				if descendant:IsA("BillboardGui") then
					descendant:Destroy()
				end
			end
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

local function placeCharacterAtRoot(character, root, rootCFrame)
	local pivotToRoot = character:GetPivot():ToObjectSpace(root.CFrame)
	character:PivotTo(rootCFrame * pivotToRoot:Inverse())
end

local function createDeliveryBike()
	local furnitureLand = Workspace:WaitForChild("Furnitures", 15)
	local sourceBike = furnitureLand and furnitureLand:WaitForChild("Japanese Bike", 20)
	if not sourceBike or not sourceBike:IsA("Model") then
		return nil, nil, nil, "The delivery bike is unavailable. Try again."
	end
	local sourceCarton = sourceBike:WaitForChild("BikeRearCarton", 20)
	if not sourceCarton or not sourceCarton:IsA("Model") then
		return nil, nil, nil, "The delivery bike's carton placement is unavailable. Try again."
	end

	local bike = sourceBike:Clone()
	bike.Name = "BookDeliveryBike"
	local clonedSourceCarton = bike:FindFirstChild("BikeRearCarton")
	if not clonedSourceCarton or not clonedSourceCarton:IsA("Model") then
		bike:Destroy()
		return nil, nil, nil, "The delivery bike's carton placement is unavailable. Try again."
	end
	local cartonRelativeToBike = bike:GetPivot():ToObjectSpace(clonedSourceCarton:GetPivot())
	clonedSourceCarton:Destroy()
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
	if riderSeat and riderSeat:IsA("Seat") then
		riderSeat.CanTouch = true
	else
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
		fallbackSeat.CanTouch = true
		fallbackSeat.CanQuery = false
		fallbackSeat.Parent = bike
		riderSeat = fallbackSeat
	end
	if not riderSeat or not riderSeat:IsA("Seat") then
		bike:Destroy()
		return nil, nil, nil, "The delivery bike seat is unavailable. Try again."
	end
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

local function applyDeliveryRiderPose(character, humanoid, riderSeat)
	local waist = character:FindFirstChild("Waist", true)
	if waist and waist:IsA("Motor6D") then
		waist.C0 *= CFrame.Angles(math.rad(-25), 0, 0)
	else
		warn("Could not lean the book delivery rider forward; the R15 waist joint is missing")
	end
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0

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
	end

	attachIK("RightHand", "RightUpperArm", "RightHand", "BikeRightHandTarget")
	attachIK("LeftHand", "LeftUpperArm", "LeftHand", "BikeLeftHandTarget")
	attachIK("LeftFoot", "LeftUpperLeg", "LeftFoot", "BikeLeftFootTarget")
	attachIK("RightFoot", "RightUpperLeg", "RightFoot", "BikeRightFootTarget")
end

local function getBikeBoundsData(bike)
	local pivot = bike:GetPivot()
	local boundsCFrame, boundsSize = bike:GetBoundingBox()
	local bikeForward = if boundsSize.X >= boundsSize.Z
		then boundsCFrame.RightVector
		else -boundsCFrame.LookVector
	return {
		BoundsCFrame = boundsCFrame,
		BoundsSize = boundsSize,
		BoundsRelativeToPivot = pivot:ToObjectSpace(boundsCFrame),
		Forward = bikeForward,
	}
end

local function getFrontDeliverySlot(land, plot, route, riderRoot, cartonTemplate)
	local road = land:FindFirstChild("MainRoad")
	local plotSign = tonumber(plot:GetAttribute("PlotXSign"))
	if not road or not road:IsA("BasePart") or not plotSign then
		return nil
	end
	local _, cartonBoundsSize = cartonTemplate:GetBoundingBox()
	local routeHeading = route[#route] - route[#route - 1]
	local deliveryForward = Vector3.new(routeHeading.X, 0, routeHeading.Z)
	if deliveryForward.Magnitude < 0.001 then
		deliveryForward = Vector3.xAxis * plotSign
	else
		deliveryForward = deliveryForward.Unit
	end
	local riderFrontExtent = math.abs(deliveryForward.X) * riderRoot.Size.X / 2
		+ math.abs(deliveryForward.Z) * riderRoot.Size.Z / 2
	local cartonFrontExtent = math.abs(deliveryForward.X) * cartonBoundsSize.X / 2
		+ math.abs(deliveryForward.Z) * cartonBoundsSize.Z / 2
	local distanceInFront = riderFrontExtent + cartonFrontExtent + 0.3
	local cartonPosition = riderRoot.Position + deliveryForward * distanceInFront
	return CFrame.new(
		cartonPosition.X,
		road.Position.Y + road.Size.Y / 2,
		cartonPosition.Z
	)
end

local function pivotBikeAtBoundsCenter(bike, boundsData, center, heading)
	local sourceHeading = Vector3.new(boundsData.Forward.X, 0, boundsData.Forward.Z).Unit
	local targetHeading = Vector3.new(heading.X, 0, heading.Z).Unit
	local angle = math.atan2(sourceHeading:Cross(targetHeading).Y, sourceHeading:Dot(targetHeading))
	local yaw = CFrame.fromAxisAngle(Vector3.yAxis, angle)
	local boundsRotation = boundsData.BoundsCFrame.Rotation
	local targetBounds = CFrame.new(center) * yaw * boundsRotation
	bike:PivotTo(targetBounds * boundsData.BoundsRelativeToPivot:Inverse())
end

local function rideDeliveryRoute(bike, humanoid, boundsData, points)
	local firstHeading = points[2] - points[1]
	pivotBikeAtBoundsCenter(bike, boundsData, points[1], firstHeading)
	for index = 2, #points do
		if not bike.Parent or not humanoid.Parent or humanoid.Health <= 0 then
			return false
		end
		local startPoint = points[index - 1]
		local endPoint = points[index]
		local distance = (endPoint - startPoint).Magnitude
		local steps = math.max(1, math.ceil(distance / (18 / 30)))
		local heading = endPoint - startPoint
		for step = 1, steps do
			if not bike.Parent or not humanoid.Parent or humanoid.Health <= 0 then
				return false
			end
			pivotBikeAtBoundsCenter(bike, boundsData, startPoint:Lerp(endPoint, step / steps), heading)
			task.wait(1 / 30)
		end
	end
	return true
end

local function createDeliveryCarton(player, plot, spawnFrame, template, assets, cartonNumber, books)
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
	carton:PivotTo(spawnFrame * CFrame.new(0, base.Size.Y / 2, 0))
	carton.Parent = plot

	for cell, product in ipairs(books) do
		local source = assets:FindFirstChild(product.Source)
		if not source or not source:IsA("BasePart") then
			carton:Destroy()
			return nil, "A book design is unavailable. Try again."
		end
		local x, z = getCellCoordinates(cell)
		local book = source:Clone()
		book.Name = "CartonBook_" .. tostring(cell)
		for _, descendant in ipairs(book:GetDescendants()) do
			if descendant:IsA("BillboardGui") then
				descendant:Destroy()
			end
		end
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
		book:SetAttribute("DeliveryOwnerUserId", player.UserId)
		book.Parent = carton
	end
	return carton
end

local function waitForDeliverySignature(player, land, plot, deliveryModel, interactionPart, humanoid)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SignBookDeliveryPrompt"
	prompt.ActionText = "Sign"
	prompt.ObjectText = "Book Delivery"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = interactionPart
	local signed = false
	prompt.Triggered:Connect(function(receivingPlayer)
		if signed or receivingPlayer.UserId ~= player.UserId or not deliveryModel:IsDescendantOf(Workspace) then
			return
		end
		local currentLand, currentPlot = getPlayerPlot(receivingPlayer)
		if currentLand ~= land or currentPlot ~= plot then
			return
		end
		signed = true
		prompt.Enabled = false
	end)
	while not signed and deliveryModel:IsDescendantOf(Workspace)
		and humanoid.Health > 0 and player.Parent == Players
		and plot.Parent == land and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId do
		task.wait(0.1)
	end
	prompt:Destroy()
	return signed
end

local function createDelivery(player, items, totalQuantity, deliveryRecord)
	local land, plot = getPlayerPlot(player)
	if not plot then
		return false, "Claim your plot before ordering books."
	end
	local template, assets = getCartonTemplate()
	if not template then
		return false, "The delivery carton is still loading. Try again."
	end

	local bike, riderSeat, cartonRelativeToBike, bikeError = createDeliveryBike()
	if not bike then
		return false, bikeError
	end
	local character, personOrError, root, carriedCarton = createDeliveryPerson(
		player,
		template,
		assets,
		items
	)
	if not character then
		bike:Destroy()
		return false, personOrError
	end
	local humanoid = personOrError
	local boundsData = getBikeBoundsData(bike)
	local route, routeError = getDeliveryRoute(land, plot, humanoid, root, boundsData.BoundsSize)
	if not route then
		character:Destroy()
		bike:Destroy()
		return false, routeError
	end
	local cartonCount = math.ceil(totalQuantity / cartonCellCount)
	local availableSlots, slotsError = getDeliverySlots(
		plot,
		land,
		cartonCount,
		nil,
		player.Character and {player.Character} or {}
	)
	if not availableSlots then
		character:Destroy()
		bike:Destroy()
		return false, slotsError
	end
	bike.Parent = Workspace
	local startDirection = route[2] - route[1]
	pivotBikeAtBoundsCenter(bike, boundsData, route[1], startDirection)
	positionDeliveryCartonOnBike(carriedCarton, bike, cartonRelativeToBike)
	applyDeliveryRiderPose(character, humanoid, riderSeat)
	placeCharacterAtRoot(character, root, riderSeat.CFrame * CFrame.new(0, 2, 0))
	character.Parent = Workspace
	riderSeat:Sit(humanoid)
	character.Parent = bike
	task.wait()
	if riderSeat.Occupant ~= humanoid then
		bike:Destroy()
		return false, "The delivery rider could not mount the bike. Try again."
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local sitAnimation = Instance.new("Animation")
		sitAnimation.AnimationId = "rbxassetid://2506281703"
		local animationOk, sitTrack = pcall(function()
			return animator:LoadAnimation(sitAnimation)
		end)
		sitAnimation:Destroy()
		if animationOk then
			sitTrack.Priority = Enum.AnimationPriority.Action
			sitTrack.Looped = true
			sitTrack:Play(0.15)
		else
			warn("Could not load the book delivery bike riding animation:", sitTrack)
		end
	end
	if not rideDeliveryRoute(bike, humanoid, boundsData, route) then
		character:Destroy()
		bike:Destroy()
		return false, "The delivery person could not reach your plot. Try again."
	end
	if tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId or plot.Parent ~= land then
		bike:Destroy()
		return false, "Your plot changed before the delivery arrived. Try again."
	end
	local preferredSlot = getFrontDeliverySlot(land, plot, route, root, template)
	local deliveryDirection = route[#route] - route[#route - 1]
	local slots, replaced = getDeliverySlots(
		plot,
		land,
		cartonCount,
		preferredSlot,
		player.Character and {player.Character} or {},
		deliveryDirection
	)
	if not slots then
		bike:Destroy()
		return false, replaced
	end
	land1SoundEffect:FireClient(player, "DeliveryArrived")
	updateDeliveryStatus(player, deliveryRecord.Id, "Needs to Sign")
	if not waitForDeliverySignature(player, land, plot, bike, root, humanoid) then
		bike:Destroy()
		return false, "The delivery was interrupted before it was signed. Try again."
	end
	updateDeliveryStatus(player, deliveryRecord.Id, "Delivered")
	carriedCarton:Destroy()

	local spawnedCartons = {}
	local itemIndex = 1
	local remainingForItem = items[1].Quantity
	local cartonNumber = 0
	while itemIndex <= #items do
		cartonNumber += 1
		local books = {}
		while #books < cartonCellCount and itemIndex <= #items do
			table.insert(books, {Source = items[itemIndex].Product.Source})
			remainingForItem -= 1
			if remainingForItem <= 0 then
				itemIndex += 1
				remainingForItem = if items[itemIndex] then items[itemIndex].Quantity else 0
			end
		end
		local carton, message = createDeliveryCarton(
			player,
			plot,
			slots[cartonNumber],
			template,
			assets,
			cartonNumber,
			books
		)
		if not carton then
			for _, spawnedCarton in ipairs(spawnedCartons) do
				spawnedCarton:Destroy()
			end
			bike:Destroy()
			return false, message
		end
		table.insert(spawnedCartons, carton)
		land1SoundEffect:FireClient(player, "DeliveryBookDrop", carton:GetPivot().Position)
	end
	for carton in pairs(replaced) do
		carton:Destroy()
	end
	land1SoundEffect:FireClient(player, "DeliveryComplete")

	local returnRoute = {}
	for index = #route, 1, -1 do
		table.insert(returnRoute, route[index])
	end
	task.spawn(function()
		task.wait(1.5)
		if bike.Parent and humanoid.Health > 0 then
			if not rideDeliveryRoute(bike, humanoid, boundsData, returnRoute) then
				warn("Book delivery biker could not return to the tunnel for " .. player.Name .. ".")
			end
		end
		if bike.Parent then
			bike:Destroy()
		end
	end)
	return true, "Delivered " .. tostring(totalQuantity) .. " books in " .. tostring(cartonNumber) .. " cartons."
end

orderFunction.OnServerInvoke = function(player, itemNameOrItems, quantity)
	if orderLocks[player.UserId] then
		return false, ACTIVE_DELIVERY_MESSAGE
	end
	orderLocks[player.UserId] = true
	local function finish(success, message)
		orderLocks[player.UserId] = nil
		return success, message
	end

	if hasOutstandingDelivery(player) then
		return finish(false, ACTIVE_DELIVERY_MESSAGE)
	end

	local items, totalCost, totalQuantity = normalizeOrderRequest(itemNameOrItems, quantity)
	if not items then
		return finish(false, totalCost)
	end
	local yen = tonumber(player:GetAttribute("Yen"))
	if not yen then
		return finish(false, "Your Yen balance is unavailable.")
	end
	if yen < totalCost then
		return finish(false, "Not enough Yen.")
	end
	local productNames = {}
	for _, item in ipairs(items) do
		table.insert(productNames, item.Name)
	end
	deliverySequence += 1
	local deliveryRecord = {
		Id = tostring(player.UserId) .. "-" .. tostring(os.time()) .. "-" .. tostring(deliverySequence),
		Method = "Japanese bike",
		Products = table.concat(productNames, ", "),
		Quantity = totalQuantity,
		Price = totalCost,
		Status = "In Transit",
		CreatedAt = os.time(),
	}
	local history = getDeliveryHistory(player)
	table.insert(history, deliveryRecord)
	while #history > 10 do
		table.remove(history, 1)
	end
	deliveryHistoryEvent:FireClient(player, "History", history)
	saveDeliveryHistory(player)

	local delivered, message = createDelivery(player, items, totalQuantity, deliveryRecord)
	if not delivered then
		removeDeliveryRecord(player, deliveryRecord.Id)
		return finish(false, message)
	end
	player:SetAttribute("Yen", yen - totalCost)
	return finish(true, message)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		getDeliveryHistory(player)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		getDeliveryHistory(player)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	orderLocks[player.UserId] = nil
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
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		if bookCartLoaded[player] then
			persistBookCart(player, bookCartByPlayer[player])
		end
	end
	local deadline = os.clock() + 25
	while next(bookCartSaveStates) and os.clock() < deadline do
		task.wait(0.1)
	end
end)
