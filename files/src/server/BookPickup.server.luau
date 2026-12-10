local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local maxInventoryTools = 6
local pickupDistance = 40
local noticeRemote = ReplicatedStorage:FindFirstChild("BookPickupNotice")
if not noticeRemote then
	noticeRemote = Instance.new("RemoteEvent")
	noticeRemote.Name = "BookPickupNotice"
	noticeRemote.Parent = ReplicatedStorage
end
local bookInteractionSoundEvent = ReplicatedStorage:WaitForChild("BookInteractionSound")
local bookDefinitions = {
	{
		ModelName = "Japanese Periodicals Magazine",
		PartName = "MagazineCover",
		ToolName = "Japan Life — Weekly Magazine",
	},
	{
		ModelName = "Japanese Periodicals Newspaper",
		PartName = "Newspaper",
		ToolName = "Morning Sun Newspaper",
	},
	{
		ModelName = "Tokyo Times Newspaper",
		PartName = "Newspaper",
		ToolName = "Tokyo Times",
	},
	{
		ModelName = "Mainichi News Newspaper",
		PartName = "MainichiNewspaper",
		ToolName = "Mainichi News",
	},
}

local lastPickupAt = {}

local function countPlayerTools(player)
	local count = 0
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	for _, container in ipairs({backpack, character}) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") then
					count += 1
				end
			end
		end
	end
	return count
end

local function canPlayerTakeBook(player, displayPart, maximumDistance)
	if not player:IsA("Player") or not displayPart:IsA("BasePart") or not displayPart.Parent then
		return nil
	end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character or not rootPart or not humanoid or not backpack
		or (rootPart.Position - displayPart.Position).Magnitude > maximumDistance then
		return nil
	end
	if character:FindFirstChildOfClass("Tool") then
		noticeRemote:FireClient(player, "HoldingItem")
		return nil
	end
	if countPlayerTools(player) >= maxInventoryTools then
		noticeRemote:FireClient(player, "InventoryFull")
		return nil
	end
	return character, backpack
end

local function detachBookFromChest(tool, character)
	local bookVisual = tool:FindFirstChild("BookVisual")
	local chest = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	local chestWeld = bookVisual and bookVisual:FindFirstChild("ChestBookWeld")
	if chestWeld then
		chestWeld:Destroy()
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rightHandIK = humanoid and humanoid:FindFirstChild("BookRightHandIK")
	if rightHandIK then
		rightHandIK:Destroy()
	end
	local handTarget = chest and chest:FindFirstChild("BookRightHandTarget")
	if handTarget then
		handTarget:Destroy()
	end
	if bookVisual and bookVisual:IsA("BasePart") then
		bookVisual.Anchored = true
	end
end

local function attachBookToChest(tool, character)
	local bookVisual = tool:FindFirstChild("BookVisual")
	local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not bookVisual or not bookVisual:IsA("BasePart") or not chest or not chest:IsA("BasePart") then
		return
	end
	local existingWeld = bookVisual:FindFirstChild("ChestBookWeld")
	if existingWeld then
		existingWeld:Destroy()
	end
	bookVisual.Anchored = false
	local frontOffset = chest.Size.Z / 2 + bookVisual.Size.Z / 2 + 0.70
	bookVisual.CFrame = chest.CFrame * CFrame.new(0, 0.16, -frontOffset) *
		CFrame.Angles(math.rad(-14), 0, 0) * CFrame.Angles(0, math.rad(180), 0)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "ChestBookWeld"
	weld.Part0 = chest
	weld.Part1 = bookVisual
	weld.Parent = bookVisual

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rightUpperArm = character:FindFirstChild("RightUpperArm") or character:FindFirstChild("Torso")
	local rightHand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local holdPoint = bookVisual:FindFirstChild("RightHandHoldPoint")
	if humanoid and rightUpperArm and rightHand and holdPoint and holdPoint:IsA("Attachment") then
		local existingIK = humanoid:FindFirstChild("BookRightHandIK")
		if existingIK then
			existingIK:Destroy()
		end
		local existingTarget = chest:FindFirstChild("BookRightHandTarget")
		if existingTarget then
			existingTarget:Destroy()
		end
		local handTargetFrontOffset = chest.Size.Z / 2 + bookVisual.Size.Z / 2 + 0.67
		local handTargetBookCFrame = chest.CFrame * CFrame.new(0, 0.16, -handTargetFrontOffset) *
			CFrame.Angles(math.rad(-14), 0, 0) * CFrame.Angles(0, math.rad(180), 0)
		local handTarget = Instance.new("Attachment")
		handTarget.Name = "BookRightHandTarget"
		handTarget.Position = chest.CFrame:PointToObjectSpace(
			handTargetBookCFrame:PointToWorldSpace(holdPoint.Position)
		)
		handTarget.Parent = chest
		local rightHandIK = Instance.new("IKControl")
		rightHandIK.Name = "BookRightHandIK"
		rightHandIK.Type = Enum.IKControlType.Position
		rightHandIK.ChainRoot = rightUpperArm
		rightHandIK.EndEffector = rightHand
		rightHandIK.Target = handTarget
		rightHandIK.Weight = 1
		rightHandIK.SmoothTime = 0.12
		rightHandIK.Priority = 10
		rightHandIK.Parent = humanoid
	end
end

local function updateCharacterBookDisplay(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("IsBook") == true then
			attachBookToChest(child, character)
		end
	end
end

local function bindCharacter(character)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child:GetAttribute("IsBook") == true then
			task.defer(updateCharacterBookDisplay, character)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and child:GetAttribute("IsBook") == true then
			detachBookFromChest(child, character)
			task.defer(updateCharacterBookDisplay, character)
		end
	end)
	task.defer(updateCharacterBookDisplay, character)
end

local function makeBookTool(displayPart, toolName)
	local tool = Instance.new("Tool")
	tool.Name = toolName
	tool.ToolTip = toolName
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("IsBook", true)
	local lowerToolName = string.lower(toolName)
	local bookSourcePart = displayPart:GetAttribute("ShelfBookSource") or displayPart.Name
	if string.find(lowerToolName, "weekly magazine", 1, true) then
		bookSourcePart = "MagazineCover"
	elseif string.find(lowerToolName, "tokyo times", 1, true) then
		bookSourcePart = "TokyoTimesNewspaper"
	elseif string.find(lowerToolName, "mainichi news", 1, true) then
		bookSourcePart = "MainichiNewspaper"
	end
	tool:SetAttribute("BookSourcePart", bookSourcePart)

	local bookVisual = displayPart:Clone()
	bookVisual.Name = "BookVisual"
	bookVisual.Anchored = true
	bookVisual.CanCollide = false
	bookVisual.CanTouch = false
	bookVisual.CanQuery = false
	bookVisual.Massless = true
	-- The book is turned 180 degrees on the player's chest, so its local X and Z sides are reversed.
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
	local markerAttachments = {}
	for markerName, position in pairs(positionMarkers) do
		local marker = Instance.new("Attachment")
		marker.Name = markerName
		marker.Position = position
		marker.Parent = bookVisual
		markerAttachments[markerName] = marker
	end
	for _, descendant in ipairs(bookVisual:GetDescendants()) do
		if descendant:IsA("BillboardGui") or descendant:IsA("ProximityPrompt")
			or descendant:IsA("ClickDetector") then
			descendant:Destroy()
		end
	end
	bookVisual.Parent = tool
	return tool
end

local shelfToolNamesBySource = {
	MagazineCover = bookDefinitions[1].ToolName,
	Newspaper = bookDefinitions[2].ToolName,
	TokyoTimesNewspaper = bookDefinitions[3].ToolName,
	MainichiNewspaper = bookDefinitions[4].ToolName,
}
local shelfSourcesByDesignIndex = {
	"MagazineCover",
	"Newspaper",
	"TokyoTimesNewspaper",
	"MainichiNewspaper",
}

local function playerCanEditShelfPlot(player, shelf)
	local placedFurniture = shelf.Parent
	local plot = placedFurniture and placedFurniture.Parent
	local landLayout = Workspace:FindFirstChild("LandLayout")
	if not placedFurniture or placedFurniture.Name ~= "PlacedFurniture"
		or not plot or not plot:IsA("Model") or plot.Parent ~= landLayout then
		local bookProductsArea = Workspace:FindFirstChild("Book Products Area")
		if plot == bookProductsArea and placedFurniture and placedFurniture.Name == "PlacedFurniture" then
			return plot
		end
		return nil
	end
	if tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId then
		return plot
	end
	for userIdText in string.gmatch(plot:GetAttribute("AuthorizedUserIds") or "", "[^,]+") do
		if tonumber(userIdText) == player.UserId then
			return plot
		end
	end
	return nil
end

local function bindPlacedShelfBook(book)
	if not book:IsA("BasePart") then
		return
	end
	if book:GetAttribute("IsPlacedShelfBook") ~= true then
		local layerText, cellText = string.match(book.Name, "^PeriodicalsLayer(%d+)Book(%d+)$")
		local layerIndex = tonumber(layerText)
		local cellIndex = tonumber(cellText)
		if not layerIndex or not cellIndex or layerIndex < 1 or layerIndex > 2 then
			return
		end
		local sourceName = shelfSourcesByDesignIndex[((cellIndex - 1) % #shelfSourcesByDesignIndex) + 1]
		book:SetAttribute("IsPlacedShelfBook", true)
		book:SetAttribute("IsShelfDisplayBook", true)
		book:SetAttribute("ShelfBookBoard", if layerIndex == 1 then "Bottom" else "Shelf1")
		book:SetAttribute("ShelfBookCell", cellIndex)
		book:SetAttribute("ShelfBookSource", sourceName)
	end
	if book:FindFirstChild("BookShelfPickupClickDetector") then
		return
	end
	local shelf = book.Parent
	if not shelf or not shelf:IsA("Model") then
		return
	end
	local clickDetector = Instance.new("ClickDetector")
	clickDetector.Name = "BookShelfPickupClickDetector"
	clickDetector.MaxActivationDistance = pickupDistance
	book.CanQuery = true
	clickDetector.Parent = book
	clickDetector.MouseClick:Connect(function(player)
		if book.Parent ~= shelf or book:GetAttribute("IsPlacedShelfBook") ~= true then
			return
		end
		local character, backpack = canPlayerTakeBook(player, book, pickupDistance)
		if not character or not backpack then
			return
		end
		local plot = playerCanEditShelfPlot(player, shelf)
		if not plot then
			return
		end
		local now = os.clock()
		if now - (lastPickupAt[player.UserId] or 0) < 0.5 then
			return
		end
		local sourceName = book:GetAttribute("ShelfBookSource")
		local toolName = shelfToolNamesBySource[sourceName]
		if not toolName then
			return
		end
		lastPickupAt[player.UserId] = now
		local ok, tool = pcall(makeBookTool, book, toolName)
		if not ok then
			warn("Could not create shelf book tool for " .. player.Name .. ":", tool)
			return
		end
		tool:SetAttribute("BookSourcePart", sourceName)
		tool.Parent = backpack
		book:Destroy()
		bookInteractionSoundEvent:FireClient(player)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:EquipTool(tool)
		end
		if plot.Parent == Workspace:FindFirstChild("LandLayout") then
			task.spawn(function()
				local saveFunction = ReplicatedStorage:WaitForChild("SavePlotBuildForShelfEdit", 30)
				if saveFunction and saveFunction:IsA("BindableFunction") then
					local saveOk, saveResult = pcall(saveFunction.Invoke, saveFunction, player, plot)
					if not saveOk or saveResult ~= true then
						warn("Could not save shelf book pickup for " .. player.Name .. ":", saveResult)
					end
				end
			end)
		end
	end)
end

Workspace.DescendantAdded:Connect(bindPlacedShelfBook)
for _, descendant in ipairs(Workspace:GetDescendants()) do
	bindPlacedShelfBook(descendant)
end

local function addPickupPrompt(area, definition)
	task.spawn(function()
		local model = area:WaitForChild(definition.ModelName, 120)
		local displayPart = model and model:WaitForChild(definition.PartName, 30)
		if not displayPart or not displayPart:IsA("BasePart") then
			warn("Could not find book display part for " .. definition.ToolName .. ".")
			return
		end

		local clickDetector = Instance.new("ClickDetector")
		clickDetector.Name = "BookPickupClickDetector"
		clickDetector.MaxActivationDistance = pickupDistance
		displayPart.CanQuery = true
		clickDetector.Parent = displayPart
		clickDetector.MouseClick:Connect(function(player)
			if not displayPart:IsDescendantOf(area) then
				return
			end
			local character, backpack = canPlayerTakeBook(player, displayPart, pickupDistance)
			if not character or not backpack then
				return
			end
			local now = os.clock()
			if now - (lastPickupAt[player.UserId] or 0) < 0.5 then
				return
			end
			lastPickupAt[player.UserId] = now
			local ok, tool = pcall(makeBookTool, displayPart, definition.ToolName)
			if not ok then
				warn("Could not create book tool " .. definition.ToolName .. " for " .. player.Name .. ":", tool)
				return
			end
			tool.Parent = backpack
			bookInteractionSoundEvent:FireClient(player)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid:EquipTool(tool)
			end
		end)
	end)
end

local bookProductsArea = Workspace:WaitForChild("Book Products Area")
for _, definition in ipairs(bookDefinitions) do
	addPickupPrompt(bookProductsArea, definition)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(bindCharacter)
	if player.Character then
		bindCharacter(player.Character)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastPickupAt[player.UserId] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		bindCharacter(player.Character)
	end
	player.CharacterAdded:Connect(bindCharacter)
end
