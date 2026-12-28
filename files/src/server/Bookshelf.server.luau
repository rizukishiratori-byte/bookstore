local Accommodation = require(script.Parent:WaitForChild("Accommodation"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local placeBookOnShelfEvent = ReplicatedStorage:FindFirstChild("PlaceBookOnShelf")
if not placeBookOnShelfEvent then
	placeBookOnShelfEvent = Instance.new("RemoteEvent")
	placeBookOnShelfEvent.Name = "PlaceBookOnShelf"
	placeBookOnShelfEvent.Parent = ReplicatedStorage
end

local placementResultEvent = ReplicatedStorage:FindFirstChild("ShelfBookPlacementResult")
if not placementResultEvent then
	placementResultEvent = Instance.new("RemoteEvent")
	placementResultEvent.Name = "ShelfBookPlacementResult"
	placementResultEvent.Parent = ReplicatedStorage
end

local bookInteractionSoundEvent = ReplicatedStorage:FindFirstChild("BookInteractionSound")
if not bookInteractionSoundEvent then
	bookInteractionSoundEvent = Instance.new("RemoteEvent")
	bookInteractionSoundEvent.Name = "BookInteractionSound"
	bookInteractionSoundEvent.Parent = ReplicatedStorage
end
local advanceTutorialStageFunction = ReplicatedStorage:WaitForChild("AdvanceCleaningTutorialStageServer")

local function getCanonicalShelfName(name)
	if type(name) ~= "string" then
		return nil
	end
	local normalizedName = string.lower(name)
	if normalizedName == "single wooden shelf" then
		return "Single Wooden Shelf"
	elseif normalizedName == "double wooden shelf" then
		return "Double Wooden Shelf"
	end
	return nil
end

local function playerCanEditPlot(plot, player)
	if tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId then
		return true
	end
	for userIdText in string.gmatch(plot:GetAttribute("AuthorizedUserIds") or "", "[^,]+") do
		if tonumber(userIdText) == player.UserId then
			return true
		end
	end
	return false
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

local ShelfGrid = require(script.Parent:WaitForChild("ShelfGrid"))

local function placeBookOnShelf(player, shelf, hitPosition)
	if Accommodation.isTargetShelf(player, shelf) then return false end
	local function reject(reason)
		placementResultEvent:FireClient(player, reason)
		return false
	end
	if player:GetAttribute("Land1ProgressReady") ~= true then
		return reject("Your inventory is still loading. Try again shortly.")
	end
	if typeof(shelf) ~= "Instance" or not shelf:IsA("Model")
		or not getCanonicalShelfName(shelf.Name) or typeof(hitPosition) ~= "Vector3" then
		return reject("Tap directly on a shelf to place the book.")
	end

	local land = Workspace:FindFirstChild("LandLayout")
	local furnitureLand = Workspace:FindFirstChild("Furnitures")
	local bookProductsArea = Workspace:FindFirstChild("Book Products Area")
	local shelfContainer = shelf.Parent
	if not land or not furnitureLand or not shelfContainer
		or not furnitureLand:FindFirstChild(getCanonicalShelfName(shelf.Name)) then
		return reject("That shelf is not available for book placement.")
	end

	local isBookProductsShelf = shelfContainer.Name == "PlacedFurniture"
		and shelfContainer.Parent == bookProductsArea
	local isFurnitureShowroomShelf = shelfContainer == furnitureLand:FindFirstChild("PlacedFurniture")
		or shelfContainer == furnitureLand
	local plot = nil
	if not isBookProductsShelf and not isFurnitureShowroomShelf then
		plot = shelfContainer.Parent
		if shelfContainer.Name ~= "PlacedFurniture" or not plot or not plot:IsA("Model")
			or plot.Parent ~= land or not playerCanEditPlot(plot, player) then
			return reject("You cannot edit this shelf.")
		end
	end

	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChildOfClass("Tool")
	local request = player:FindFirstChild("AccommodationTarget")
	if tool and tool:GetAttribute("Damaged") then
		return reject("Damaged book! Throw it away at your trash can.")
	end
	-- Ignore delayed placement clicks for a copy being delivered.
	if request and tool and request:GetAttribute("Source") == tool:GetAttribute("BookSourcePart") then return false end
	local bookVisual = tool and tool:FindFirstChild("BookVisual")
	if not rootPart or not tool or tool:GetAttribute("IsBook") ~= true
		or not bookVisual or not bookVisual:IsA("BasePart") then
		return reject("Equip a book before placing it.")
	end

	local boundsCFrame, boundsSize = shelf:GetBoundingBox()
	local boundsHit = boundsCFrame:PointToObjectSpace(hitPosition)
	if math.abs(boundsHit.X) > boundsSize.X / 2 + 0.5
		or math.abs(boundsHit.Y) > boundsSize.Y / 2 + 0.5
		or math.abs(boundsHit.Z) > boundsSize.Z / 2 + 0.5
		or (rootPart.Position - hitPosition).Magnitude > 14 then
		return reject("Move closer and tap the shelf itself.")
	end

	local assets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
	local createPlacedShelfBook = ReplicatedStorage:FindFirstChild("CreatePlacedShelfBook")
	if not assets or not createPlacedShelfBook or not createPlacedShelfBook:IsA("BindableFunction") then
		return reject("Shelf book placement is still loading.")
	end
	local sourceName = getBookSourceName(tool, assets)
	if not sourceName then
		return reject("This book design cannot be placed on a shelf.")
	end

	local closestBoardName, closestCell
	local closestDistance = math.huge
	for _, boardName in ipairs({"Bottom", "Shelf1"}) do
		local board = shelf:FindFirstChild(boardName, true)
		if board and board:IsA("BasePart") then
			local cellCount = ShelfGrid.count(board)
			local gridWidth = cellCount * 0.15
			local localHit = board.CFrame:PointToObjectSpace(hitPosition)
			local requestedZ = math.clamp(localHit.Z, -gridWidth / 2, gridWidth / 2)
			local cellX = board.Size.X / 2 - 0.5
			for cellIndex = 1, cellCount do
				if not ShelfGrid.occupied(shelf, boardName, cellIndex) then
					local cellZ = -gridWidth / 2 + (cellIndex - 0.5) * 0.15
					local deltaX = localHit.X - cellX
					local deltaY = localHit.Y - board.Size.Y / 2
					local deltaZ = requestedZ - cellZ
					local distance = math.sqrt(deltaX * deltaX + deltaY * deltaY + deltaZ * deltaZ)
					if distance < closestDistance then
						closestBoardName, closestCell, closestDistance = boardName, cellIndex, distance
					end
				end
			end
		end
	end
	if not closestBoardName or not closestCell then
		return reject("This shelf is full.")
	end

	local placedBook = createPlacedShelfBook:Invoke(shelf, closestBoardName, closestCell, sourceName, tool:GetAttribute("RentalCount"))
	if not placedBook then
		return reject("The shelf grid spot could not be created.")
	end
	bookInteractionSoundEvent:FireClient(player)
	tool:Destroy()
	if plot and sourceName == "Newspaper"
		and player:GetAttribute("CleaningTutorialStage") == "BookCollected" then
		advanceTutorialStageFunction:Invoke(player, "CustomerCheckout")
	end
	if plot then
		local savePlotFunction = ReplicatedStorage:FindFirstChild("SavePlotBuildForShelfEdit")
		if savePlotFunction and savePlotFunction:IsA("BindableFunction") then
			task.spawn(function()
				local ok, err = pcall(function()
					return savePlotFunction:Invoke(player, plot)
				end)
				if not ok then
					warn("Could not save a book placed on a shelf for " .. player.Name .. ":", err)
				end
			end)
		end
	end
	return true
end

placeBookOnShelfEvent.OnServerEvent:Connect(placeBookOnShelf)

local boundClickDetectors = setmetatable({}, {__mode = "k"})
local function bindShelfPlacementClick(instance)
	local shelf = instance
	while shelf and shelf ~= Workspace and (not shelf:IsA("Model") or not getCanonicalShelfName(shelf.Name)) do
		shelf = shelf.Parent
	end
	if not shelf or shelf == Workspace or not shelf.Parent then
		return
	end
	local parent = shelf.Parent
	local isPlotShelf = parent.Name == "PlacedFurniture" and parent.Parent
		and parent.Parent:IsA("Model") and parent.Parent.Parent == Workspace:FindFirstChild("LandLayout")
	local isShowroomShelf = parent == Workspace:FindFirstChild("Furnitures")
		or parent == (Workspace:FindFirstChild("Furnitures") and Workspace.Furnitures:FindFirstChild("PlacedFurniture"))
	local isBookProductsShelf = parent.Name == "PlacedFurniture"
		and parent.Parent == Workspace:FindFirstChild("Book Products Area")
	if not isPlotShelf and not isShowroomShelf and not isBookProductsShelf then
		return
	end

	for _, partName in ipairs({"Bottom", "Shelf1", "Top", "LeftSide", "RightSide", "BackPanel"}) do
		local part = shelf:FindFirstChild(partName, true)
		if part and part:IsA("BasePart") then
			local clickDetector = part:FindFirstChild("PlaceHeldBookClickDetector")
			if not clickDetector then
				clickDetector = Instance.new("ClickDetector")
				clickDetector.Name = "PlaceHeldBookClickDetector"
				clickDetector.MaxActivationDistance = 14
				clickDetector.Parent = part
			end
			if not boundClickDetectors[clickDetector] then
				boundClickDetectors[clickDetector] = true
				clickDetector.MouseClick:Connect(function(player)
						if Accommodation.take(player, shelf) then return end
					task.delay(0.3, function()
						local character = player.Character
						local tool = character and character:FindFirstChildOfClass("Tool")
						if tool and tool:GetAttribute("IsBook") == true and shelf.Parent then
							placeBookOnShelf(player, shelf, part.Position)
						end
					end)
				end)
			end
		end
	end
end

Workspace.DescendantAdded:Connect(bindShelfPlacementClick)
for _, descendant in ipairs(Workspace:GetDescendants()) do
	bindShelfPlacementClick(descendant)
end
