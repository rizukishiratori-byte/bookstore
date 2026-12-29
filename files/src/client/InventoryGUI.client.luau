local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local placeBookOnShelfRemote = ReplicatedStorage:WaitForChild("PlaceBookOnShelf")
local placeBookInCartonRemote = ReplicatedStorage:WaitForChild("PlaceBookInCarton")
local carryCartonRemote = ReplicatedStorage:WaitForChild("CarryDeliveryCarton")
local takeBookFromCartonRemote = ReplicatedStorage:WaitForChild("TakeBookFromCarton")
local bookPickupNoticeRemote = ReplicatedStorage:WaitForChild("BookPickupNotice")
local shelfBookPlacementResultRemote = ReplicatedStorage:WaitForChild("ShelfBookPlacementResult")
local function isShelfModelName(name)
	local normalizedName = string.lower(name)
	return normalizedName == "single wooden shelf" or normalizedName == "double wooden shelf"
end
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(1)
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
local slotCount = 6
local boardRemote = ReplicatedStorage:WaitForChild("SetSkateboarding")
local boardTemplate = ReplicatedStorage:WaitForChild("Skateboard")

local PLUM = Color3.fromRGB(129, 45, 78)
local PINK = Color3.fromRGB(238, 160, 185)
local GREEN = Color3.fromRGB(82, 126, 91)
local BAR_BLACK = Color3.fromRGB(10, 9, 12)
local SLOT_BLACK = Color3.fromRGB(18, 16, 20)
local EQUIPPED_FILL = Color3.fromRGB(154, 43, 93)
local EQUIPPED_BORDER = Color3.fromRGB(255, 148, 204)
local LIGHT_TEXT = Color3.fromRGB(255, 247, 231)

local gui = Instance.new("ScreenGui")
gui.Name = "InventoryGUI"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = playerGui

local noticeGui = Instance.new("ScreenGui")
noticeGui.Name = "BookPickupNoticeGUI"
noticeGui.ResetOnSpawn = false
noticeGui.DisplayOrder = 100
noticeGui.IgnoreGuiInset = false
noticeGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
noticeGui.Parent = playerGui

local noticeFrame = Instance.new("Frame")
noticeFrame.Name = "BookPickupNotice"
noticeFrame.AnchorPoint = Vector2.new(0.5, 0)
noticeFrame.Position = UDim2.new(0.5, 0, 0, 76)
noticeFrame.Size = UDim2.new(0.9, 0, 0, 54)
noticeFrame.BackgroundColor3 = Color3.new(0, 0, 0)
noticeFrame.BackgroundTransparency = 1
noticeFrame.BorderSizePixel = 0
noticeFrame.Visible = false
noticeFrame.Parent = noticeGui
Instance.new("UICorner", noticeFrame).CornerRadius = UDim.new(0, 10)

local noticeText = Instance.new("TextLabel")
noticeText.Name = "NoticeText"
noticeText.Size = UDim2.fromScale(1, 1)
noticeText.Position = UDim2.fromScale(0, 0)
noticeText.BackgroundTransparency = 1
noticeText.Font = Enum.Font.GothamBold
noticeText.TextColor3 = Color3.fromRGB(255, 75, 86)
noticeText.TextSize = 24
noticeText.TextWrapped = true
noticeText:SetAttribute("IgnoreResolutionTextScale", true)
noticeText.Parent = noticeFrame

local noticeSound = Instance.new("Sound")
noticeSound.Name = "BookPickupWarningSound"
noticeSound.SoundId = "rbxassetid://138090596"
noticeSound.Volume = 0.23
noticeSound.Parent = SoundService

local noticeId = 0
local lastNoticeType = nil
local lastNoticeAt = 0
local function showNoticeMessage(message, buildWarning)
	if type(message) ~= "string" then
		return
	end
	local now = os.clock()
	if message == lastNoticeType and now - lastNoticeAt < 0.25 then
		return
	end
	lastNoticeType = message
	lastNoticeAt = now
	noticeId += 1
	local currentNoticeId = noticeId
	noticeText.Text = message
	noticeFrame.BackgroundTransparency = if buildWarning == true then 0.35 else 1
	noticeFrame.Visible = true
	if noticeSound.IsPlaying then
		noticeSound:Stop()
	end
	noticeSound.TimePosition = 0
	noticeSound:Play()
	task.delay(2, function()
		if noticeId == currentNoticeId then
			noticeFrame.Visible = false
		end
	end)
end

local function showPickupNotice(noticeType)
	local message = if noticeType == "InventoryFull" then "Inventory is full!"
		elseif noticeType == "DamagedBook" then "Damaged book! Throw it away at your trash can."
		elseif noticeType == "InventoryLoading" then "Inventory is loading. Try again shortly."
		elseif noticeType == "DeliveryNotReceived" then "Sign with the delivery rider to receive your books."
		else nil
	showNoticeMessage(message)
end

bookPickupNoticeRemote.OnClientEvent:Connect(showPickupNotice)
shelfBookPlacementResultRemote.OnClientEvent:Connect(showNoticeMessage)

local localWarning = Instance.new("BindableEvent")
localWarning.Name = "ShowWarning"
localWarning.Event:Connect(showNoticeMessage)
localWarning.Parent = noticeGui

local function warnTableBookPickup(book, heldTool)
	if not book or book:GetAttribute("IsTableBook") ~= true
		or not heldTool or heldTool:GetAttribute("IsBook") ~= true then
		return false
	end
	local detector = book:FindFirstChild("BookShelfPickupClickDetector")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not detector or not root or (root.Position - book.Position).Magnitude > detector.MaxActivationDistance then
		return false
	end
	showNoticeMessage("Put away your held item first.")
	return true
end

local boundBookPickupClickDetectors = setmetatable({}, {__mode = "k"})
local function bindBookPickupClickDetector(instance)
	if not instance:IsA("ClickDetector")
		or (instance.Name ~= "BookPickupClickDetector"
			and instance.Name ~= "BookShelfPickupClickDetector")
		or boundBookPickupClickDetectors[instance] then
		return
	end
	boundBookPickupClickDetectors[instance] = true
	instance.MouseClick:Connect(function(clickingPlayer)
		if clickingPlayer and clickingPlayer ~= player then
			return
		end
		local character = player.Character
		local heldTool = character and character:FindFirstChildOfClass("Tool")
		local book = instance.Parent
		if warnTableBookPickup(book, heldTool) then return end
		if book and book:IsA("BasePart") and book:GetAttribute("IsCartonBook") == true then
			if not heldTool and book.Parent and not book.Parent:GetAttribute("InInventory")
				and not book.Parent:GetAttribute("CarryHome") then
				takeBookFromCartonRemote:FireServer(book)
			end
		end
	end)
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	bindBookPickupClickDetector(descendant)
end
Workspace.DescendantAdded:Connect(bindBookPickupClickDetector)

local boundShelfPlacementClickDetectors = setmetatable({}, {__mode = "k"})
local function bindShelfPlacementClickDetector(instance)
	if not instance:IsA("ClickDetector") or instance.Name ~= "PlaceHeldBookClickDetector"
		or boundShelfPlacementClickDetectors[instance] then
		return
	end
	boundShelfPlacementClickDetectors[instance] = true
	instance.MouseClick:Connect(function(clickingPlayer)
		if clickingPlayer and clickingPlayer ~= player then
			return
		end
		local character = player.Character
		local heldTool = character and character:FindFirstChildOfClass("Tool")
		local part = instance.Parent
		if not heldTool or heldTool:GetAttribute("IsBook") ~= true or not part or not part:IsA("BasePart") then
			return
		end
		local ancestor = part.Parent
		while ancestor and ancestor ~= Workspace do
			if ancestor:IsA("Model") and isShelfModelName(ancestor.Name) then
				local shelf = ancestor
				task.delay(0.15, function()
					local currentTool = player.Character and player.Character:FindFirstChildOfClass("Tool")
					if currentTool and currentTool:GetAttribute("IsBook") == true and shelf.Parent then
						placeBookOnShelfRemote:FireServer(shelf, part.Position)
					end
				end)
				return
			end
			ancestor = ancestor.Parent
		end
	end)
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	bindShelfPlacementClickDetector(descendant)
end
Workspace.DescendantAdded:Connect(bindShelfPlacementClickDetector)

local bar = Instance.new("Frame")
bar.Name = "InventoryBar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -18)
bar.Size = UDim2.fromOffset(478, 70)
bar.BackgroundColor3 = BAR_BLACK
bar.BackgroundTransparency = 0.22
bar.BorderSizePixel = 0
bar.Parent = gui

local function updateInventoryBarVisibility()
	bar.Visible = player:GetAttribute("BuildModeOpen") ~= true
	if not bar.Visible then boardRemote:FireServer(false) end
end

player:GetAttributeChangedSignal("BuildModeOpen"):Connect(updateInventoryBarVisibility)
updateInventoryBarVisibility()

local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0, 14)
barCorner.Parent = bar

local barStroke = Instance.new("UIStroke")
barStroke.Color = PINK
barStroke.Transparency = 0.12
barStroke.Thickness = 1.75
barStroke.Parent = bar

local bookTitle = Instance.new("TextLabel")
bookTitle.Name = "EquippedBookTitle"
bookTitle.AnchorPoint = Vector2.new(0.5, 1)
bookTitle.Position = UDim2.new(0.5, 0, 0, -8)
bookTitle.Size = UDim2.fromOffset(0, 30)
bookTitle.AutomaticSize = Enum.AutomaticSize.X
bookTitle.BackgroundColor3 = BAR_BLACK
bookTitle.BackgroundTransparency = 0.16
bookTitle.BorderSizePixel = 0
bookTitle.Font = Enum.Font.GothamBold
bookTitle.TextSize = 15
bookTitle.TextColor3 = LIGHT_TEXT
bookTitle.Text = ""
bookTitle.Visible = false
bookTitle.Parent = bar

local titlePadding = Instance.new("UIPadding")
titlePadding.PaddingLeft = UDim.new(0, 14)
titlePadding.PaddingRight = UDim.new(0, 14)
titlePadding.Parent = bookTitle
barCorner:Clone().Parent = bookTitle

local slotsFrame = Instance.new("Frame")
slotsFrame.Name = "Slots"
slotsFrame.AnchorPoint = Vector2.new(0.5, 0.5)
slotsFrame.Position = UDim2.fromScale(0.5, 0.5)
slotsFrame.Size = UDim2.new(1, -16, 0, 58)
slotsFrame.BackgroundTransparency = 1
slotsFrame.Parent = bar

local slotsLayout = Instance.new("UIListLayout")
slotsLayout.FillDirection = Enum.FillDirection.Horizontal
slotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
slotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
slotsLayout.Padding = UDim.new(0, 8)
slotsLayout.SortOrder = Enum.SortOrder.LayoutOrder
slotsLayout.Parent = slotsFrame

local keyCodes = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
}

local slotButtons = {}
local slotTools = {}
local toolOrder = {}
local watchedToolConnections = {}
local characterConnections = {}
local currentCharacter
local function boardEquipped()
	return currentCharacter and currentCharacter:FindFirstChild("Skateboard") ~= nil
end

local function toggleBoard()
	if not currentCharacter or not bar.Visible or not gui.Enabled then return end
	boardRemote:FireServer(not boardEquipped())
end

local function boardIcon(button)
	local view = Instance.new("Frame")
	view.Name = "SkateboardPreview"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	for index, name in ipairs({"GuitarPrint", "SkullPrint"}) do
		local art = boardTemplate:WaitForChild(name):WaitForChild("Artwork"):WaitForChild("Print"):Clone()
		art.Size = UDim2.fromOffset(46 * art.ImageRectSize.X / art.ImageRectSize.Y, 46)
		art.Position = UDim2.fromOffset(17 + (index - 1) * 18, 4)
		art.Parent = view
	end
	view.Parent = button
	local key = Instance.new("TextLabel")
	key.Name = "Shortcut"
	key.Size = UDim2.fromOffset(16, 16)
	key.BackgroundTransparency = 1
	key.Font = Enum.Font.GothamBold
	key.TextSize = 12
	key.TextColor3 = LIGHT_TEXT
	key.Text = "R"
	key:SetAttribute("IgnoreResolutionTextScale", true)
	key.Parent = button
end

local function getTools()
	local discoveredTools = {}
	local available = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	local function addToolsFrom(container)
		if not container then
			return
		end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and not available[child] then
				available[child] = true
				table.insert(discoveredTools, child)
			end
		end
	end
	addToolsFrom(backpack)
	addToolsFrom(currentCharacter)
	local tools = {}
	for _, tool in ipairs(toolOrder) do
		if available[tool] then
			table.insert(tools, tool)
			available[tool] = nil
		end
	end
	for _, tool in ipairs(discoveredTools) do
		if available[tool] then
			table.insert(tools, tool)
			available[tool] = nil
		end
	end
	toolOrder = tools
	return tools
end

local function addCoverBlock(parent, name, position, size, color, round)
	local block = Instance.new("Frame")
	block.Name = name
	block.Position = position
	block.Size = size
	block.BackgroundColor3 = color
	block.BorderSizePixel = 0
	block.ZIndex = parent.ZIndex + 1
	block.Parent = parent
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = block
	end
	return block
end

local function addCoverPrint(parent, name, text, position, size, textSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = color
	label.TextSize = textSize
	label.TextScaled = true
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label:SetAttribute("IgnoreResolutionTextScale", true)
	label.ZIndex = parent.ZIndex + 2
	label.Parent = parent
	return label
end

local function makeCartonIcon(button)
	local offset = UDim2.fromOffset
	local paper = Color3.fromRGB(244, 231, 204)
	local red = Color3.fromRGB(179, 28, 33)
	local ink = Color3.fromRGB(58, 43, 48)
	local box = addCoverBlock(button, "CartonIcon", UDim2.fromScale(0.5, 0.5), offset(44, 32), paper)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	addCoverBlock(box, "Lid", offset(0, 0), offset(44, 6), Color3.fromRGB(210, 177, 135))
	addCoverBlock(box, "Tape", offset(18, 0), offset(8, 6), paper)
	addCoverBlock(box, "RedHeaderBand", offset(0, 6), offset(44, 5), red)
	addCoverPrint(box, "BookPackageTitle", "日本書籍", offset(2, 14), offset(27, 11), 8, ink)
	local seal = addCoverBlock(box, "BookstoreSeal", offset(30, 14), offset(12, 12), red, true)
	addCoverPrint(seal, "SealCharacter", "書", offset(1, 1), offset(10, 10), 9, Color3.new(1, 1, 1))
	local count = addCoverPrint(box, "Count", "", offset(24, 25), offset(24, 14), 11, Color3.new(1, 1, 1))
	count.BackgroundColor3 = ink
	count.BackgroundTransparency = 0
	count.BorderSizePixel = 0
	Instance.new("UICorner", count).CornerRadius = UDim.new(0, 5)
	box.Visible = false
end

local function isBookTool(tool)
	if tool:GetAttribute("IsBook") == true then
		return true
	end
	local lowerName = string.lower(tool.Name)
	return lowerName == "journey japan" or lowerName == "gourmet nippon" or string.find(lowerName, "weekly magazine", 1, true) ~= nil
		or string.find(lowerName, "morning sun newspaper", 1, true) ~= nil
		or string.find(lowerName, "tokyo times", 1, true) ~= nil
		or string.find(lowerName, "mainichi news", 1, true) ~= nil
end

-- Miniature front covers use the same colors and subjects as the physical books.
local miniBooks = {}
local function miniBook(source, title, heading, sky, band, ground, motif)
	local style = {
		Heading = heading, Sky = Color3.fromHex(sky), Band = Color3.fromHex(band),
		Ground = Color3.fromHex(ground), Motif = motif,
	}
	miniBooks[source], miniBooks[title] = style, style
end

miniBook("DreamAdventure", "Dream Adventure", "ゆめを", "CBB6FF", "68207D", "9571CE", "castle")
miniBook("MyAdventureJourney", "My Adventure Journey", "ぼくの旅", "8AD5FF", "653A96", "87BD55", "cape")
miniBook("StrawberryForest", "Strawberry Forest", "いちごの森", "ACE1FF", "C52668", "79B84F", "berry")
miniBook("AnimalEncyclopedia", "Animal Encyclopedia", "どうぶつ", "94DBFF", "288643", "83BE45", "panda")
miniBook("SeaCreaturesEncyclopedia", "Sea Creatures Encyclopedia", "うみの", "60C5FF", "274696", "1466AC", "octopus")
miniBook("PlantEncyclopedia", "Plant Encyclopedia", "しょくぶつ", "B1E4FF", "428537", "88B443", "flower")
miniBook("StudyGuide", "Study Guide", "おべんきょう", "FFF0DE", "82439E", "C48A65", "pencil")
miniBook("ICanDoItWorkBook", "I Can Do It! Work Book", "できる！", "B1DEFF", "E7A11E", "FFD858", "check")
miniBook("ReadyToLearn", "Ready To Learn", "まなびの", "BBDEFF", "964EA4", "F18CB5", "books")
miniBook("CatStory", "A Story Begins with a Cat", "ねこと、物語", "FAD7EC", "A74991", "99B45A", "blossom")
miniBook("LittleLibrary", "The Little Library", "小さな図書館", "FFE7B9", "52633E", "B88758", "library")
miniBook("LibraryOfStars", "The Library of Stars", "星空の図書館", "343577", "20214E", "685599", "moon")

local function drawMiniBook(cover, tool)
	local style = miniBooks[tool:GetAttribute("BookSourcePart")] or miniBooks[tool.Name]
	if not style then return false end
	local motif = style.Motif
	local offset, rgb = UDim2.fromOffset, Color3.fromHex
	local cream, ink, gold = rgb("FFF5DC"), rgb("392337"), rgb("FFCA39")
	local hair, face, red = rgb("623731"), rgb("FFD0AF"), rgb("E44660")
	local function block(name,x,y,w,h,color,round)
		return addCoverBlock(cover,name,offset(x,y),offset(w,h),color,round)
	end
	local function mark(value,x,y,size,color)
		addCoverPrint(cover,"Detail",value,offset(x,y),offset(size,size),size,color)
	end
	cover.BackgroundColor3 = style.Sky
	block("Series",0,0,34,5,style.Band)
	block("TitlePaper",2,6,30,10,cream,true)
	addCoverPrint(cover,"Title",style.Heading,offset(3,6),offset(28,10),8,
		if motif=="check" then rgb("1950AA") elseif motif=="panda" then rgb("DE6512") else style.Band)
	block("Ground",0,34,34,12,style.Ground)
	if motif=="moon" then
		block("Moon",22,17,10,10,cream,true)
		block("Shadow",25,16,8,8,style.Sky,true)
		mark("★",1,17,7,gold)
	elseif motif=="library" or motif=="books" then
		for i,color in ipairs({red,style.Band,gold}) do block("Book",20,18+i*4,13,3,color) end
	elseif motif=="castle" then
		block("Castle",20,26,12,10,cream)
		for _,x in ipairs({20,27}) do
			block("Tower",x,23,5,9,cream)
			mark("▲",x-1,17,7,style.Band)
		end
	elseif motif=="flower" then
		block("Stem",26,26,2,12,style.Band)
		mark("✿",20,17,14,gold)
		mark("●",24,21,6,hair)
	elseif motif=="berry" then
		block("Berry",21,24,11,13,red,true)
		mark("✿",22,18,9,rgb("317639"))
		for _,x in ipairs({23,28}) do block("Seed",x,29,2,2,gold,true) end
	elseif motif=="panda" or motif=="octopus" then
		local panda = motif=="panda"
		local coral = rgb("FF7767")
		for _,x in ipairs({20,28}) do
			block("Detail",x,if panda then 23 else 19,5,5,if panda then ink else cream,true)
		end
		if not panda then
			for x=20,32,4 do block("Tentacle",x,33,3,7,coral,true) end
		end
		block("Animal",19,25,15,12,if panda then cream else coral,true)
		for _,x in ipairs({22,29}) do block("Eye",x,29,3,4,ink,true) end
	elseif motif=="pencil" or motif=="check" then
		block("Sheet",21,19,11,16,cream)
		if motif=="check" then mark("✓",20,20,13,red)
		else block("Pencil",25,18,4,17,gold).Rotation = 30 end
	elseif motif=="blossom" then
		mark("✿",18,16,11,rgb("F979A0"))
		mark("✿",26,21,8,cream)
	else
		mark("▲",18,20,15,rgb("466DA6"))
		mark("★",23,15,8,gold)
	end

	local reader = motif=="library" or motif=="blossom" or motif=="moon"
	block("Hair",2,19,18,21,if motif=="moon" then ink else hair,true)
	block("Blouse",5,33,14,11,if motif=="cape" then red else cream,true)
	block("Face",6,24,13,11,face,true)
	block("Fringe",4,20,13,7,hair,true).Rotation = -12
	for _,x in ipairs({9,15}) do block("Eye",x,28,2,if motif=="library" then 1 else 3,ink,true) end
	mark(if motif=="blossom" or motif=="panda" then "✿" else "★",1,21,7,gold)
	if reader or motif=="pencil" or motif=="check" or motif=="books" then
		block("OpenBook",10,35,7,8,style.Band).Rotation = 12
		block("OpenBook",17,35,7,8,style.Band).Rotation = -12
		block("Kitten",24,36,9,7,cream,true)
		for _,x in ipairs({24,30}) do
			mark("▲",x-1,33,5,if motif=="moon" then hair else gold)
			block("CatEye",x+1,39,2,1,ink)
		end
	else
		block("Outfit",7,36,10,8,if motif=="flower" or motif=="berry" then red else style.Band)
	end
	block("Trim",0,44,34,2,style.Band)
	return true
end

local function makeBookCoverDesign(button, tool)
	local cover = Instance.new("Frame")
	cover.Name = "BookCoverDesign"
	cover.AnchorPoint = Vector2.new(0.5, 0.5)
	cover.Position = UDim2.fromScale(0.5, 0.5)
	cover.Size = UDim2.fromOffset(34, 46)
	cover.BackgroundColor3 = Color3.fromRGB(255, 247, 231)
	cover.BorderSizePixel = 0
	cover.ClipsDescendants = true
	cover.ZIndex = button.ZIndex + 1
	cover.Parent = button

	local coverCorner = Instance.new("UICorner")
	coverCorner.CornerRadius = UDim.new(0, 3)
	coverCorner.Parent = cover
	local coverStroke = Instance.new("UIStroke")
	coverStroke.Color = Color3.fromRGB(232, 208, 199)
	coverStroke.Thickness = 1
	coverStroke.Parent = cover

	if drawMiniBook(cover, tool) then return cover end

	local lowerName = string.lower(tool.Name)
	local ink = Color3.fromRGB(24, 24, 23)
	local newspaperRed = Color3.fromRGB(179, 28, 33)
	local mainichiRed = Color3.fromRGB(190, 22, 30)
	if lowerName == "journey japan" or lowerName == "gourmet nippon" then
		local travel = lowerName == "journey japan"
		local accent = if travel then Color3.fromRGB(128, 4, 40) else Color3.fromRGB(7, 51, 116)
		local offset = UDim2.fromOffset
		addCoverBlock(cover, "IssueBand", offset(0, 0), offset(34, 5), accent)
		addCoverPrint(cover, "IssueNumber", if travel then "No.294" else "No.367",
			offset(2, 0), offset(30, 5), 4, Color3.new(1, 1, 1))
		addCoverPrint(cover, "MagazineTitle", if travel then "旅の日本" else "グルメ日本",
			offset(2, 6), offset(30, 9), 7, accent)
		addCoverPrint(cover, "MagazineSubtitle", if travel then "JOURNEY JAPAN" else "GOURMET NIPPON",
			offset(2, 16), offset(30, 4), 3, ink)
		addCoverBlock(cover, "Footer", offset(0, 43), offset(34, 3), accent)
		if travel then
			local vermilion = Color3.fromRGB(215, 49, 29)
			addCoverBlock(cover, "Lake", offset(0, 36), offset(34, 7), Color3.fromRGB(123, 193, 224))
			addCoverPrint(cover, "Fuji", "▲", offset(8, 19), offset(24, 19), 18, Color3.fromRGB(70, 127, 190))
			addCoverPrint(cover, "Blossom", "✿", offset(1, 21), offset(10, 10), 9, PINK)
			local gate = addCoverBlock(cover, "Torii", offset(5, 30), offset(19, 2), ink)
			addCoverBlock(gate, "LeftPost", offset(3, 2), offset(2, 10), vermilion)
			addCoverBlock(gate, "RightPost", offset(14, 2), offset(2, 10), vermilion)
			addCoverBlock(gate, "Crossbar", offset(1, 4), offset(17, 2), vermilion)
		else
			local gold = Color3.fromRGB(248, 162, 42)
			addCoverPrint(cover, "Steam", "〰", offset(8, 20), offset(14, 6), 5, newspaperRed)
			addCoverBlock(cover, "Chopsticks", offset(18, 25), offset(15, 2), newspaperRed).Rotation = -35
			addCoverBlock(cover, "BowlFoot", offset(11, 39), offset(12, 2), accent)
			local bowl = addCoverBlock(cover, "RamenBowl", offset(5, 27), offset(24, 13), accent, true)
			local soup = addCoverBlock(bowl, "Broth", offset(1, 0), offset(22, 7), gold, true)
			local egg = addCoverBlock(soup, "Egg", offset(3, 0), offset(8, 6), Color3.new(1, 1, 1), true)
			addCoverBlock(egg, "Yolk", offset(2, 1), offset(4, 4), gold, true)
			addCoverBlock(soup, "Scallion", offset(13, 1), offset(5, 4), Color3.fromRGB(74, 131, 50), true)
		end
	elseif string.find(lowerName, "japan life", 1, true) then
		local magazineRed = Color3.fromRGB(198, 31, 47)
		addCoverBlock(cover, "MagazineRedHeader", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 5), magazineRed)
		addCoverPrint(cover, "MagazineMasthead", utf8.char(0x6700, 0x65B0, 0x306E, 0x30C8, 0x30EC, 0x30F3, 0x30C9),
			UDim2.fromOffset(2, 0), UDim2.new(1, -4, 0, 5), 4, Color3.new(1, 1, 1))
		addCoverPrint(cover, "MagazineTitle", utf8.char(0x9031, 0x520A, 0x30DE, 0x30AC, 0x30B8, 0x30F3),
			UDim2.fromOffset(2, 7), UDim2.new(1, -4, 0, 9), 7, magazineRed)
		addCoverPrint(cover, "MagazineFeature", utf8.char(0x65E5, 0x672C, 0x306E, 0x9B45, 0x529B),
			UDim2.fromOffset(2, 17), UDim2.new(1, -4, 0, 6), 5, ink)
		addCoverBlock(cover, "MagazineRule", UDim2.fromOffset(4, 24), UDim2.new(1, -8, 0, 1), magazineRed)
		addCoverBlock(cover, "MagazineSun", UDim2.new(0.5, -9, 0, 28), UDim2.fromOffset(18, 15), Color3.fromRGB(229, 38, 53), true)
		addCoverPrint(cover, "MagazineFuji", utf8.char(0x25B2),
			UDim2.new(0.5, -12, 0, 29), UDim2.fromOffset(24, 17), 20, Color3.fromRGB(86, 119, 163))
		addCoverBlock(cover, "MagazinePetal1", UDim2.fromOffset(4, 34), UDim2.fromOffset(4, 4), PINK, true)
		addCoverBlock(cover, "MagazinePetal2", UDim2.fromOffset(26, 26), UDim2.fromOffset(4, 4), PINK, true)
	elseif string.find(lowerName, "tokyo", 1, true) then
		addCoverPrint(cover, "TokyoTimesMasthead", utf8.char(0x6771, 0x4EAC, 0x30BF, 0x30A4, 0x30E0, 0x30BA),
			UDim2.fromOffset(1, 4), UDim2.new(1, -2, 0, 9), 6, ink)
		addCoverPrint(cover, "TokyoTimesSubmasthead", "T O K Y O   T I M E S",
			UDim2.fromOffset(2, 13), UDim2.new(1, -4, 0, 4), 3, ink)
		addCoverPrint(cover, "TokyoTimesHeadline", utf8.char(0x6771, 0x4EAC, 0x304B, 0x3089, 0x4E16, 0x754C, 0x3078),
			UDim2.fromOffset(2, 18), UDim2.new(1, -4, 0, 5), 4, ink)
		local cityPhoto = addCoverBlock(cover, "TokyoTimesCityPhoto", UDim2.fromOffset(3, 25), UDim2.new(1, -6, 0, 14), Color3.fromRGB(190, 190, 186))
		addCoverBlock(cityPhoto, "PhotoSky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.65), Color3.fromRGB(225, 224, 220))
		for index, height in ipairs({5, 8, 6, 10, 7, 9}) do
			addCoverBlock(cityPhoto, "TokyoBuilding" .. index,
				UDim2.new((index - 1) * 0.17, 0, 1, -height),
				UDim2.new(0.12, 0, 0, height), Color3.fromRGB(75, 75, 72))
		end
		addCoverBlock(cityPhoto, "TokyoTower", UDim2.new(0.73, 0, 0, 2), UDim2.fromOffset(2, 11), newspaperRed)
		addCoverBlock(cover, "TokyoTimesRule", UDim2.fromOffset(3, 41), UDim2.new(1, -6, 0, 2), newspaperRed)
		addCoverPrint(cover, "TokyoTimesFooter", utf8.char(0x3064, 0x306A, 0x304C, 0x308B, 0x672A, 0x6765),
			UDim2.fromOffset(2, 42), UDim2.new(1, -4, 0, 4), 3, ink)
	elseif string.find(lowerName, "mainichi", 1, true) then
		addCoverBlock(cover, "MainichiTopRule", UDim2.fromOffset(3, 5), UDim2.new(1, -6, 0, 1), mainichiRed)
		addCoverBlock(cover, "MainichiCrest", UDim2.fromOffset(3, 10), UDim2.fromOffset(10, 10), mainichiRed, true)
		addCoverPrint(cover, "MainichiCrestFlower", utf8.char(0x273F),
			UDim2.fromOffset(3, 10), UDim2.fromOffset(10, 10), 8, Color3.new(1, 1, 1))
		addCoverPrint(cover, "MainichiMasthead", utf8.char(0x6BCE, 0x65E5, 0x65B0, 0x805E),
			UDim2.fromOffset(13, 9), UDim2.new(1, -15, 0, 8), 6, ink)
		addCoverPrint(cover, "MainichiEnglishTitle", "M A I N I C H I",
			UDim2.fromOffset(12, 17), UDim2.new(1, -14, 0, 4), 3, ink)
		addCoverBlock(cover, "MainichiMastheadRule", UDim2.fromOffset(3, 22), UDim2.new(1, -6, 0, 1), mainichiRed)
		addCoverPrint(cover, "MainichiHeadline", utf8.char(0x65E5, 0x672C, 0x306E, 0x98DB, 0x8E8D, 0x3078),
			UDim2.fromOffset(2, 24), UDim2.new(1, -4, 0, 5), 4, ink)
		local mainichiPhoto = addCoverBlock(cover, "MainichiFujiPhoto", UDim2.fromOffset(3, 30), UDim2.new(1, -6, 0, 13), Color3.fromRGB(79, 142, 196))
		addCoverBlock(mainichiPhoto, "MainichiPhotoSky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.7), Color3.fromRGB(181, 213, 234))
		addCoverPrint(mainichiPhoto, "MainichiMountFuji", utf8.char(0x25B2),
			UDim2.new(0.28, 0, 0.04, 0), UDim2.new(0.5, 0, 0.9, 0), 13, Color3.fromRGB(245, 245, 240))
		addCoverBlock(mainichiPhoto, "MainichiPhotoWater", UDim2.new(0, 0, 0.86, 0), UDim2.new(1, 0, 0.14, 0), Color3.fromRGB(91, 153, 187))
		addCoverBlock(cover, "MainichiFooter", UDim2.fromOffset(3, 45), UDim2.new(1, -6, 0, 1), mainichiRed)
	else
		addCoverBlock(cover, "AsahiTopRule", UDim2.fromOffset(3, 4), UDim2.new(1, -6, 0, 1), ink)
		addCoverPrint(cover, "AsahiMasthead", utf8.char(0x671D, 0x65E5, 0x65B0, 0x805E),
			UDim2.fromOffset(1, 6), UDim2.new(1, -2, 0, 8), 6, ink)
		addCoverBlock(cover, "AsahiRedBanner", UDim2.fromOffset(4, 15), UDim2.new(1, -8, 0, 4), newspaperRed)
		addCoverPrint(cover, "AsahiEnglishMasthead", "THE ASAHI SHIMBUN",
			UDim2.fromOffset(4, 15), UDim2.new(1, -8, 0, 4), 3, Color3.new(1, 1, 1))
		addCoverPrint(cover, "AsahiHeadline", utf8.char(0x65E5, 0x672C, 0x306E, 0x672A, 0x6765, 0x3078),
			UDim2.fromOffset(2, 20), UDim2.new(1, -4, 0, 6), 4, ink)
		local asahiPhoto = addCoverBlock(cover, "AsahiFujiPhoto", UDim2.fromOffset(3, 28), UDim2.new(1, -6, 0, 13), Color3.fromRGB(190, 190, 186))
		addCoverBlock(asahiPhoto, "AsahiPhotoSky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.65), Color3.fromRGB(225, 224, 220))
		addCoverPrint(asahiPhoto, "AsahiMountFuji", utf8.char(0x25B2),
			UDim2.new(0.24, 0, 0.02, 0), UDim2.new(0.52, 0, 0.95, 0), 14, Color3.fromRGB(75, 75, 72))
		addCoverBlock(asahiPhoto, "AsahiPhotoGround", UDim2.new(0, 0, 0.86, 0), UDim2.new(1, 0, 0.14, 0), Color3.fromRGB(75, 75, 72))
		addCoverBlock(cover, "AsahiBottomRule", UDim2.fromOffset(3, 43), UDim2.new(1, -6, 0, 1), newspaperRed)
	end
	return cover
end

local function refreshSlots()
	for _, connection in ipairs(watchedToolConnections) do
		connection:Disconnect()
	end
	table.clear(watchedToolConnections)

	local tools = getTools()
	local equippedTitle
	for index, button in ipairs(slotButtons) do
		if index == slotCount + 1 then
			local equipped = boardEquipped()
			button.BackgroundColor3 = if equipped then EQUIPPED_FILL else PLUM
			button.UIStroke.Color = if equipped then EQUIPPED_BORDER else PINK
			button.UIStroke.Thickness = if equipped then 3 else 1
			button.UIStroke.Transparency = 0
			if equipped then equippedTitle = "Skateboard" end
			continue
		end
		local tool = tools[index]
		slotTools[index] = tool
		button.DamageBadge.Visible = tool ~= nil and tool:GetAttribute("Damaged") == true
		local icon = button:FindFirstChild("ToolIcon")
		local nameLabel = button:FindFirstChild("ToolName")
		local oldBookDesign = button:FindFirstChild("BookCoverDesign")
		if oldBookDesign then
			oldBookDesign:Destroy()
		end
		local equipped = tool ~= nil and tool.Parent == currentCharacter

		local carton = button.CartonIcon
		carton.Visible = tool ~= nil and tool:GetAttribute("IsDeliveryCarton") == true
		button.BackgroundColor3 = if equipped then EQUIPPED_FILL else SLOT_BLACK
		button.BackgroundTransparency = if equipped then 0 else 0.12
		button.Active = tool ~= nil
		button.AutoButtonColor = tool ~= nil and not equipped
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if equipped then EQUIPPED_BORDER else PINK
			stroke.Transparency = if equipped then 0 else 0.48
			stroke.Thickness = if equipped then 3 else 1
		end

		if tool then
			if carton.Visible then
				icon.Visible = false
				nameLabel.Visible = false
				carton.Count.Text = "×" .. tostring(tool:GetAttribute("DeliveryBookCount") or 0)
				table.insert(watchedToolConnections, tool:GetAttributeChangedSignal("DeliveryBookCount"):Connect(refreshSlots))
			elseif isBookTool(tool) then
				if equipped then equippedTitle = tool.Name .. (if tool:GetAttribute("Damaged") then " (Damaged)" else "") end
				icon.Visible = false
				icon.Image = ""
				nameLabel.Visible = false
				local drawn, err = pcall(makeBookCoverDesign, button, tool)
				if not drawn then
					local partial = button:FindFirstChild("BookCoverDesign")
					if partial then partial:Destroy() end
					nameLabel.Text = tool.Name
					nameLabel.Visible = true
					warn("Could not draw inventory cover for " .. tool.Name, err)
				end
			else
				local textureId = tool.TextureId
				icon.Visible = textureId ~= ""
				icon.Image = textureId
				nameLabel.Visible = textureId == ""
				nameLabel.Text = tool.Name
				table.insert(watchedToolConnections, tool:GetPropertyChangedSignal("Name"):Connect(refreshSlots))
				table.insert(watchedToolConnections, tool:GetPropertyChangedSignal("TextureId"):Connect(refreshSlots))
			end
		else
			icon.Visible = false
			icon.Image = ""
			nameLabel.Visible = false
		end
	end
	bookTitle.Text = equippedTitle or ""
	bookTitle.Visible = equippedTitle ~= nil
end

local function makeSlot(index)
	local button = Instance.new("TextButton")
	button.Name = "InventorySlot" .. index
	button.LayoutOrder = index
	button.Size = UDim2.fromOffset(58, 54)
	button.BackgroundColor3 = SLOT_BLACK
	button.BackgroundTransparency = 0.12
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = ""
	button.Parent = slotsFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = PINK
	stroke.Transparency = 0.48
	stroke.Thickness = 1
	stroke.Parent = button
	if index == slotCount + 1 then
		button.Name = "SkateboardSlot"
		button.AutoButtonColor = true
		boardIcon(button)
		button.Activated:Connect(toggleBoard)
		slotButtons[index] = button
		return
	end
	makeCartonIcon(button)
	local badge = Instance.new("TextLabel")
	badge.Name = "DamageBadge"
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, -2, 0, 2)
	badge.Size = UDim2.fromOffset(20, 20)
	badge.BackgroundColor3 = Color3.fromRGB(214, 35, 49)
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 16
	badge.Text = "!"
	badge.Visible = false
	badge.ZIndex = 20
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0.5, 0)
	badge.Parent = button

	local icon = Instance.new("ImageLabel")
	icon.Name = "ToolIcon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.new(1, -8, 1, -8)
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Visible = false
	icon.Parent = button

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "ToolName"
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.new(0.5, 0, 1, -4)
	nameLabel.Size = UDim2.new(1, -8, 0, 24)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextColor3 = LIGHT_TEXT
	nameLabel.TextSize = 9
	nameLabel.TextWrapped = true
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel:SetAttribute("IgnoreResolutionTextScale", true)
	nameLabel.Parent = button

	button.Activated:Connect(function()
		local tool = slotTools[index]
		local humanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if not tool or not humanoid then
			return
		end
		if tool.Parent == currentCharacter then
			humanoid:UnequipTools()
		else
			humanoid:EquipTool(tool)
		end
	end)

	slotButtons[index] = button
end

for index = 1, slotCount + 1 do
	makeSlot(index)
end

local function bindCharacter(character)
	for _, connection in ipairs(characterConnections) do
		connection:Disconnect()
	end
	table.clear(characterConnections)
	currentCharacter = character
	if character then
		table.insert(characterConnections, character.ChildAdded:Connect(refreshSlots))
		table.insert(characterConnections, character.ChildRemoved:Connect(refreshSlots))
	end
	refreshSlots()
end

local backpackConnections = {}
local watchedBackpack
local function bindBackpack(backpack)
	if watchedBackpack == backpack then
		return
	end
	for _, connection in ipairs(backpackConnections) do
		connection:Disconnect()
	end
	table.clear(backpackConnections)
	watchedBackpack = backpack
	if backpack then
		table.insert(backpackConnections, backpack.ChildAdded:Connect(refreshSlots))
		table.insert(backpackConnections, backpack.ChildRemoved:Connect(refreshSlots))
	end
	refreshSlots()
end

player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		bindBackpack(child)
	end
end)
bindBackpack(player:WaitForChild("Backpack"))
player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(character)
	if currentCharacter == character then
		bindCharacter(nil)
	end
end)

if player.Character then
	bindCharacter(player.Character)
else
	refreshSlots()
end

local inventoryRefreshGeneration = 0
local function refreshAfterPlayerDataLoad()
	if player:GetAttribute("Land1ProgressReady") ~= true then
		return
	end
	inventoryRefreshGeneration += 1
	local generation = inventoryRefreshGeneration
	task.spawn(function()
		local lastCount = -1
		local stableCount = 0
		for _ = 1, 20 do
			if generation ~= inventoryRefreshGeneration then
				return
			end
			refreshSlots()
			local count = #getTools()
			if count == lastCount then
				stableCount += 1
				if stableCount >= 3 then
					return
				end
			else
				lastCount = count
				stableCount = 0
			end
			task.wait(0.1)
		end
	end)
end

player:GetAttributeChangedSignal("Land1ProgressReady"):Connect(refreshAfterPlayerDataLoad)
task.defer(refreshAfterPlayerDataLoad)

-- Keep prompts local to the owner, including deliveries and furniture streamed in later.
do
	local stock = ReplicatedStorage:WaitForChild("StockShelfFromCarton")
	local discard = ReplicatedStorage:WaitForChild("DiscardEmptyCarton")
	local heldPrompt, heldShelf, pointer
	local highlight = Instance.new("Highlight")
	highlight.Name = "StockingTarget"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = Color3.fromRGB(255, 175, 199)
	highlight.FillTransparency = 0.9
	highlight.OutlineColor = Color3.fromRGB(255, 213, 225)
	local function begin(prompt, shelf, input)
		if heldPrompt or player:GetAttribute("BuildModeOpen") then return end
		if not prompt.Parent or prompt.Parent.Parent ~= shelf then return end
		heldPrompt, heldShelf, pointer = prompt, shelf, input
		highlight.Adornee = shelf
		highlight.Parent = Workspace
		prompt:SetAttribute("StockHeld", true)
		stock:FireServer(shelf, true)
	end
	local function stop(prompt, shelf)
		if heldPrompt ~= prompt then return end
		heldPrompt, heldShelf, pointer = nil, nil, nil
		highlight.Parent = nil
		highlight.Adornee = nil
		prompt:SetAttribute("StockHeld", false)
		stock:FireServer(shelf, false)
	end
	local prompts = {}
	local trashBook
	local function canSeeStockPrompt(root, board)
		if not root or not board or not board:IsA("BasePart") then return false end
		local offset = board.Position - root.Position
		if offset.Magnitude > 7 then return false end

		-- Shelf boards face local +X, with their width along local Z.
		local position = board.CFrame:PointToObjectSpace(root.Position)
		if position.X > 0 and math.abs(position.Z) <= board.Size.Z / 2 then return true end

		-- From an angle, use the avatar's horizontal facing direction.
		local toward = Vector3.new(offset.X, 0, offset.Z)
		local look = root.CFrame.LookVector
		local facing = Vector3.new(look.X, 0, look.Z)
		return toward:Dot(facing) > toward.Magnitude * facing.Magnitude * math.cos(math.rad(35))
	end
	local function refresh()
		local character = player.Character
		local land = Workspace:FindFirstChild("LandLayout")
		local plot = land and land:FindFirstChild("Land1Plot" .. tostring(player:GetAttribute("ClaimedPlot")))
		local wanted = {}
		local damagedTool
		local cartonTool
		local bookCount = 0
		if character and plot and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId
			and not player:GetAttribute("BuildModeOpen") then
			local tool = character:FindFirstChildOfClass("Tool")
			if tool and tool:GetAttribute("Damaged") then damagedTool = tool end
			if character:GetAttribute("HoldingCarton") and tool and tool:GetAttribute("IsDeliveryCarton") then
				cartonTool = tool
				bookCount = tool:GetAttribute("DeliveryBookCount") or 0
			end
			if damagedTool or cartonTool then
				local bin = plot:FindFirstChild("TrashCan")
				if bin and bin.Value then wanted[bin.Value] = bin.Value:FindFirstChild("Opening") end
			end
			if cartonTool and bookCount > 0 then
				local furniture = plot:FindFirstChild("PlacedFurniture")
				local root = character:FindFirstChild("HumanoidRootPart")
				if furniture then
					for _, shelf in ipairs(furniture:GetChildren()) do
						if shelf:IsA("Model") and isShelfModelName(shelf.Name) then
							local board = shelf:FindFirstChild("Shelf1")
							local held = heldPrompt and prompts[shelf] == heldPrompt
							if canSeeStockPrompt(root, board) or (held and root and board
								and (root.Position - board.Position).Magnitude <= 7) then
								wanted[shelf] = board
							end
						end
					end
				end
			elseif not character:FindFirstChildOfClass("Tool") then
				for _, box in ipairs(plot:GetChildren()) do
					if box:GetAttribute("IsDeliveryCarton") and box:GetAttribute("DeliveryReceived")
						and box:GetAttribute("DeliveryOwnerUserId") == player.UserId
						and not box:GetAttribute("InInventory") and not box:GetAttribute("CarryHome") then
						wanted[box] = box:FindFirstChild("CartonBase")
					end
				end
			end
		end
		for model, prompt in pairs(prompts) do
			if not wanted[model] or prompt.Parent ~= wanted[model]
				or (prompt.Name == "DiscardDamagedBook" and trashBook ~= damagedTool)
				or (prompt.Name == "DiscardEmptyCarton" and (trashBook ~= cartonTool or prompt:GetAttribute("BookCount") ~= bookCount)) then
				stop(prompt, model)
				prompt:Destroy()
				prompts[model] = nil
			end
		end
		trashBook = damagedTool or cartonTool
		for model, anchor in pairs(wanted) do
			if prompts[model] or not anchor:IsA("BasePart") then continue end
			local pickup = model:GetAttribute("IsDeliveryCarton")
			local trash = anchor.Name == "Opening"
			local shelf = not pickup and not trash
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = if trash then "DiscardEmptyCarton" elseif pickup then "PickUpBox" else "StockShelfFromCarton"
			prompt.ActionText = if trash then "Throw Away Box" elseif pickup then "Pick Up Box" else "Stock Books"
			if trash and damagedTool then
				prompt.Name = "DiscardDamagedBook"
				prompt.ActionText = "Throw Away Book"
			elseif trash then
				prompt:SetAttribute("BookCount", bookCount)
				if bookCount > 0 then
					prompt.ActionText = "Throw Away Box + " .. bookCount .. (if bookCount == 1 then " Book" else " Books")
				end
			end
			prompt.ObjectText = if shelf then model.Name else ""
			prompt.KeyboardKeyCode = if shelf then Enum.KeyCode.Unknown else Enum.KeyCode.E
			prompt.GamepadKeyCode = if shelf then Enum.KeyCode.Unknown else Enum.KeyCode.ButtonX
			-- Shelf progress follows individual server animations during one continuous press.
			prompt.HoldDuration = if shelf then 120 elseif trash then 0.5 else 0
			prompt.MaxActivationDistance = if pickup then 8 else 7
			prompt.RequiresLineOfSight = false
			if shelf then
				prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
				prompt.ClickablePrompt = true
				prompt.PromptHidden:Connect(function() stop(prompt, model) end)
			end
			prompt.Triggered:Connect(function()
				if pickup then
					carryCartonRemote:FireServer(model)
				elseif trash then
					discard:FireServer(damagedTool, cartonTool, bookCount)
				else
					stop(prompt, model)
				end
			end)
			prompts[model] = prompt
			prompt.Parent = anchor
		end
	end
	task.spawn(function()
		while script.Parent do
			refresh()
			local carrying = player.Character and player.Character:GetAttribute("HoldingCarton")
			task.wait(if heldPrompt then 0.05 elseif carrying then 0.1 else 0.25)
		end
	end)

	-- Resolve the visible button first. A camera ray through a billboard can
	-- intersect a different shelf, especially when shelves are stacked.
	local function buttonAt(camera, position)
		local best, bestDistance = nil, math.huge
		for _, gui in ipairs(playerGui:GetChildren()) do
			if gui.Name ~= "StockShelfButton" or not gui:IsA("BillboardGui") or not gui.Enabled then continue end
			local board = gui.Adornee
			local prompt = board and prompts[board.Parent]
			if not prompt or prompt.Parent ~= board then continue end
			local center, visible = camera:WorldToViewportPoint(board.Position)
			if not visible then continue end
			local dx, dy = position.X - center.X, position.Y - center.Y
			local distance = dx * dx + dy * dy
			if math.abs(dx) <= gui.Size.X.Offset / 2 and math.abs(dy) <= gui.Size.Y.Offset / 2
				and distance < bestDistance then
				best, bestDistance = prompt, distance
			end
		end
		return best
	end

	local function shelfAt(camera, position)
		local ray = camera:ViewportPointToRay(position.X, position.Y)
		local params = RaycastParams.new()
		local excluded = {currentCharacter}
		local land = Workspace:FindFirstChild("LandLayout")
		local plot = land and land:FindFirstChild("Land1Plot" .. tostring(player:GetAttribute("ClaimedPlot")))
		if plot then
			for _, box in ipairs(plot:GetChildren()) do
				local base = box:FindFirstChild("CartonBase")
				local grip = base and base:FindFirstChild("CartonGrip")
				if grip and grip.Part0 and grip.Part0.Parent == currentCharacter then
					table.insert(excluded, box)
					break
				end
			end
		end
		params.FilterDescendantsInstances = excluded
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		local target = hit and hit.Instance
		while target and target ~= Workspace do
			local prompt = prompts[target]
			if prompt and prompt.Name == "StockShelfFromCarton" then return prompt end
			target = target.Parent
		end
		return nil
	end
	local function release()
		if heldPrompt then stop(heldPrompt, heldShelf) end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if heldPrompt or not currentCharacter or not currentCharacter:GetAttribute("HoldingCarton") then return end
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local camera = Workspace.CurrentCamera
		if not camera then return end
		local position = if touch then input.Position else UserInputService:GetMouseLocation()
		local prompt = buttonAt(camera, position)
		if not prompt and not processed then prompt = shelfAt(camera, position) end
		if prompt and prompt.Parent then begin(prompt, prompt.Parent.Parent, input) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == pointer or (pointer and input.UserInputType == Enum.UserInputType.MouseButton1
			and pointer.UserInputType == input.UserInputType) then release() end
	end)
	UserInputService.WindowFocusReleased:Connect(release)
end

local lastShelfPlacementRequestAt = 0
local function requestShelfBookPlacementFromTarget(target, hitPosition)
	if not target or not target:IsA("BasePart") or typeof(hitPosition) ~= "Vector3" then
		return false
	end
	-- An equipped tool can receive the click or tap instead of the ClickDetector.
	if warnTableBookPickup(target, currentCharacter and currentCharacter:FindFirstChildOfClass("Tool")) then
		return true
	end
	local ancestor = target.Parent
	while ancestor and ancestor ~= Workspace do
		if ancestor:IsA("Model") and (ancestor.Name == "JapaneseBookCarton"
			or ancestor:GetAttribute("IsDeliveryCarton") == true) then
			local now = os.clock()
			if now - lastShelfPlacementRequestAt < 0.2 then
				return true
			end
			lastShelfPlacementRequestAt = now
			placeBookInCartonRemote:FireServer(ancestor, hitPosition)
			return true
		end
		if ancestor:IsA("Model") and isShelfModelName(ancestor.Name) then
			local now = os.clock()
			if now - lastShelfPlacementRequestAt < 0.2 then
				return true
			end
			lastShelfPlacementRequestAt = now
			placeBookOnShelfRemote:FireServer(ancestor, hitPosition)
			return true
		end
		ancestor = ancestor.Parent
	end
	return false
end

local function tryPlaceBookAtScreenPosition(screenPosition)
	local heldTool = currentCharacter and currentCharacter:FindFirstChildOfClass("Tool")
	local camera = Workspace.CurrentCamera
	if not heldTool or heldTool:GetAttribute("IsBook") ~= true or not camera then
		return
	end
	for _, guiObject in ipairs(playerGui:GetGuiObjectsAtPosition(screenPosition.X, screenPosition.Y)) do
		if guiObject:IsA("GuiButton") or guiObject:IsA("TextBox") then
			return
		end
	end
	local screenRay = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = {currentCharacter}
	local result = Workspace:Raycast(screenRay.Origin, screenRay.Direction * 500, raycastParams)
	if not result or not result.Instance:IsA("BasePart") then
		return
	end
	requestShelfBookPlacementFromTarget(result.Instance, result.Position)
end

local function tryTakeCartonBookAtScreenPosition(screenPosition)
	if currentCharacter and currentCharacter:GetAttribute("HoldingCarton") then return end
	local heldTool = currentCharacter and currentCharacter:FindFirstChildOfClass("Tool")
	local camera = Workspace.CurrentCamera
	if heldTool or not camera then
		return
	end
	for _, guiObject in ipairs(playerGui:GetGuiObjectsAtPosition(screenPosition.X, screenPosition.Y)) do
		if guiObject:IsA("GuiButton") or guiObject:IsA("TextBox") then
			return
		end
	end
	local screenRay = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = if currentCharacter then {currentCharacter} else {}
	local result = Workspace:Raycast(screenRay.Origin, screenRay.Direction * 500, raycastParams)
	if not result then return end
	local part = result.Instance
	local carton = part:FindFirstAncestorOfClass("Model")
	if carton and (carton:GetAttribute("InInventory") or carton:GetAttribute("CarryHome")) then return end
	if carton and carton:GetAttribute("IsDeliveryCarton") and not part:GetAttribute("IsCartonBook") then
		carryCartonRemote:FireServer(carton)
	elseif part:GetAttribute("IsCartonBook") then
		takeBookFromCartonRemote:FireServer(part)
	end
end

local boundBookToolActivation = setmetatable({}, {__mode = "k"})
local function bindBookToolActivation(instance)
	if not instance:IsA("Tool") or instance:GetAttribute("IsBook") ~= true
		or boundBookToolActivation[instance] then
		return
	end
	boundBookToolActivation[instance] = true
	instance.Activated:Connect(function()
		if instance.Parent == currentCharacter then
			local mouse = player:GetMouse()
			if not requestShelfBookPlacementFromTarget(mouse.Target, mouse.Hit.Position) then
				tryPlaceBookAtScreenPosition(UserInputService:GetMouseLocation())
			end
		end
	end)
end

local function bindCharacterBookTools(character)
	if not character then
		return
	end
	for _, child in ipairs(character:GetChildren()) do
		bindBookToolActivation(child)
	end
	character.ChildAdded:Connect(bindBookToolActivation)
end

if currentCharacter then
	bindCharacterBookTools(currentCharacter)
end
player.CharacterAdded:Connect(bindCharacterBookTools)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if gameProcessed and currentCharacter and currentCharacter:GetAttribute("HoldingCarton") then return end
		local screenPosition = UserInputService:GetMouseLocation()
		tryPlaceBookAtScreenPosition(screenPosition)
		tryTakeCartonBookAtScreenPosition(screenPosition)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		-- MouseButton1 is never sent for touchscreen taps. Raycast the touch point
		-- directly so tapping a shelf works on phones and tablets as well.
		tryPlaceBookAtScreenPosition(input.Position)
		-- TouchTapInWorld handles pickup once, after the finger is released.
	end
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.Seven then
		toggleBoard()
		return
	end
	for index, keyCode in ipairs(keyCodes) do
		if input.KeyCode == keyCode then
			local tool = slotTools[index]
			local humanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
			if tool and humanoid then
				if tool.Parent == currentCharacter then
					humanoid:UnequipTools()
				else
					humanoid:EquipTool(tool)
				end
			end
			return
		end
	end
end)

UserInputService.TouchTapInWorld:Connect(function(screenPosition, processedByUI)
	if not processedByUI then
		tryPlaceBookAtScreenPosition(screenPosition)
		tryTakeCartonBookAtScreenPosition(screenPosition)
	end
end)
