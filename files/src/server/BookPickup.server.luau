local Accommodation = require(script.Parent:WaitForChild("Accommodation"))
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
		ToolName = "Japan Life â€” Weekly Magazine",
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
	{
		ModelName = "Journey Japan Magazine",
		PartName = "JourneyJapan",
		ToolName = "Journey Japan",
	},
	{
		ModelName = "Gourmet Nippon Magazine",
		PartName = "GourmetNippon",
		ToolName = "Gourmet Nippon",
	},
}

local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
for _, title in ipairs(BookCarry.AgeSpecificBooks or {}) do
	table.insert(bookDefinitions, {ModelName = title.Name, PartName = title.Source, ToolName = title.Name})
end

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
	if player:GetAttribute("Land1ProgressReady") ~= true then
		noticeRemote:FireClient(player, "InventoryLoading")
		return nil
	end
	local character = player.Character
	if character and character:GetAttribute("HoldingCarton") then return nil end
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character or not rootPart or not humanoid or not backpack
		or (rootPart.Position - displayPart.Position).Magnitude > maximumDistance then
		return nil
	end
	if character:FindFirstChildOfClass("Tool") then
		return nil
	end
	if countPlayerTools(player) >= maxInventoryTools then
		noticeRemote:FireClient(player, "InventoryFull")
		return nil
	end
	return character, backpack
end


local function updateCharacterBookDisplay(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("IsBook") == true then
			BookCarry.attach(child, character)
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
			BookCarry.detach(child, character)
			task.defer(updateCharacterBookDisplay, character)
		end
	end)
	task.defer(updateCharacterBookDisplay, character)
end

local shelfToolNamesBySource = {
	MagazineCover = bookDefinitions[1].ToolName,
	Newspaper = bookDefinitions[2].ToolName,
	TokyoTimesNewspaper = bookDefinitions[3].ToolName,
	MainichiNewspaper = bookDefinitions[4].ToolName,
	JourneyJapan = bookDefinitions[5].ToolName,
	GourmetNippon = bookDefinitions[6].ToolName,
}
for _, title in ipairs(BookCarry.AgeSpecificBooks or {}) do
	shelfToolNamesBySource[title.Source] = title.Name
end
local shelfSourcesByDesignIndex = {
	"MagazineCover",
	"Newspaper",
	"TokyoTimesNewspaper",
	"MainichiNewspaper",
	"JourneyJapan",
	"GourmetNippon",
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

local function pickupShelfBook(player, shelf, book, distance)
	if book.Parent ~= shelf or (not book:GetAttribute("IsPlacedShelfBook") and not book:GetAttribute("IsTableBook"))
		or book:GetAttribute("CustomerHoldingBook") or book:GetAttribute("ReplacementReserved") then
		return
	end
	local character, backpack = canPlayerTakeBook(player, book, distance)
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
	local ok, tool = pcall(BookCarry.makeTool, book, toolName)
	if not ok then
		warn("Could not create shelf book tool for " .. player.Name .. ":", tool)
		return
	end
	tool:SetAttribute("BookSourcePart", sourceName)
	tool.Parent = backpack
	book:Destroy()
	if tool:GetAttribute("Damaged") then
		noticeRemote:FireClient(player, "DamagedBook")
	else
		bookInteractionSoundEvent:FireClient(player)
	end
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
end
Accommodation.pickup = pickupShelfBook

local function bindPlacedShelfBook(book)
	if not book:IsA("BasePart") or book.Name == "CleanupReservation"
		or (book:GetAttribute("IsTableBook") and book:GetAttribute("CustomerHoldingBook")) then
		return
	end
	if not book:GetAttribute("IsTableBook") and book:GetAttribute("IsPlacedShelfBook") ~= true then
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
		if book:GetAttribute("Damaged") or not Accommodation.take(player, shelf) then
			pickupShelfBook(player, shelf, book, pickupDistance)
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
			local ok, tool = pcall(BookCarry.makeTool, displayPart, definition.ToolName)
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
