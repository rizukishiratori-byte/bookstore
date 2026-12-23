local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local function getOrCreateRemoteEvent(name)
	local remote = ReplicatedStorage:FindFirstChild(name)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = ReplicatedStorage
	return remote
end

local CartonCarry = require(script.Parent:WaitForChild("CartonCarry"))
local carryCartonEvent = getOrCreateRemoteEvent("CarryDeliveryCarton")
local stockShelfEvent = getOrCreateRemoteEvent("StockShelfFromCarton")
local placeBookInCartonEvent = getOrCreateRemoteEvent("PlaceBookInCarton")
local takeBookFromCartonEvent = getOrCreateRemoteEvent("TakeBookFromCarton")
local placementResultEvent = ReplicatedStorage:WaitForChild("ShelfBookPlacementResult")
local bookInteractionSoundEvent = ReplicatedStorage:WaitForChild("BookInteractionSound")
local bookPickupNoticeEvent = ReplicatedStorage:WaitForChild("BookPickupNotice")
local advanceTutorialStageFunction = ReplicatedStorage:WaitForChild("AdvanceCleaningTutorialStageServer")

local cartonCellWidth = 0.15
local gridColumns = 12
local gridRows = 2
local cartonWidth = 2
local cartonDepth = 2
local cellCount = gridColumns * gridRows
local takeBookFromCarton

local toolNamesBySource = {
	MagazineCover = "Japan Life " .. utf8.char(0x2014) .. " Weekly Magazine",
	Newspaper = "Morning Sun Newspaper",
	TokyoTimesNewspaper = "Tokyo Times",
	MainichiNewspaper = "Mainichi News",
	JourneyJapan = "Journey Japan",
	GourmetNippon = "Gourmet Nippon",
}

local function rejectPlacement(player, message)
	placementResultEvent:FireClient(player, message)
	return false
end

local lastLift = setmetatable({}, {__mode = "k"})
carryCartonEvent.OnServerEvent:Connect(function(player, carton)
	if typeof(carton) ~= "Instance" or not carton:IsDescendantOf(Workspace)
		or not CartonCarry.loaded(carton, player.UserId) then return end
	local plot = carton.Parent
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId
		or player:GetAttribute("Land1ProgressReady") ~= true then return end
	local now = os.clock()
	if now - (lastLift[player] or -1) < 0.65 then return end
	lastLift[player] = now
	local holder = CartonCarry.holder(carton)
	if holder == character then
		CartonCarry.putDown(carton)
		return
	end
	if carton:GetAttribute("InInventory") then return end
	if character:FindFirstChildOfClass("Tool") or character:GetAttribute("HoldingCarton") then return end
	if not CartonCarry.hasSpace(player) then
		bookPickupNoticeEvent:FireClient(player, "InventoryFull")
		return
	end
	if (root.Position - carton.CartonBase.Position).Magnitude > 8 then
		rejectPlacement(player, "Move closer to pick up the carton.")
		return
	end
	if holder then
		if holder:GetAttribute("StaffOwnerId") ~= player.UserId then return end
		CartonCarry.release(holder)
	end
	if CartonCarry.store(player, carton, true) then bookInteractionSoundEvent:FireClient(player) end
end)

local Stocker = require(script.Parent:WaitForChild("Stocker"))
local stocking = {}
stockShelfEvent.OnServerEvent:Connect(function(player, shelf)
	local character = player.Character
	if not character or stocking[player] or not character:GetAttribute("HoldingCarton")
		or player:GetAttribute("Land1ProgressReady") ~= true then return end
	if typeof(shelf) ~= "Instance" or not shelf:IsA("Model")
		or (shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf") then return end
	local furniture = shelf.Parent
	local plot = furniture and furniture.Parent
	if not plot or furniture.Name ~= "PlacedFurniture" or plot.Parent ~= Workspace:FindFirstChild("LandLayout")
		or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then return end
	for _, box in ipairs(plot:GetChildren()) do
		if CartonCarry.holder(box) ~= character or not CartonCarry.loaded(box, player.UserId) then continue end
		stocking[player] = true
		character:SetAttribute("StockingShelf", true)
		local ok, message = pcall(Stocker.stockSelectedShelf, player, box, shelf, bookInteractionSoundEvent)
		stocking[player] = nil
		character:SetAttribute("StockingShelf", nil)
		if not ok then
			warn("Carton stocking failed", message)
			message = "Stocking stopped. Please try again."
		end
		if message and player.Parent then placementResultEvent:FireClient(player, message) end
		return
	end
end)

local function getCarton()
	local area = Workspace:FindFirstChild("Book Products Area")
	local carton = area and area:FindFirstChild("JapaneseBookCarton")
	if carton and carton:IsA("Model") then
		return carton
	end
	return nil
end

local function canPlayerUseCarton(player, carton)
	if carton == getCarton() then
		return true, false
	end
	if typeof(carton) == "Instance" and carton:IsA("Model")
		and carton:IsDescendantOf(Workspace)
		and carton:GetAttribute("IsDeliveryCarton") == true
		and tonumber(carton:GetAttribute("DeliveryOwnerUserId")) == player.UserId
		and carton:GetAttribute("DeliveryReceived") == true then
		return true, true
	end
	return false, false
end

local function getBookSourceName(tool, assets)
	local sourceName = tool:GetAttribute("BookSourcePart")
	if type(sourceName) == "string" and assets:FindFirstChild(sourceName) then
		return sourceName
	end
	local lowerName = string.lower(tool.Name)
	if string.find(lowerName, "weekly magazine", 1, true) then
		return "MagazineCover"
	elseif string.find(lowerName, "morning sun", 1, true) then
		return "Newspaper"
	elseif string.find(lowerName, "tokyo times", 1, true) then
		return "TokyoTimesNewspaper"
	elseif string.find(lowerName, "mainichi news", 1, true) then
		return "MainichiNewspaper"
	elseif lowerName == "journey japan" then
		return "JourneyJapan"
	elseif lowerName == "gourmet nippon" then
		return "GourmetNippon"
	end
	return nil
end

local function getCellCoordinates(cell)
	local row = math.floor((cell - 1) / gridColumns)
	local column = (cell - 1) % gridColumns
	local x = -cartonWidth / 2 + (row + 0.5) * (cartonWidth / gridRows)
	local gridDepth = gridColumns * cartonCellWidth
	local z = -gridDepth / 2 + (column + 0.5) * cartonCellWidth
	return x, z
end

local function getTappedCell(base, hitPosition)
	local localHit = base.CFrame:PointToObjectSpace(hitPosition)
	local row = math.clamp(
		math.floor((localHit.X + cartonWidth / 2) / (cartonWidth / gridRows)) + 1,
		1,
		gridRows
	)
	local gridDepth = gridColumns * cartonCellWidth
	local column = math.clamp(
		math.floor((localHit.Z + gridDepth / 2) / cartonCellWidth) + 1,
		1,
		gridColumns
	)
	return (row - 1) * gridColumns + column
end

local function placeBookInCarton(player, carton, hitPosition)
	if player:GetAttribute("Land1ProgressReady") ~= true then
		return rejectPlacement(player, "Your inventory is still loading. Try again shortly.")
	end
	local canUseCarton, isDeliveryCarton = canPlayerUseCarton(player, carton)
	if not canUseCarton or CartonCarry.holder(carton) or typeof(hitPosition) ~= "Vector3" then
		return rejectPlacement(player, "Tap the carton to put your book inside.")
	end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChildOfClass("Tool")
	local bookVisual = tool and tool:FindFirstChild("BookVisual")
	if not rootPart or not tool or tool:GetAttribute("IsBook") ~= true
		or not bookVisual or not bookVisual:IsA("BasePart") then
		return rejectPlacement(player, "Equip a book before placing it in the carton.")
	end
	if (rootPart.Position - hitPosition).Magnitude > 14 then
		return rejectPlacement(player, "Move closer and tap the carton itself.")
	end
	local boundsCFrame, boundsSize = carton:GetBoundingBox()
	local localHit = boundsCFrame:PointToObjectSpace(hitPosition)
	if math.abs(localHit.X) > boundsSize.X / 2 + 0.5
		or math.abs(localHit.Y) > boundsSize.Y / 2 + 0.5
		or math.abs(localHit.Z) > boundsSize.Z / 2 + 0.5 then
		return rejectPlacement(player, "Tap the carton itself.")
	end

	local assets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
	local sourceName = assets and getBookSourceName(tool, assets)
	local source = sourceName and assets:FindFirstChild(sourceName)
	local base = carton:FindFirstChild("CartonBase")
	if not source or not source:IsA("BasePart") or not base or not base:IsA("BasePart") then
		return rejectPlacement(player, "Carton book storage is still loading.")
	end

	local occupied = {}
	for _, child in ipairs(carton:GetChildren()) do
		if child:GetAttribute("IsCartonBook") == true then
			occupied[child:GetAttribute("CartonCell")] = true
		end
	end

	local tappedCell = getTappedCell(base, hitPosition)
	local cell = tappedCell
	if occupied[cell] then
		local tappedX, tappedZ = getCellCoordinates(tappedCell)
		local closestDistance = math.huge
		cell = nil
		for candidate = 1, cellCount do
			if not occupied[candidate] then
				local candidateX, candidateZ = getCellCoordinates(candidate)
				local deltaX = candidateX - tappedX
				local deltaZ = candidateZ - tappedZ
				local distance = deltaX * deltaX + deltaZ * deltaZ
				if distance < closestDistance then
					cell = candidate
					closestDistance = distance
				end
			end
		end
	end
	if not cell then
		return rejectPlacement(player, "The carton is full.")
	end

	local x, z = getCellCoordinates(cell)
	local placedBook = source:Clone()
	placedBook.Name = "CartonBook_" .. tostring(cell)
	if isDeliveryCarton then
		for _, descendant in ipairs(placedBook:GetDescendants()) do
			if descendant:IsA("BillboardGui") then
				descendant:Destroy()
			end
		end
	end
	placedBook.Anchored = true
	placedBook.CanCollide = isDeliveryCarton
	placedBook.CanTouch = false
	placedBook.CanQuery = true
	placedBook.Massless = true
	placedBook.CFrame = base.CFrame
		* CFrame.new(x, base.Size.Y / 2 + placedBook.Size.Y / 2, z)
		* CFrame.Angles(0, math.rad(180), 0)
	placedBook:SetAttribute("IsCartonBook", true)
	placedBook:SetAttribute("IsDeliveryCartonBook", isDeliveryCarton)
	placedBook:SetAttribute("CartonCell", cell)
	placedBook:SetAttribute("ShelfBookSource", sourceName)
	if isDeliveryCarton then
		placedBook:SetAttribute("DeliveryOwnerUserId", player.UserId)
		carton:SetAttribute(
			"DeliveryBookCount",
			(tonumber(carton:GetAttribute("DeliveryBookCount")) or 0) + 1
		)
	end
	placedBook.Parent = carton
	local clickDetector = Instance.new("ClickDetector")
	clickDetector.Name = "BookPickupClickDetector"
	clickDetector.MaxActivationDistance = 40
	clickDetector.Parent = placedBook
	clickDetector.MouseClick:Connect(function(clickingPlayer)
		takeBookFromCarton(clickingPlayer, placedBook)
	end)
	tool:Destroy()
	bookInteractionSoundEvent:FireClient(player)
	return true
end

placeBookInCartonEvent.OnServerEvent:Connect(placeBookInCarton)

takeBookFromCarton = function(player, book)
	if player:GetAttribute("Land1ProgressReady") ~= true then
		bookPickupNoticeEvent:FireClient(player, "InventoryLoading")
		return
	end
	local carton = getCarton()
	if typeof(book) ~= "Instance" or not book:IsA("BasePart")
		or not book.Parent or not book.Parent:IsA("Model")
		or book:GetAttribute("IsCartonBook") ~= true then
		return
	end
	local bookCarton = book.Parent
	if CartonCarry.holder(bookCarton) then return end
	local isDeliveryBook = book:GetAttribute("IsDeliveryCartonBook") == true
	if (isDeliveryBook and (bookCarton:GetAttribute("IsDeliveryCarton") ~= true
		or tonumber(bookCarton:GetAttribute("DeliveryOwnerUserId")) ~= player.UserId
		or tonumber(book:GetAttribute("DeliveryOwnerUserId")) ~= player.UserId))
		or (not isDeliveryBook and bookCarton ~= carton) then
		return
	end
	if isDeliveryBook and bookCarton:GetAttribute("DeliveryReceived") ~= true then
		bookPickupNoticeEvent:FireClient(player, "DeliveryNotReceived")
		return
	end
	local character = player.Character
	if character and character:FindFirstChildOfClass("Tool") then
		return
	end
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character or not rootPart or not humanoid or not backpack
		or (rootPart.Position - book.Position).Magnitude > 40 then
		return
	end

	local toolCount = 0
	for _, container in ipairs({backpack, character}) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				toolCount += 1
			end
		end
	end
	if toolCount >= 6 then
		bookPickupNoticeEvent:FireClient(player, "InventoryFull")
		return
	end

	local sourceName = book:GetAttribute("ShelfBookSource")
	local toolName = toolNamesBySource[sourceName]
	if not toolName then
		return
	end

	local tool = Instance.new("Tool")
	tool.Name = toolName
	tool.ToolTip = toolName
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("IsBook", true)
	tool:SetAttribute("BookSourcePart", sourceName)
	local bookVisual = book:Clone()
	bookVisual.Name = "BookVisual"
	bookVisual.Anchored = true
	bookVisual.CanCollide = false
	bookVisual.CanTouch = false
	bookVisual.CanQuery = false
	bookVisual.Massless = true
	local positionMarkers = {
		RightHandHoldPoint = Vector3.new(
			-bookVisual.Size.X * 0.42,
			-bookVisual.Size.Y * 0.4,
			bookVisual.Size.Z / 2 + 0.06
		),
		PlayerUp = Vector3.new(0, bookVisual.Size.Y / 2, 0),
		PlayerDown = Vector3.new(0, -bookVisual.Size.Y / 2, 0),
		PlayerLeft = Vector3.new(bookVisual.Size.X / 2, 0, 0),
		PlayerRight = Vector3.new(-bookVisual.Size.X / 2, 0, 0),
		PlayerFront = Vector3.new(0, 0, -bookVisual.Size.Z / 2 - 0.2),
		PlayerBack = Vector3.new(0, 0, bookVisual.Size.Z / 2 + 0.2),
		FrontCoverCenter = Vector3.new(0, 0, -bookVisual.Size.Z / 2),
		BackCoverCenter = Vector3.new(0, 0, bookVisual.Size.Z / 2),
		SpineEdgeCenter = Vector3.new(-bookVisual.Size.X / 2, 0, 0),
		PageEdgeCenter = Vector3.new(bookVisual.Size.X / 2, 0, 0),
	}
	for markerName, position in pairs(positionMarkers) do
		local marker = Instance.new("Attachment")
		marker.Name = markerName
		marker.Position = position
		marker.Parent = bookVisual
	end
	for _, descendant in ipairs(bookVisual:GetDescendants()) do
		if descendant:IsA("ClickDetector") or descendant:IsA("ProximityPrompt") then
			descendant:Destroy()
		end
	end
	bookVisual.Parent = tool
	tool.Parent = backpack
	if isDeliveryBook then
		bookCarton:SetAttribute(
			"DeliveryBookCount",
			math.max(0, (tonumber(bookCarton:GetAttribute("DeliveryBookCount")) or 1) - 1)
		)
	end
	book:Destroy()
	bookInteractionSoundEvent:FireClient(player)
	humanoid:EquipTool(tool)
	if isDeliveryBook and sourceName == "Newspaper"
		and player:GetAttribute("CleaningTutorialStage") == "BooksDelivered" then
		advanceTutorialStageFunction:Invoke(player, "BookCollected")
	end
end

takeBookFromCartonEvent.OnServerEvent:Connect(takeBookFromCarton)
